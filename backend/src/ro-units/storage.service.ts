import { Injectable, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { resolve } from 'node:path';
import { mkdir, writeFile, readFile, rm } from 'node:fs/promises';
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
    await writeFile(file, data, { mode: 0o600, flag: 'wx' });
  }
  get(tenant: string, key: string) {
    return readFile(this.path(tenant, key));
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
