import { createHash, randomBytes } from 'node:crypto';
import { createReadStream, createWriteStream } from 'node:fs';
import { open, stat } from 'node:fs/promises';
import { pipeline } from 'node:stream/promises';
import { Readable } from 'node:stream';
import { master, seal, unseal } from './archive';

const root = 'https://www.googleapis.com';
const api = root + '/drive/v3/';
const scope = 'https://www.googleapis.com/auth/drive.file';
const fields = 'id,size,sha256Checksum,appProperties,trashed';
const mime = 'application/octet-stream';
export function config() {
  const {
    GOOGLE_DRIVE_CLIENT_ID: id,
    GOOGLE_DRIVE_CLIENT_SECRET: secret,
    GOOGLE_DRIVE_REDIRECT_URI: redirect,
  } = process.env;
  if (!id?.trim() || !secret?.trim() || !redirect || !URL.canParse(redirect)) return null;
  const url = new URL(redirect);
  if (
    url.protocol !== 'https:' ||
    url.username ||
    url.password ||
    url.search ||
    url.hash ||
    url.href !== redirect ||
    !url.pathname.endsWith('/backups/drive/callback')
  )
    return null;
  return { id, secret, redirect };
}
export const digest = (x: string) => createHash('sha256').update(x).digest('base64url');
export const nonce = () => randomBytes(32).toString('base64url');
export function consent(state: string, verifier: string) {
  const c = config()!;
  return (
    'https://accounts.google.com/o/oauth2/v2/auth?' +
    new URLSearchParams({
      client_id: c.id,
      redirect_uri: c.redirect,
      response_type: 'code',
      scope,
      access_type: 'offline',
      prompt: 'consent',
      state,
      code_challenge: digest(verifier),
      code_challenge_method: 'S256',
    })
  );
}
export class DriveError extends Error {}
async function request(url: string, init: RequestInit, allow: number[] = []) {
  const res = await fetch(url, { ...init, redirect: 'manual', signal: AbortSignal.timeout(60000) });
  if (res.ok || allow.includes(res.status)) return res;
  const data = await res.json().catch(() => null);
  const reason = data?.error?.errors?.[0]?.reason;
  if (reason === 'storageQuotaExceeded') throw new DriveError('QUOTA');
  if (data?.error === 'invalid_grant' || res.status === 401 || reason === 'insufficientPermissions')
    throw new DriveError('RECONNECT');
  throw new DriveError('TRANSFER');
}
async function tokens(values: Record<string, string>) {
  const c = config()!;
  const body = new URLSearchParams({ client_id: c.id, client_secret: c.secret, ...values });
  const res = await request('https://oauth2.googleapis.com/token', { method: 'POST', body });
  return res.json();
}
export async function exchange(id: string, code: string, verifier: string) {
  const result = await tokens({
    code,
    code_verifier: verifier,
    redirect_uri: config()!.redirect,
    grant_type: 'authorization_code',
  });
  if (!result.refresh_token || result.scope !== scope) throw new DriveError('RECONNECT');
  return seal(master(), 'drive:' + id, Buffer.from(result.refresh_token));
}
export async function connect(id: string, encrypted: string) {
  const result = await tokens({
    grant_type: 'refresh_token',
    refresh_token: unseal(master(), 'drive:' + id, encrypted).toString(),
  });
  if (!result.access_token) throw new DriveError('RECONNECT');
  return new Drive(id, result.access_token);
}
async function sha(file: string) {
  const hash = createHash('sha256');
  for await (const chunk of createReadStream(file)) hash.update(chunk);
  return hash.digest('hex');
}
type Meta = {
  id: string;
  size: string;
  sha256Checksum: string;
  trashed: boolean;
  appProperties?: Record<string, string>;
};
export class Drive {
  constructor(
    private tenant: string,
    private token: string,
  ) {}
  private call(url: string, init: RequestInit = {}, allow: number[] = []) {
    return request(
      url,
      { ...init, headers: { ...init.headers, Authorization: 'Bearer ' + this.token } },
      allow,
    );
  }
  async allocate(): Promise<string> {
    const r = await this.call(api + 'files/generateIds?count=1&space=drive');
    const id = (await r.json()).ids?.[0];
    if (!id || !/^[a-zA-Z0-9_-]+$/.test(id)) throw new DriveError('TRANSFER');
    return id;
  }
  private async inspect(id: string, run: string) {
    const r = await this.call(
      api + 'files/' + encodeURIComponent(id) + '?fields=' + fields,
      {},
      [404],
    );
    if (r.status === 404) return null;
    const m: Meta = await r.json();
    if (m.trashed) return null;
    if (
      m.id !== id ||
      m.appProperties?.sterlingBusiness !== this.tenant ||
      m.appProperties?.sterlingRun !== run
    )
      throw new DriveError('MISMATCH');
    return m;
  }
  private async match(meta: Meta | null, file: string) {
    if (
      !meta ||
      String((await stat(file)).size) !== meta.size ||
      (await sha(file)) !== meta.sha256Checksum
    )
      throw new DriveError('MISMATCH');
  }
  async upload(id: string, run: string, file: string) {
    // A preallocated file ID makes a lost final response safe to retry.
    const prior = await this.inspect(id, run);
    if (prior) return this.match(prior, file);
    const size = (await stat(file)).size;
    const quota = (await (await this.call(api + 'about?fields=storageQuota')).json()).storageQuota;
    if (!quota || quota.usage == null) throw new DriveError('TRANSFER');
    if (quota.limit != null && BigInt(quota.usage) + BigInt(size) > BigInt(quota.limit))
      throw new DriveError('QUOTA');
    const start = await this.call(root + '/upload/drive/v3/files?uploadType=resumable', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-Upload-Content-Type': mime,
        'X-Upload-Content-Length': String(size),
      },
      body: JSON.stringify({
        id,
        name: 'Sterling-' + run + '.swb',
        appProperties: { sterlingBusiness: this.tenant, sterlingRun: run },
      }),
    });
    const session = start.headers.get('location');
    if (!session || new URL(session).origin !== root) throw new DriveError('TRANSFER');
    const handle = await open(file, 'r');
    try {
      let offset = 0,
        stalls = 0;
      while (offset < size) {
        const buffer = Buffer.alloc(Math.min(4 * 1024 * 1024, size - offset));
        const { bytesRead } = await handle.read(buffer, 0, buffer.length, offset);
        if (!bytesRead) throw new DriveError('TRANSFER');
        const put = (range: string, body: Uint8Array<ArrayBuffer>) =>
          this.call(
            session,
            {
              method: 'PUT',
              headers: { 'Content-Range': 'bytes ' + range + '/' + size, 'Content-Type': mime },
              body,
            },
            [308],
          );
        let res: Response;
        try {
          res = await put(offset + '-' + (offset + bytesRead - 1), buffer.subarray(0, bytesRead));
        } catch (e) {
          if (e instanceof DriveError && e.message !== 'TRANSFER') throw e;
          res = await put('*', new Uint8Array());
        }
        if (res.status !== 308) break;
        const range = res.headers.get('range')?.match(/^bytes=0-(\d+)$/);
        const next = range ? Number(range[1]) + 1 : 0;
        if (next <= offset) {
          if (++stalls > 2) throw new DriveError('TRANSFER');
        } else stalls = 0;
        offset = next;
      }
    } finally {
      await handle.close();
    }
    await this.match(await this.inspect(id, run), file);
  }
  async download(id: string, run: string, file: string) {
    const meta = await this.inspect(id, run);
    if (!meta) throw new DriveError('MISSING');
    const response = await this.call(api + 'files/' + encodeURIComponent(id) + '?alt=media');
    if (!response.body) throw new DriveError('TRANSFER');
    await pipeline(
      Readable.fromWeb(response.body as import('node:stream/web').ReadableStream<Uint8Array>),
      createWriteStream(file, { flags: 'wx', mode: 0o600 }),
    );
    await this.match(meta, file);
  }
  async remove(id: string, run: string) {
    if (!(await this.inspect(id, run))) return;
    await this.call(api + 'files/' + encodeURIComponent(id), { method: 'DELETE' });
  }
}
