// Isolated fixtures only. All Google requests terminate in this process.
const assert = require('node:assert/strict');
const { randomUUID, createHash } = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');
const { PrismaClient } = require('@prisma/client');
const { BackupController } = require('../dist/backup/backup.controller');
const { master } = require('../dist/backup/archive');
const { Drive } = require('../dist/backup/drive');

module.exports = async ({
  app,
  db,
  api,
  t,
  second,
  url,
  authHeader,
  businessId,
  run,
  file,
  key,
  restore,
  verify,
}) => {
  const worker = app.get(BackupController);
  const other = await second('customers', { name: 'Separate', phone: '9876543234' });
  await assert.rejects(verify(file, other.businessId, key, true));
  const disk = () =>
    fs
      .readdirSync(path.dirname(file))
      .reduce((n, k) => n + fs.statSync(path.join(path.dirname(file), k)).size, 0);
  assert.equal((await api('backups')).storageBytes, disk());
  assert.equal((await second('backups')).storageBytes, 0);
  const count = () => db.backupRun.count({ where: { businessId, status: 'VERIFIED' } });
  await worker.schedule(businessId);
  assert.equal(await count(), 1);
  await db.backupRun.update({
    where: { businessId, id: run.id },
    data: { finishedAt: new Date(Date.now() - 2 * 86400000) },
  });
  await Promise.all([worker.schedule(businessId), worker.schedule(businessId)]);
  assert.equal(await count(), 2);
  const scheduled = (await api('backups')).runs[0];
  const source = path.join(path.dirname(file), scheduled.storageKey);
  await verify(source, businessId, key, true);
  await verify(source, businessId, master());
  const original = fs.readFileSync(source);
  const realFetch = global.fetch;
  const refresh = randomUUID();
  const scope = 'https://www.googleapis.com/auth/drive.file';
  const files = new Map();
  let full = true,
    session,
    partial = false,
    wrong = false;
  const redirect = 'https://example.org/backups/drive/callback';
  const env = {
    GOOGLE_DRIVE_CLIENT_ID: randomUUID(),
    GOOGLE_DRIVE_CLIENT_SECRET: randomUUID(),
    GOOGLE_DRIVE_REDIRECT_URI: redirect,
  };
  const before = { ...process.env };
  assert.equal((await api('backups')).driveAvailable, false);
  assert.equal(scheduled.driveStatus, null);
  await api('backups/drive/connect', {}, 400);
  Object.assign(process.env, env);
  process.env.GOOGLE_DRIVE_REDIRECT_URI = 'https://user@example.org/backups/drive/callback';
  assert.equal((await api('backups')).driveAvailable, false);
  process.env.GOOGLE_DRIVE_REDIRECT_URI = redirect;
  let revoked = false,
    unavailable = false;
  global.fetch = async (target, options = {}) => {
    const dest = new URL(target);
    if (dest.origin === url) return realFetch(target, options);
    if (dest.hostname === 'oauth2.googleapis.com') {
      const body = options.body;
      if (body.has('code')) {
        assert.ok(body.has('code_verifier'));
        return Response.json({ scope, refresh_token: refresh });
      }
      assert.ok(body.get('refresh_token') === refresh);
      if (revoked) return Response.json({ error: 'invalid_grant' }, { status: 400 });
      return Response.json({ access_token: randomUUID() });
    }
    assert.equal(dest.hostname, 'www.googleapis.com');
    if (dest.pathname.endsWith('/generateIds')) return Response.json({ ids: [randomUUID()] });
    if (dest.pathname.endsWith('/about'))
      return Response.json({ storageQuota: { limit: full ? '100' : '999999999', usage: '50' } });
    if (dest.pathname.startsWith('/upload/')) {
      if (unavailable) return new Response(null, { status: 503 });
      session = JSON.parse(options.body);
      return new Response(null, { headers: { location: 'https://www.googleapis.com/session' } });
    }
    if (dest.pathname === '/session') {
      const bytes = Buffer.from(options.body);
      if (!session.prefix) {
        session.prefix = bytes.subarray(0, 100);
        return new Response(null, { status: 308, headers: { Range: 'bytes=0-99' } });
      }
      partial = options.headers['Content-Range'].startsWith('bytes 100-');
      session.bytes = Buffer.concat([session.prefix, bytes]);
      files.set(session.id, session);
      return Response.json({ id: session.id });
    }
    const id = dest.pathname.split('/').pop(),
      f = files.get(id);
    if (!f) return new Response(null, { status: 404 });
    if (options.method === 'DELETE') {
      files.delete(id);
      return new Response(null, { status: 204 });
    }
    if (dest.searchParams.get('alt') === 'media') return new Response(f.bytes);
    return Response.json({
      id,
      appProperties: f.appProperties,
      size: String(f.bytes.length),
      sha256Checksum: wrong ? 'invalid' : createHash('sha256').update(f.bytes).digest('hex'),
    });
  };
  try {
    const retry = 'backups/' + scheduled.id + '/retry',
      download = 'backups/' + scheduled.id + '/drive-download';
    for (const route of ['backups/drive/connect', 'backups/drive/disconnect', retry])
      await t(route, {}, 403);
    for (const route of ['backups/drive/connect', 'backups/drive/disconnect'])
      await second(route, {}, 404);
    await t(download, undefined, 403);
    await second(download, undefined, 404);
    await second(retry, {}, 400);
    const disconnected = await api('backups');
    assert.equal(disconnected.driveAvailable, true);
    assert.equal(disconnected.driveConnected, false);
    await api(retry, {}, 400);
    const link = new URL((await api('backups/drive/connect', {})).url);
    const begin = () => fetch(url + link.pathname + link.search, { redirect: 'manual' });
    const first = await begin();
    assert.equal(first.status, 302);
    assert.equal((await begin()).status, 400);
    const google = new URL(first.headers.get('location'));
    assert.equal(google.searchParams.get('scope'), scope);
    assert.equal(google.searchParams.get('access_type'), 'offline');
    const cookie = first.headers.get('set-cookie').split(';')[0];
    const callback =
      url + '/backups/drive/callback?code=fixture&state=' + google.searchParams.get('state');
    assert.equal((await fetch(callback)).status, 400);
    const finish = () => fetch(callback, { headers: { cookie } });
    assert.equal((await finish()).status, 200);
    assert.equal((await finish()).status, 400);
    assert.equal((await second('backups')).driveConnected, false);
    const settings = await db.backupSettings.findUnique({ where: { businessId } });
    assert.ok(settings.driveToken && !settings.driveToken.includes(refresh));
    const summary = JSON.stringify(await api('backups'));
    assert.ok(
      !summary.includes(refresh) &&
        !summary.includes(settings.driveToken) &&
        !summary.includes(settings.wrappedKey),
    );
    await api(retry, {});
    const where = { id: scheduled.id, businessId };
    const current = () => db.backupRun.findFirstOrThrow({ where });
    for (let i = 0; i < 100 && (await current()).driveStatus !== 'RETRY'; i++)
      await new Promise((r) => setTimeout(r, 25));
    assert.equal((await current()).driveError, 'QUOTA');
    assert.equal(files.size, 0);
    await db.backupRun.update({ where, data: { driveRetryAt: new Date(0) } });
    full = false;
    await worker.schedule(businessId);
    assert.ok(partial);
    const uploaded = await current();
    assert.equal(uploaded.driveStatus, 'VERIFIED');
    assert.equal(uploaded.driveAttempts, 2);
    const delivered = await fetch(url + '/' + download, { headers: authHeader });
    assert.equal(delivered.status, 200);
    const bytes = Buffer.from(await delivered.arrayBuffer());
    assert.ok(original.equals(bytes));
    const drive = new Drive(other.businessId, randomUUID());
    await assert.rejects(drive.remove(uploaded.driveId, scheduled.id), /MISMATCH/);
    assert.equal(files.size, 1);
    await second(download, undefined, 404);
    if (process.env.DRILL_DB) {
      const folder = fs.mkdtempSync(path.join(process.env.STERLING_BACKUP_DIR, 'drill-'));
      const local = path.join(folder, 'download.swb');
      fs.writeFileSync(local, bytes);
      await restore(local, businessId, master(), false, process.env.DRILL_DB, folder);
      const restored = new PrismaClient({ datasourceUrl: process.env.DRILL_DB });
      try {
        for (const model of [
          'customer',
          'customerAddress',
          'rOUnit',
          'serviceJob',
          'aMCContract',
          'invoice',
          'payment',
          'reminder',
          'paymentAllocation',
        ]) {
          const n = await db[model].count({ where: { businessId } });
          assert.equal(await restored[model].count(), n, model);
        }
        assert.equal(await restored.customer.count({ where: { businessId: other.businessId } }), 0);
        assert.equal(await restored.backupSettings.count(), 0);
        assert.equal(await restored.refreshToken.count(), 0);
        const names = fs.readdirSync(path.join(folder, businessId));
        assert.ok(names.length >= 2);
        for (const name of names)
          assert.ok(
            fs
              .readFileSync(path.join(folder, businessId, name))
              .equals(fs.readFileSync(path.join(process.env.STERLING_STORAGE, businessId, name))),
          );
      } finally {
        await restored.$disconnect();
      }
      console.log('Local protocol fixture isolated master-key restore and byte comparison passed');
    }
    wrong = true;
    await assert.rejects(
      new Drive(businessId, randomUUID()).upload(uploaded.driveId, scheduled.id, source),
      /MISMATCH/,
    );
    wrong = false;
    const requestId = randomUUID();
    const [fresh, duplicate] = await Promise.all([
      api('backups', { requestId }),
      api('backups', { requestId }),
    ]);
    assert.equal(duplicate.id, fresh.id);
    assert.equal((await api('backups', { requestId })).id, fresh.id);
    for (
      let i = 0;
      i < 120 && (files.has(uploaded.driveId) || (await current()).driveStatus !== 'EXPIRED');
      i++
    )
      await new Promise((r) => setTimeout(r, 25));
    assert.equal((await current()).driveStatus, 'EXPIRED');
    assert.equal(files.size, 1);
    assert.equal((await current()).status, 'EXPIRED');
    assert.ok(fs.existsSync(path.join(path.dirname(file), fresh.storageKey)));
    wrong = true;
    await api('backups/' + fresh.id + '/drive-download', undefined, 400);
    assert.equal(
      (await db.backupRun.findFirstOrThrow({ where: { businessId, id: fresh.id } })).driveError,
      'MISMATCH',
    );
    wrong = false;
    unavailable = true;
    const freshWhere = { businessId, id: fresh.id };
    const attempt = async (attempts, status, error) => {
      await db.backupRun.update({
        where: freshWhere,
        data: { driveStatus: 'QUEUED', driveAttempts: attempts, driveRetryAt: new Date(0) },
      });
      await worker.processQueue(businessId);
      const result = (await api('backups')).runs.find((r) => r.id === fresh.id);
      assert.equal(result.status, 'VERIFIED');
      assert.equal(result.remote, false);
      assert.equal(result.driveStatus, status);
      assert.equal(result.driveError, error);
      assert.equal(!!result.driveRetryAt, status === 'RETRY');
    };
    await attempt(0, 'RETRY', 'TRANSFER');
    await attempt(4, 'FAILED', 'TRANSFER');
    unavailable = false;
    revoked = true;
    await attempt(0, 'FAILED', 'RECONNECT');
    assert.equal((await api('backups')).driveConnected, false);
    await api('backups/' + fresh.id + '/retry', {}, 400);
    await api('backups/drive/disconnect', {});
    assert.equal((await api('backups')).driveConnected, false);
    // A failed manual export must not prune the last good archive.
    const storage = process.env.STERLING_STORAGE;
    try {
      process.env.STERLING_STORAGE = path.join(path.dirname(file), 'missing-photo-volume');
      await api('backups', {}, 400);
      const failed = (await api('backups')).runs[0];
      assert.equal(failed.status, 'FAILED');
      assert.equal(failed.error, 'EXPORT');
      await verify(path.join(path.dirname(file), fresh.storageKey), businessId, key, true);
    } finally {
      process.env.STERLING_STORAGE = storage;
    }
    // Alter ciphertext while preserving valid base64 and complete framing.
    const altered = Buffer.from(original);
    const index = altered.indexOf(10) + 36;
    altered[index] = altered[index] === 65 ? 66 : 65;
    fs.writeFileSync(file, altered);
    await assert.rejects(verify(file, businessId, key, true));
    await api('backups/' + run.id + '/download', undefined, 400);
    assert.equal(
      (await db.backupRun.findFirstOrThrow({ where: { businessId, id: run.id } })).error,
      'INTEGRITY',
    );
    await db.backupRun.createMany({
      data: Array.from({ length: 31 }, () => ({
        businessId,
        status: 'FAILED',
        finishedAt: new Date(),
      })),
    });
    const history = await api('backups');
    assert.equal(history.hasMore, true);
    assert.equal(history.storageBytes, disk());
    assert.ok(history.lastVerified);
    assert.ok((await api('backups?page=2')).runs.some((r) => r.id === fresh.id));
    assert.equal((await second('backups?page=2')).runs.length, 0);
    await api('backups?page=0', undefined, 400);
    console.log('Local backup scheduler, retention, OAuth and Drive protocol fixtures passed');
  } finally {
    global.fetch = realFetch;
    for (const k of Object.keys(env))
      if (before[k] === undefined) delete process.env[k];
      else process.env[k] = before[k];
  }
};
