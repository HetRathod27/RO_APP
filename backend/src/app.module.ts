import { Module } from '@nestjs/common';
import { HealthModule } from './health/health.module';
import { PrismaModule } from './prisma/prisma.module';

/**
 * Root application module.
 *
 * Only modules required for Milestone 1 (foundation) are imported here.
 * Additional domain modules (Auth, Businesses, Customers, etc.) will be
 * added in their respective milestones after explicit authorization.
 */
@Module({
  imports: [PrismaModule, HealthModule],
})
export class AppModule {}
