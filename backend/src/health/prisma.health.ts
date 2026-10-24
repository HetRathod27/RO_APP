import { Injectable } from '@nestjs/common';
import { HealthIndicator, HealthIndicatorResult, HealthCheckError } from '@nestjs/terminus';
import { PrismaService } from '../prisma/prisma.service';

/**
 * PrismaHealthIndicator checks database connectivity by running a
 * lightweight raw query (`SELECT 1`) through the PrismaClient connection.
 *
 * This verifies that the application can reach PostgreSQL and that
 * the connection pool is operational.
 */
@Injectable()
export class PrismaHealthIndicator extends HealthIndicator {
  constructor(private readonly prisma: PrismaService) {
    super();
  }

  async isHealthy(key: string): Promise<HealthIndicatorResult> {
    try {
      await this.prisma.$queryRaw`SELECT 1`;
      return this.getStatus(key, true);
    } catch {
      // Do not expose raw error details (connection string, credentials, etc.)
      throw new HealthCheckError(
        'Database health check failed',
        this.getStatus(key, false, { message: 'Database unreachable' }),
      );
    }
  }
}
