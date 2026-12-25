import { createHash, createCipheriv, createDecipheriv, randomBytes } from 'node:crypto';
import { open, readFile, mkdir, writeFile } from 'node:fs/promises';
import { createReadStream } from 'node:fs';
import { createInterface } from 'node:readline';
import { join } from 'node:path';
import { Prisma, PrismaClient } from '@prisma/client';
import assert from 'node:assert/strict';

// Dependency order for an empty, migrated restore target. Never export sessions.
const tables = [
  'businesses',
  'users',
  'business_memberships',
  'customers',
  'CustomerAddress',
  'RoModel',
  'ro_units',
  'amc_contracts',
  'service_jobs',
  'job_status_history',
  'job_schedule_history',
  'inventory_items',
  'inventory_adjustments',
  'job_part_usages',
  'ServiceActivity',
  'JobActivity',
  'ProductComponent',
  'ProductPhoto',
  'invoices',
  'invoice_line_items',
  'payments',
  'PaymentAllocation',
  'reminders',
  'mutation_keys',
];
export function master() {
  const key = Buffer.from(process.env.STERLING_BACKUP_KEY ?? '', 'base64');
  if (key.length !== 32) throw new Error('Backup key unavailable');
  return key;
}
export function seal(key: Buffer, aad: string, plain: Buffer) {
  const iv = randomBytes(12);
  const cipher = createCipheriv('aes-256-gcm', key, iv);
  cipher.setAAD(Buffer.from(aad));
  const body = Buffer.concat([cipher.update(plain), cipher.final()]);
  return Buffer.concat([iv, cipher.getAuthTag(), body]).toString('base64');
}
export function unseal(key: Buffer, aad: string, encoded: string) {
  const data = Buffer.from(encoded, 'base64');
  const decoder = createDecipheriv('aes-256-gcm', key, data.subarray(0, 12));
  decoder.setAAD(Buffer.from(aad));
  decoder.setAuthTag(data.subarray(12, 28));
  return Buffer.concat([decoder.update(data.subarray(28)), decoder.final()]);
}
type Header = {
  businessId: string;
  run: string;
  wrappedKey: string;
  recoveryEnvelope: string;
  version: number;
};
function integrity() {
  const hashes = new Map<string, ReturnType<typeof createHash>>();
  const counts: Record<string, number> = {};
  return {
    add(name: string, data: Buffer, count: number) {
      const hash = hashes.get(name) ?? createHash('sha256');
      hashes.set(name, hash.update(data));
      counts[name] = (counts[name] ?? 0) + count;
    },
    finish() {
      return {
        counts,
        hashes: Object.fromEntries([...hashes].map(([n, h]) => [n, h.digest('hex')])),
      };
    },
  };
}
function scope(table: string) {
  if (table === 'businesses') return 'id=$1';
  if (table === 'users')
    return 'id IN (SELECT user_id FROM business_memberships WHERE business_id=$1)';
  if (table.startsWith('job_') && table.endsWith('history'))
    return 'service_job_id IN (SELECT id FROM service_jobs WHERE business_id=$1)';
  if (table === 'invoice_line_items')
    return 'invoice_id IN (SELECT id FROM invoices WHERE business_id=$1)';
  if (table === 'ProductPhoto') return "business_id=$1 AND status='READY'";
  return 'business_id=$1';
}
function photoName(name: string) {
  assert(/^[a-f0-9-]+(-thumb)?[.]jpg$/.test(name));
  return name;
}
function photoKeys(table: string, line: string): string[] {
  if (table === 'RoModel') {
    const model = JSON.parse(line) as { referenceThumbnail?: string | null };
    return model.referenceThumbnail ? [photoName(model.referenceThumbnail)] : [];
  }
  if (table !== 'ProductPhoto') return [];
  const photo = JSON.parse(line) as { storageKey: string; thumbKey: string };
  return [photoName(photo.storageKey), photoName(photo.thumbKey)];
}
export async function archive(tx: Prisma.TransactionClient, file: string, h: Header) {
  const key = unseal(master(), h.businessId, h.wrappedKey);
  const digest = integrity();
  const output = await open(file, 'wx', 0o600);
  const header = JSON.stringify(h);
  let index = 0;
  async function frame(name: string, bytes: Buffer) {
    const encrypted = seal(
      key,
      header + ':' + index++,
      Buffer.concat([Buffer.from(name + '\n'), bytes]),
    );
    await output.writeFile(encrypted + '\n');
  }
  try {
    await output.writeFile(header + '\n');
    for (const table of tables) {
      const name = table + '.ndjson';
      for (let offset = 0; ; offset += 250) {
        // SQL identifiers come exclusively from the constant allowlist.
        const rows = await tx.$queryRawUnsafe<{ line: string }[]>(
          `SELECT row_to_json(t)::text AS line FROM "${table}" t WHERE ${scope(table)} ORDER BY ${table === 'payments' ? 'reference_payment_id NULLS FIRST,' : ''}ctid LIMIT 250 OFFSET $2`,
          h.businessId,
          offset,
        );
        const chunk = Buffer.from(rows.map((r) => r.line + '\n').join(''));
        digest.add(name, chunk, rows.length);
        await frame(name, chunk);
        for (const row of rows) {
          for (const k of photoKeys(table, row.line)) {
            const bytes = await readFile(
              join(process.env.STERLING_STORAGE || 'storage', h.businessId, photoName(k)),
            );
            digest.add(k, bytes, 1);
            await frame(k, bytes);
          }
        }
        if (rows.length < 250) break;
      }
    }
    await frame('manifest.json', Buffer.from(JSON.stringify({ ...h, ...digest.finish() })));
    await output.sync();
  } finally {
    await output.close();
  }
}
type Destination = { tx: Prisma.TransactionClient; directory: string };
export async function verify(
  file: string,
  businessId: string,
  key: Buffer,
  recovery = false,
  dest?: Destination,
  expectedRun?: string,
) {
  assert(/^[a-f0-9-]{36}$/.test(businessId));
  const stream = createReadStream(file);
  const digest = integrity();
  const photos = new Set<string>();
  let header = '',
    index = 0,
    done = false;
  let dataKey: Buffer | undefined;
  try {
    for await (const line of createInterface({ input: stream, crlfDelay: Infinity })) {
      assert(!done);
      if (!header) {
        const h = JSON.parse(line) as Header;
        assert(h.version === 1 && h.businessId === businessId);
        if (expectedRun) assert(h.run === expectedRun);
        dataKey = unseal(key, businessId, recovery ? h.recoveryEnvelope : h.wrappedKey);
        header = line;
        continue;
      }
      assert(dataKey);
      assert(Buffer.from(line, 'base64').toString('base64') === line);
      const bytes = unseal(dataKey, header + ':' + index++, line);
      const cut = bytes.indexOf(10);
      assert(cut > 0);
      const name = bytes.subarray(0, cut).toString(),
        body = bytes.subarray(cut + 1);
      if (name === 'manifest.json') {
        assert.equal(photos.size, 0);
        const expected = { ...(JSON.parse(header) as Header), ...digest.finish() };
        assert.deepEqual(JSON.parse(body.toString()), expected);
        for (const t of tables)
          assert(Object.prototype.hasOwnProperty.call(expected.counts, t + '.ndjson'));
        if (dest)
          for (const t of tables) {
            const [count]: { n: number }[] = await dest.tx.$queryRawUnsafe<{ n: number }[]>(
              `SELECT count(*)::int n FROM "${t}" WHERE ${scope(t)}`,
              businessId,
            );
            assert.equal(count.n, expected.counts[t + '.ndjson']);
          }
        done = true;
      } else if (name.endsWith('.ndjson')) {
        const table = name.slice(0, -7);
        assert(tables.includes(table));
        const records = body.toString().split('\n').filter(Boolean);
        digest.add(name, body, records.length);
        for (const record of records) for (const key of photoKeys(table, record)) photos.add(key);
        if (dest && records.length)
          await dest.tx.$executeRawUnsafe(
            `INSERT INTO "${table}" SELECT * FROM json_populate_recordset(NULL::"${table}",$1::json)`,
            '[' + records.join(',') + ']',
          );
      } else {
        assert(photos.delete(photoName(name)));
        digest.add(name, body, 1);
        if (dest) {
          const path = join(dest.directory, name);
          await writeFile(path, body, { flag: 'wx', mode: 0o600 });
          assert((await readFile(path)).equals(body));
        }
      }
    }
    assert(done, 'Missing manifest');
  } finally {
    stream.destroy();
  }
}
export async function restore(
  file: string,
  businessId: string,
  key: Buffer,
  recovery: boolean,
  url: string,
  folder: string,
) {
  assert(
    /^postgresql:\/\/roqa@127[.]0[.]0[.]1:55483\/sterling_restore_[a-z0-9_]+$/.test(url),
    'Isolated restore database required',
  );
  await verify(file, businessId, key, recovery);
  const db = new PrismaClient({ datasourceUrl: url });
  try {
    await db.$transaction(
      async (tx) => {
        await tx.$executeRawUnsafe('LOCK TABLE "businesses" IN ACCESS EXCLUSIVE MODE');
        for (const table of [...tables, 'refresh_tokens', 'BackupSettings', 'BackupRun']) {
          const [row] = await tx.$queryRawUnsafe<{ used: boolean }[]>(
            `SELECT EXISTS(SELECT FROM "${table}") AS used`,
          );
          assert(!row.used, 'Target must be empty');
        }
        const directory = join(folder, businessId);
        await mkdir(directory, { recursive: false, mode: 0o700 });
        await verify(file, businessId, key, recovery, { tx, directory });
      },
      { timeout: 300000 },
    );
  } finally {
    await db.$disconnect();
  }
}
