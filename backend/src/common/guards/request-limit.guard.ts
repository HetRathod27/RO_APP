import {
  CanActivate,
  ExecutionContext,
  HttpException,
  HttpStatus,
  Injectable,
} from '@nestjs/common';
import { Request } from 'express';
import { AuthenticatedUser } from '../decorators/current-user.decorator';

// Per-process fixed windows. Trust only Express's resolved address or the authenticated membership.
@Injectable()
export class RequestLimitGuard implements CanActivate {
  private readonly windows = new Map<string, { until: number; count: number }>();

  canActivate(context: ExecutionContext): boolean {
    const request = context.switchToHttp().getRequest<Request & { user?: AuthenticatedUser }>();
    const user = request.user;
    const key = user ? `upload:${user.businessId}:${user.userId}` : `login:${request.ip}`;
    const now = Date.now();
    // Expiration follows insertion order because hits never extend a window.
    for (const [id, window] of this.windows) {
      if (window.until > now) break;
      this.windows.delete(id);
    }
    const window = this.windows.get(key);
    if (window ? window.count >= (user ? 30 : 20) : this.windows.size >= 10000) {
      throw new HttpException('Too many requests', HttpStatus.TOO_MANY_REQUESTS);
    }
    if (window) window.count++;
    else this.windows.set(key, { until: now + 60000, count: 1 });
    return true;
  }
}
