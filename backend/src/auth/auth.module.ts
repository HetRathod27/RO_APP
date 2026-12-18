import { Global, Module } from '@nestjs/common';
import { JwtModule } from '@nestjs/jwt';
import { AuthService } from './auth.service';
import { AuthController } from './auth.controller';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { TenantGuard } from '../common/guards/tenant.guard';

function signingSecret() {
  const secret = process.env.JWT_ACCESS_SECRET;
  if (!secret || secret.trim().length < 32 || secret.includes('minimum-fallback'))
    throw new Error('Configure JWT_ACCESS_SECRET with at least 32 random characters');
  return secret;
}
@Global()
@Module({
  imports: [
    JwtModule.register({
      secret: signingSecret(),
      signOptions: { expiresIn: '15m' },
    }),
  ],
  controllers: [AuthController],
  providers: [AuthService, JwtAuthGuard, RolesGuard, TenantGuard],
  exports: [AuthService, JwtAuthGuard, RolesGuard, TenantGuard, JwtModule],
})
export class AuthModule {}
