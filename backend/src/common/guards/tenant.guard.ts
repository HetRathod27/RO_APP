import { CanActivate, ExecutionContext, ForbiddenException, Injectable } from '@nestjs/common';
import { AuthenticatedUser } from '../decorators/current-user.decorator';

@Injectable()
export class TenantGuard implements CanActivate {
  canActivate(context: ExecutionContext): boolean {
    const request = context.switchToHttp().getRequest<{
      user: AuthenticatedUser;
      params: Record<string, string>;
      body: Record<string, unknown>;
      query: Record<string, string>;
    }>();

    const user = request.user;
    if (!user || !user.businessId) {
      throw new ForbiddenException('Tenant context cannot be resolved for this request');
    }

    // Security check: If a client attempt to supply a foreign business_id or businessId
    // in body or query, reject immediately to prevent IDOR spoofing attempts.
    const foreignBusinessId =
      request.body?.businessId ??
      request.body?.business_id ??
      request.query?.businessId ??
      request.query?.business_id;

    if (foreignBusinessId && foreignBusinessId !== user.businessId) {
      throw new ForbiddenException(
        'Cross-tenant operation forbidden: foreign business identifier detected',
      );
    }

    return true;
  }
}
