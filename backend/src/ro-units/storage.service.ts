import { Injectable, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { resolve } from 'node:path';
import { mkdir, writeFile, readFile, rm, readdir, stat } from 'node:fs/promises';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class StorageService implements OnModuleInit, OnModuleDestroy {
  constructor(private readonly db: PrismaService) {}
  private timer?: NodeJS.Timeout;
  private path(tenant: string, key: string) {
    if (!/^[a-z0-9-]+$/i.test(tenant) || !/^([a-z0-9-]+)(-thumb)?[.]jpg$/i.test(key))
      throw new Error('Invalid storage path');
    return resolve(process.env.STERLING_STORAGE || 'storage', tenant, key);
  }
  async put(tenant: string, key: string, data: Buffer) {
    const file = this.path(tenant, key);
    await mkdir(resolve(file, '..'), { recursive: true, mode: 0o700 });
    await writeFile(file, data, { mode: 0o600, flag: 'w' });
  }
  get(tenant: string, key: string) {
    return readFile(this.path(tenant, key));
  }
  // Model rows hold tenant file keys. Only the authorized catalogue response carries bytes.
  async withPreviews<T extends { referenceThumbnail: string | null }>(tenant: string, models: T[]) {
    for (let i = 0; i < models.length; i += 12) {
      await Promise.all(
        models.slice(i, i + 12).map(async (model) => {
          const key = model.referenceThumbnail;
          if (key)
            model.referenceThumbnail = await this.get(tenant, key).then(
              (bytes) => bytes.toString('base64'),
              () => null,
            );
        }),
      );
    }
    return models;
  }
  private async cleanupModels(businessId: string, before: Date) {
    // Keep immutable files through concurrent archive reads and prune abandoned uploads too.
    const directory = resolve(this.path(businessId, 'feed.jpg'), '..');
    const files = await readdir(directory).catch((error: NodeJS.ErrnoException) => {
      if (error.code === 'ENOENT') return [];
      throw error;
    });
    const candidates = files.filter((name) => /^feed-[a-f0-9-]{36}-thumb\.jpg$/.test(name));
    if (!candidates.length) return;
    const models = await this.db.roModel.findMany({
      where: { businessId, referenceThumbnail: { not: null } },
      select: { referenceThumbnail: true },
    });
    const live = new Set(models.map((model) => model.referenceThumbnail));
    for (const key of candidates) {
      if (live.has(key)) continue;
      const file = this.path(businessId, key);
      if ((await stat(file)).mtime < before) await rm(file, { force: true });
    }
  }
  onModuleInit() {
    this.timer = setInterval(() => {
      void this.cleanup().catch(() => console.error('Photo cleanup failed'));
    }, 3600000);
    this.timer.unref();
  }
  onModuleDestroy() {
    clearInterval(this.timer);
  }
  async cleanup() {
    const before = new Date(Date.now() - 86400000);
    const tenants = await this.db.business.findMany({ select: { id: true } });
    for (const { id: businessId } of tenants) {
      await this.cleanupModels(businessId, before);
      const where = { businessId, status: 'PENDING', createdAt: { lt: before } };
      for (const row of await this.db.productPhoto.findMany({ where, take: 100 })) {
        await Promise.all(
          [row.storageKey, row.thumbKey].map((key) =>
            rm(this.path(businessId, key), { force: true }),
          ),
        );
        await this.db.productPhoto.deleteMany({ where: { ...where, id: row.id } });
      }
    }
  }
}
