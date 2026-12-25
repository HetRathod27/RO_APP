import {
  Body,
  Query,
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
import { BackupRun, BackupSettings } from '@prisma/client';
import { config, connect, digest, nonce, DriveError } from './drive';
import { randomUUID, randomBytes } from 'node:crypto';
import { join } from 'node:path';
import { mkdir, stat, unlink, readdir } from 'node:fs/promises';
import { createReadStream } from 'node:fs';
import { PrismaService } from '../prisma/prisma.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { TenantGuard } from '../common/guards/tenant.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Requires } from '../common/decorators/roles.decorator';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { archive, verify, master, seal } from './archive';

import { IsInt, Min, Max, IsOptional, IsUUID } from 'class-validator';

import { Type } from 'class-transformer';
class HistoryPage {
  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(100000) page = 1;
}
class BackupRequest {
  @IsOptional() @IsUUID() requestId?: string;
}
function ready() {
  try {
    master();
    return true;
  } catch {
    return false;
  }
}
async function usage(folder: string): Promise<number> {
  const entries = await readdir(folder, { withFileTypes: true }).catch(
    (e: NodeJS.ErrnoException) => {
      if (e.code === 'ENOENT') return [];
      throw e;
    },
  );
  let bytes = 0;
  for (const entry of entries) {
    const path = join(folder, entry.name);
    if (entry.isDirectory()) bytes += await usage(path);
    if (entry.isFile())
      bytes += (
        await stat(path).catch((e: NodeJS.ErrnoException) => {
          if (e.code === 'ENOENT') return { size: 0 };
          throw e;
        })
      ).size;
  }
  return bytes;
}
function publicRun(row: BackupRun) {
  const { driveId, ...summary } = row;
  return { ...summary, remote: !!driveId && row.driveStatus === 'VERIFIED' };
}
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
    if (!ready()) return;
    this.timer = setInterval(() => {
      void this.schedule().catch(() => console.error('Backup scheduler failed'));
    }, 300000);
    this.timer.unref();
  }
  onModuleDestroy() {
    clearInterval(this.timer);
  }
  async schedule(only?: string) {
    for (const { businessId } of await this.db.backupSettings.findMany({
      where: { enabled: true, businessId: only },
      select: { businessId: true },
    })) {
      try {
        const now = new Date();
        await this.db.backupRun.updateMany({
          where: { businessId, status: 'RUNNING', createdAt: { lt: new Date(+now - 360000) } },
          data: { status: 'FAILED', error: 'INTERRUPTED', finishedAt: now },
        });

        const latest = await this.db.backupRun.findFirst({
          where: { businessId, status: 'FAILED', finishedAt: { gte: new Date(+now - 3600000) } },
        });
        if (!latest) await this.run(businessId, true);
        await this.processQueue(businessId);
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

  @Post('drive/connect')
  @Header('Cache-Control', 'no-store')
  async authorize(@CurrentUser('businessId') businessId: string) {
    const cfg = config();
    if (!cfg || !ready()) throw new BadRequestException('Drive unavailable');
    const ticket = nonce();
    const result = await this.db.backupSettings.updateMany({
      where: { businessId, enabled: true },
      data: { oauthHash: digest(ticket), oauthExpires: new Date(Date.now() + 600000) },
    });
    if (!result.count) throw new NotFoundException();
    return { url: cfg.redirect.slice(0, -'callback'.length) + 'authorize?ticket=' + ticket };
  }
  private async clearDrive(businessId: string, rejectedToken?: string) {
    return this.db.$transaction(async (tx) => {
      // A late failure must never disconnect a newly authorized account.
      const result = await tx.backupSettings.updateMany({
        where: { businessId, driveToken: rejectedToken },
        data: {
          driveToken: null,
          ...(rejectedToken ? {} : { oauthHash: null, oauthExpires: null, driveWarning: null }),
        },
      });
      if (result.count)
        await tx.backupRun.updateMany({
          where: { businessId, driveStatus: { in: ['QUEUED', 'RETRY', 'UPLOADING'] } },
          data: { driveStatus: 'FAILED', driveError: 'RECONNECT', driveRetryAt: null },
        });
      return result;
    });
  }
  @Post('drive/disconnect')
  async disconnect(@CurrentUser('businessId') businessId: string) {
    const result = await this.clearDrive(businessId);
    if (!result.count) throw new NotFoundException();
    return { connected: false };
  }
  @Get()
  @Header('Cache-Control', 'no-store')
  async history(@CurrentUser('businessId') businessId: string, @Query() query: HistoryPage) {
    const where = { businessId };
    const [settings, runs, last, size] = await Promise.all([
      this.db.backupSettings.findUnique({ where }),
      this.db.backupRun.findMany({
        where,
        orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
        skip: (query.page - 1) * 30,
        take: 31,
      }),
      this.db.backupRun.findFirst({
        where: { businessId, status: 'VERIFIED' },
        orderBy: { finishedAt: 'desc' },
        select: { finishedAt: true },
      }),
      usage(this.folder(businessId)),
    ]);
    return {
      configured: !!settings,
      available: ready(),
      storageBytes: size,
      lastVerified: last?.finishedAt,
      driveAvailable: !!config() && ready(),
      driveConnected: !!config() && ready() && !!settings?.driveToken,
      driveWarning: settings?.driveWarning,
      retention: settings && {
        daily: settings.daily,
        weekly: settings.weekly,
        monthly: settings.monthly,
      },
      hasMore: runs.length > 30,
      runs: await Promise.all(
        runs.slice(0, 30).map(async (row) => ({
          ...publicRun(row),
          size:
            row.storageKey === row.id + '.swb'
              ? (await stat(join(this.folder(businessId), row.storageKey)).catch(() => null))?.size
              : null,
        })),
      ),
    };
  }
  @Post(':id/retry')
  async retry(@CurrentUser('businessId') businessId: string, @Param('id') id: string) {
    const settings = await this.db.backupSettings.findUnique({ where: { businessId } });
    if (!config() || !settings?.driveToken) throw new BadRequestException();
    const result = await this.db.backupRun.updateMany({
      where: {
        businessId,
        id,
        status: 'VERIFIED',
        OR: [{ driveStatus: null }, { driveStatus: { in: ['FAILED', 'RETRY', 'EXPIRED'] } }],
      },
      data: { driveStatus: 'QUEUED', driveError: null, driveAttempts: 0, driveRetryAt: new Date() },
    });
    if (!result.count) throw new NotFoundException();
    this.kick(businessId);
    return { queued: true };
  }
  @Get(':id/drive-download')
  @Header('Cache-Control', 'no-store')
  async remoteDownload(@CurrentUser('businessId') businessId: string, @Param('id') id: string) {
    const row = await this.db.backupRun.findFirst({
      where: { businessId, id, driveStatus: 'VERIFIED' },
    });
    const settings = await this.db.backupSettings.findUnique({ where: { businessId } });
    if (!row?.driveId || !settings?.driveToken || !config()) throw new NotFoundException();
    const dir = this.folder(businessId);
    await mkdir(dir, { recursive: true, mode: 0o700 });
    const file = join(dir, randomUUID() + '.part');
    const cleanup = () => void unlink(file).catch(() => undefined);
    try {
      const drive = await connect(businessId, settings.driveToken);
      await drive.download(row.driveId, id, file);
      const key = master();
      try {
        await verify(file, businessId, key, false, undefined, id);
      } catch {
        throw new DriveError('MISMATCH');
      }
      const stream = createReadStream(file);
      stream.once('close', cleanup);
      return new StreamableFile(stream, { disposition: 'attachment; filename="' + id + '.swb"' });
    } catch (e) {
      cleanup();
      if (e instanceof DriveError && e.message === 'RECONNECT')
        await this.clearDrive(businessId, settings.driveToken);
      if (e instanceof DriveError && ['MISMATCH', 'MISSING'].includes(e.message)) {
        await this.db.backupRun.updateMany({
          where: { businessId, id },
          data: { driveStatus: 'FAILED', driveError: e.message, driveId: null },
        });
      }
      throw new BadRequestException('Drive download failed');
    }
  }
  @Get(':id/download')
  @Header('Cache-Control', 'no-store')
  async download(@CurrentUser('businessId') businessId: string, @Param('id') id: string) {
    const run = await this.db.backupRun.findFirst({
      where: { businessId, id, status: 'VERIFIED' },
    });
    if (!run || run.storageKey !== id + '.swb') throw new NotFoundException();
    const file = join(this.folder(businessId), run.storageKey);
    const key = master();
    try {
      await verify(file, businessId, key, false, undefined, id);
    } catch {
      await this.db.backupRun.updateMany({
        where: { businessId, id },
        data: { status: 'FAILED', error: 'INTEGRITY' },
      });
      throw new BadRequestException('Archive verification failed');
    }
    return new StreamableFile(createReadStream(file), {
      disposition: 'attachment; filename="' + id + '.swb"',
    });
  }
  @Post()
  async backup(@CurrentUser('businessId') businessId: string, @Body() body: BackupRequest) {
    const result = await this.run(businessId, false, body.requestId);
    return result && publicRun(result);
  }
  private async awaitRequest(businessId: string, requestId: string) {
    let prior = await this.db.backupRun.findFirst({ where: { businessId, requestId } });
    for (let i = 0; i < 400 && prior?.status === 'RUNNING'; i++) {
      await new Promise((r) => setTimeout(r, 25));
      prior = await this.db.backupRun.findFirst({ where: { businessId, requestId } });
    }
    return prior;
  }
  async run(businessId: string, daily: boolean, requestId?: string) {
    const settings = await this.db.backupSettings.findUnique({ where: { businessId } });
    if (!settings?.wrappedKey || !settings.recoveryEnvelope)
      throw new BadRequestException('Setup required');
    const { wrappedKey, recoveryEnvelope } = settings;
    if (requestId) {
      const prior = await this.awaitRequest(businessId, requestId);
      if (prior) return prior;
    }
    const start = new Date(Date.now() + 19800000);
    start.setUTCHours(0, 0, 0, 0);
    const today = {
      businessId,
      status: 'VERIFIED',
      finishedAt: { gte: new Date(+start - 19800000) },
    };
    if (daily && (await this.db.backupRun.findFirst({ where: today }))) return null;
    let row: BackupRun;
    try {
      row = await this.db.backupRun.create({ data: { businessId, requestId, status: 'RUNNING' } });
    } catch (e) {
      if (requestId && (e as { code?: string }).code === 'P2002')
        return this.awaitRequest(businessId, requestId);
      throw e;
    }
    const where = { businessId, id: row.id };
    const storageKey = row.id + '.swb';
    try {
      const result = await this.db.$transaction(
        async (tx) => {
          const [lock] = await tx.$queryRaw<
            { ok: boolean }[]
          >`SELECT pg_try_advisory_xact_lock(hashtextextended(${businessId},11)) ok`;
          if (!lock.ok) throw new ConflictException('Backup running');
          if (daily && (await tx.backupRun.findFirst({ where: today }))) {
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
          await verify(file, businessId, master(), false, undefined, row.id);
          return tx.backupRun.update({
            where,
            data: {
              storageKey,
              bytes: (await stat(file)).size,
              status: 'VERIFIED',
              finishedAt: new Date(),
              ...(settings.driveToken && config()
                ? { driveStatus: 'QUEUED', driveRetryAt: new Date() }
                : {}),
            },
          });
        },
        { isolationLevel: 'RepeatableRead', timeout: 300000 },
      );
      if (result)
        await this.prune(businessId, settings).catch(() =>
          this.db.backupSettings
            .updateMany({ where: { businessId }, data: { driveWarning: 'RETENTION' } })
            .catch(() => console.error('Backup retention failed')),
        );
      if (result && settings.driveToken && !daily) this.kick(businessId);
      return result;
    } catch (error) {
      if (error instanceof ConflictException) {
        await this.db.backupRun.delete({ where });
        if (daily) return null;
        throw error;
      }
      await unlink(join(this.folder(businessId), storageKey)).catch(() => undefined);
      await this.db.backupRun.update({
        where,
        data: {
          status: 'FAILED',
          error: (error as NodeJS.ErrnoException).code === 'ENOSPC' ? 'DISK_FULL' : 'EXPORT',
          finishedAt: new Date(),
        },
      });
      throw new BadRequestException('Backup failed');
    }
  }

  private kick(businessId: string) {
    void this.processQueue(businessId).catch(() => console.error('Backup transfer deferred'));
  }
  async processQueue(businessId: string) {
    if (!config()) return;
    const settings = await this.db.backupSettings.findUnique({ where: { businessId } });
    if (!settings?.driveToken) return;
    const due = {
      businessId,
      status: 'VERIFIED',
      driveStatus: { in: ['QUEUED', 'RETRY', 'UPLOADING'] },
      driveRetryAt: { lte: new Date() },
    };
    const row = await this.db.backupRun.findFirst({ where: due, orderBy: { createdAt: 'desc' } });
    if (!row || row.storageKey !== row.id + '.swb') return;
    const where = { businessId, id: row.id };
    const attempts = row.driveAttempts + 1;
    const claimed = await this.db.backupRun.updateMany({
      where: { ...due, id: row.id },
      data: {
        driveStatus: 'UPLOADING',
        driveAttempts: attempts,
        driveRetryAt: new Date(Date.now() + 1800000),
      },
    });
    if (!claimed.count) return;
    const lease = { ...where, driveAttempts: attempts, driveStatus: 'UPLOADING' };
    try {
      const drive = await connect(businessId, settings.driveToken);
      const file = join(this.folder(businessId), row.storageKey);
      const key = master();
      try {
        await verify(file, businessId, key, false, undefined, row.id);
      } catch {
        await this.db.backupRun.updateMany({
          where: lease,
          data: {
            status: 'FAILED',
            error: 'INTEGRITY',
            driveStatus: 'FAILED',
            driveError: 'INTEGRITY',
            driveRetryAt: null,
          },
        });
        return;
      }
      const driveId = row.driveId ?? (await drive.allocate());
      if (!(await this.db.backupRun.updateMany({ where: lease, data: { driveId } })).count) return;
      await drive.upload(driveId, row.id, file);
      await this.db.backupRun.updateMany({
        where: lease,
        data: {
          driveStatus: 'VERIFIED',
          driveVerifiedAt: new Date(),
          driveError: null,
          driveRetryAt: null,
        },
      });
      await this.prune(businessId, settings, drive);
      await this.db.backupSettings.updateMany({
        where: { businessId },
        data: { driveWarning: null },
      });
    } catch (error) {
      const code = error instanceof DriveError ? error.message : 'TRANSFER';
      const retry = attempts < 5 && !['RECONNECT', 'MISMATCH'].includes(code);
      const changed = await this.db.backupRun.updateMany({
        where: lease,
        data: {
          driveStatus: retry ? 'RETRY' : 'FAILED',
          driveError: code,
          driveRetryAt: retry ? new Date(Date.now() + 300000 * 2 ** (attempts - 1)) : null,
          ...(code === 'MISMATCH' ? { driveId: null } : {}),
        },
      });
      if (code === 'RECONNECT') await this.clearDrive(businessId, settings.driveToken);
      else if (!changed.count)
        await this.db.backupSettings.updateMany({
          where: { businessId },
          data: { driveWarning: 'RETENTION' },
        });
    }
  }
  private async prune(
    businessId: string,
    retention: BackupSettings,
    drive?: Awaited<ReturnType<typeof connect>>,
  ) {
    const rows = await this.db.backupRun.findMany({
      where: { businessId, ...(drive ? { driveStatus: 'VERIFIED' } : { status: 'VERIFIED' }) },
      orderBy: [{ finishedAt: 'desc' }, { id: 'desc' }],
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
      if (keep.has(row.id)) continue;
      const where = { businessId, id: row.id };
      if (drive) {
        if (!row.driveId) continue;
        await drive.remove(row.driveId, row.id);
        await this.db.backupRun.updateMany({
          where,
          data: { driveStatus: 'EXPIRED', driveId: null },
        });
      } else {
        if (row.storageKey !== row.id + '.swb' || row.driveStatus === 'UPLOADING') continue;
        await unlink(join(this.folder(businessId), row.storageKey)).catch(
          (e: NodeJS.ErrnoException) => {
            if (e.code !== 'ENOENT') throw e;
          },
        );
        await this.db.backupRun.updateMany({
          where,
          data: {
            status: 'EXPIRED',
            storageKey: null,
            ...(row.driveStatus === 'QUEUED' || row.driveStatus === 'RETRY'
              ? { driveStatus: 'EXPIRED', driveRetryAt: null }
              : {}),
          },
        });
      }
    }
  }
}
