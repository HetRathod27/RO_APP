import { Module } from '@nestjs/common';
import { TerminusModule } from '@nestjs/terminus';
import { HealthController } from './health.controller';
import { PrismaHealthIndicator } from './prisma.health';

/**
 * HealthModule exposes the /api/v1/health endpoint.
 *
 * Uses @nestjs/terminus for structured health checks.
 * Checks included in Milestone 1:
 * - HTTP server responsiveness (built-in)
 * - Database connectivity (PrismaHealthIndicator)
 */
@Module({
  imports: [TerminusModule],
  controllers: [HealthController],
  providers: [PrismaHealthIndicator],
})
export class HealthModule {}
