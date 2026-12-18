import { Controller, Get } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiResponse } from '@nestjs/swagger';
import { HealthCheck, HealthCheckService } from '@nestjs/terminus';
import { PrismaHealthIndicator } from './prisma.health';

@ApiTags('health')
@Controller('health')
export class HealthController {
  constructor(
    private readonly health: HealthCheckService,
    private readonly prismaHealth: PrismaHealthIndicator,
  ) {}

  /**
   * GET /api/v1/health
   *
   * Returns the operational status of the server and its dependencies.
   * Response shape follows the @nestjs/terminus standard:
   * {
   *   "status": "ok" | "error" | "shutting_down",
   *   "info": { ... },
   *   "error": { ... },
   *   "details": { ... }
   * }
   *
   * HTTP 200 — all checks pass.
   * HTTP 503 — one or more checks fail.
   */
  @Get()
  @HealthCheck()
  @ApiOperation({
    summary: 'Health check',
    description: 'Returns server and database health status.',
  })
  @ApiResponse({ status: 200, description: 'All health checks passed.' })
  @ApiResponse({ status: 503, description: 'One or more health checks failed.' })
  check() {
    return this.health.check([() => this.prismaHealth.isHealthy('database')]);
  }
}
