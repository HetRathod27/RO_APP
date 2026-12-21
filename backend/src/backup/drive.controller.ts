import { Controller, Get, Query, Req, Res } from '@nestjs/common';
import { Request, Response } from 'express';
import { PrismaService } from '../prisma/prisma.service';
import { config, consent, digest, exchange, nonce } from './drive';

const cookie = '__Host-sterling-oauth';
const options = { httpOnly: true, secure: true, sameSite: 'lax' as const, path: '/' };
const valid = (s: unknown): s is string => typeof s === 'string' && /^[a-zA-Z0-9_-]{43}$/.test(s);
const failure = 'Google Drive connection failed. Return to Sterling and reconnect.';

// The mobile app opens a single-use owner-issued ticket in an external browser.
// Bind the returned authorization to that same browser without passing a JWT.
@Controller('backups/drive')
export class DriveController {
  constructor(private db: PrismaService) {}
  @Get('authorize')
  async authorize(@Query('ticket') ticket: string, @Res() res: Response) {
    res.set({ 'Cache-Control': 'no-store', 'Referrer-Policy': 'no-referrer' });
    if (!config() || !valid(ticket)) return res.status(400).send(failure);
    const state = nonce(),
      verifier = nonce();
    const claimed = await this.db.backupSettings.updateMany({
      where: { oauthHash: digest(ticket), oauthExpires: { gt: new Date() } },
      data: { oauthHash: digest(state + verifier) },
    });
    if (!claimed.count) return res.status(400).send(failure);
    res.cookie(cookie, verifier, { ...options, maxAge: 600000 });
    return res.redirect(consent(state, verifier));
  }
  @Get('callback')
  async callback(
    @Query('state') state: string,
    @Query('code') code: string,
    @Req() req: Request,
    @Res() res: Response,
  ) {
    res.set({ 'Cache-Control': 'no-store', 'Referrer-Policy': 'no-referrer' });
    const verifier = req.headers.cookie
      ?.split(';')
      .map((x) => x.trim())
      .find((x) => x.startsWith(cookie + '='))
      ?.slice(cookie.length + 1);
    res.clearCookie(cookie, options);
    if (
      !config() ||
      !valid(verifier) ||
      !valid(state) ||
      typeof code !== 'string' ||
      !code ||
      code.length > 4096
    )
      return res.status(400).send(failure);
    const oauthHash = digest(state + verifier);
    const row = await this.db.backupSettings.findUnique({
      where: { oauthHash },
      select: { businessId: true },
    });
    if (!row) return res.status(400).send(failure);
    const { businessId } = row;
    const claim = digest(nonce());
    const claimed = await this.db.backupSettings.updateMany({
      where: { businessId, oauthHash, oauthExpires: { gt: new Date() } },
      data: { oauthHash: claim },
    });
    if (!claimed.count) return res.status(400).send(failure);
    try {
      const driveToken = await exchange(businessId, code, verifier);
      const saved = await this.db.backupSettings.updateMany({
        where: { businessId, oauthHash: claim },
        data: { driveToken, oauthHash: null, oauthExpires: null, driveWarning: null },
      });
      if (saved.count)
        return res.send('Drive connected. Return to Sterling, refresh and choose Back up now.');
    } catch {
      /* Do not log codes, tokens or provider responses. */
    }
    return res.status(400).send(failure);
  }
}
