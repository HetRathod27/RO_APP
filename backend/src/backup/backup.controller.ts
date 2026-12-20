import {
  Body,
  BadRequestException,
  ConflictException,
  Controller,
  Get,
  Post,
  Param,
  Header,
  UseGuards,
  StreamableFile,
  NotFoundException,
  OnModuleInit,
  OnModuleDestroy,
} from '@nestjs/common';
import { randomBytes } from 'node:crypto';
import { join } from 'node:path';
import { mkdir, stat, unlink } from 'node:fs/promises';
import { createReadStream } from 'node:fs';
import { PrismaService } from '../prisma/prisma.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { TenantGuard } from '../common/guards/tenant.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Requires } from '../common/decorators/roles.decorator';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { archive, verify, master, seal } from './archive';

import { IsInt, Min, Max } from 'class-validator';

class Retention {
  @IsInt() @Min(1) @Max(31) daily!: number;
  @IsInt() @Min(1) @Max(52) weekly!: number;
  @IsInt() @Min(1) @Max(24) monthly!: number;
}

@Controller('backups')
@UseGuards(JwtAuthGuard, TenantGuard, RolesGuard)
@Requires('backup.manage')
export class BackupController implements OnModuleInit, OnModuleDestroy {
  constructor(private db: PrismaService) {}
  private timer?: NodeJS.Timeout;
  private folder(businessId: string) {
    return join(process.env.STERLING_BACKUP_DIR || 'backups', businessId);
  }
  onModuleInit() {
    if (!process.env.STERLING_BACKUP_KEY) return;
    this.timer = setInterval(() => {
      void this.schedule().catch(() => console.error('Backup scheduler failed'));
    }, 3600000);
    this.timer.unref();
  }
  onModuleDestroy() {
    clearInterval(this.timer);
  }
  async schedule() {
    for (const { businessId } of await this.db.backupSettings.findMany({
      where: { enabled: true },
      select: { businessId: true },
    })) {
      try {
        await this.run(businessId, true);
      } catch {
        console.error('Scheduled backup failed');
      }
    }
  }
  @Post('setup')
  @Header('Cache-Control', 'no-store')
  async setup(@CurrentUser('businessId') businessId: string) {
    const dataKey = randomBytes(32),
      recovery = randomBytes(32);
    if (await this.db.backupSettings.findUnique({ where: { businessId } }))
      throw new ConflictException();
    await this.db.backupSettings.create({
      data: {
        businessId,
        enabled: true,
        wrappedKey: seal(master(), businessId, dataKey),
        recoveryEnvelope: seal(recovery, businessId, dataKey),
      },
    });
    return { recoveryKey: recovery.toString('base64') };
  }
  @Post('retention')
  async retention(@CurrentUser('businessId') businessId: string, @Body() data: Retention) {
    const result = await this.db.backupSettings.updateMany({ where: { businessId }, data });
    if (!result.count) throw new NotFoundException();
    return data;
  }

  @Get()
  async history(@CurrentUser('businessId') businessId: string) {
    const settings = await this.db.backupSettings.findUnique({ where: { businessId } });
    const runs = await this.db.backupRun.findMany({
      where: { businessId },
      orderBy: { createdAt: 'desc' },
      take: 30,
    });
    return {
      configured: !!settings,
      retention: settings && {
        daily: settings.daily,
        weekly: settings.weekly,
        monthly: settings.monthly,
      },
      available: !!process.env.STERLING_BACKUP_KEY,
      runs: await Promise.all(
        runs.map(async (row) => ({
          ...row,
          size: row.storageKey
            ? (await stat(join(this.folder(businessId), row.storageKey)).catch(() => null))?.size
            : null,
        })),
      ),
    };
  }
  @Get(':id/download')
  @Header('Cache-Control', 'no-store')
  async download(@CurrentUser('businessId') businessId: string, @Param('id') id: string) {
    const run = await this.db.backupRun.findFirst({
      where: { businessId, id, status: 'VERIFIED' },
    });
    if (!run?.storageKey) throw new NotFoundException();
    const file = join(this.folder(businessId), run.storageKey);
    await verify(file, businessId, master());
    return new StreamableFile(createReadStream(file), {
      disposition: 'attachment; filename="' + id + '.swb"',
    });
  }
  @Post()
  backup(@CurrentUser('businessId') businessId: string) {
    return this.run(businessId, false);
  }
  async run(businessId: string, daily: boolean) {
    const settings = await this.db.backupSettings.findUnique({ where: { businessId } });
    if (!settings?.wrappedKey || !settings.recoveryEnvelope)
      throw new BadRequestException('Setup required');
    const { wrappedKey, recoveryEnvelope } = settings;
    const row = await this.db.backupRun.create({ data: { businessId, status: 'RUNNING' } });
    const where = { businessId, id: row.id };
    const storageKey = row.id + '.swb';
    try {
      const result = await this.db.$transaction(
        async (tx) => {
          const [lock] = await tx.$queryRaw<
            { ok: boolean }[]
          >`SELECT pg_try_advisory_xact_lock(hashtextextended(${businessId},11)) ok`;
          if (!lock.ok) throw new ConflictException('Backup running');
          const start = new Date(Date.now() + 19800000);
          start.setUTCHours(0, 0, 0, 0);
          if (
            daily &&
            (await tx.backupRun.findFirst({
              where: {
                businessId,
                status: 'VERIFIED',
                finishedAt: { gte: new Date(start.getTime() - 19800000) },
              },
            }))
          ) {
            await tx.backupRun.delete({ where });
            return null;
          }
          const dir = this.folder(businessId);
          await mkdir(dir, { recursive: true, mode: 0o700 });
          const file = join(dir, storageKey);
          await archive(tx, file, {
            version: 1,
            businessId,
            run: row.id,
            wrappedKey,
            recoveryEnvelope,
          });
          await verify(file, businessId, master());
          return tx.backupRun.update({
            where,
            data: { storageKey, status: 'VERIFIED', finishedAt: new Date() },
          });
        },
        { isolationLevel: 'RepeatableRead', timeout: 300000 },
      );
      if (result)
        await this.prune(businessId, settings).catch(() =>
          console.error('Backup retention failed'),
        );
      return result;
    } catch (error) {
      await this.db.backupRun.update({ where, data: { status: 'FAILED', finishedAt: new Date() } });
      throw error;
    }
  }

  private async prune(businessId: string, retention: Retention) {
    const rows = await this.db.backupRun.findMany({
      where: { businessId, status: 'VERIFIED' },
      orderBy: { finishedAt: 'desc' },
    });
    const keep = new Set<string>();
    const periods = [new Set<string>(), new Set<string>(), new Set<string>()];
    for (const row of rows) {
      if (!row.finishedAt) continue;
      const date = new Date(row.finishedAt.getTime() + 19800000);
      const day = date.toISOString().slice(0, 10);
      date.setUTCDate(date.getUTCDate() - ((date.getUTCDay() + 6) % 7));
      const buckets = [day, date.toISOString().slice(0, 10), day.slice(0, 7)];
      buckets.forEach((key, i) => {
        if (
          periods[i].size < [retention.daily, retention.weekly, retention.monthly][i] &&
          !periods[i].has(key)
        ) {
          periods[i].add(key);
          keep.add(row.id);
        }
      });
    }
    for (const row of rows.slice(1)) {
      if (keep.has(row.id) || row.storageKey !== row.id + '.swb') continue;
      await unlink(join(this.folder(businessId), row.storageKey));
      await this.db.backupRun.update({
        where: { businessId, id: row.id },
        data: { status: 'EXPIRED', storageKey: null },
      });
    }
  }
}
