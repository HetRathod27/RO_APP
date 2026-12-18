import { Roles } from '../common/decorators/roles.decorator';
import { Role } from '@prisma/client';
import { Controller, Get, UseGuards, UseInterceptors } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { ReportsService } from './reports.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { TenantGuard } from '../common/guards/tenant.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { BigIntInterceptor } from '../common/interceptors/bigint.interceptor';

@ApiTags('reports')
@Controller('reports')
@UseGuards(JwtAuthGuard, TenantGuard, RolesGuard)
@UseInterceptors(BigIntInterceptor)
@Roles(Role.OWNER)
@ApiBearerAuth()
export class ReportsController {
  constructor(private readonly reportsService: ReportsService) {}

  @Get('summary')
  @ApiOperation({ summary: 'Get business operations, jobs, financial, inventory, and AMC summary' })
  @ApiResponse({ status: 200, description: 'Returns tenant-isolated business summary metrics.' })
  getBusinessSummary(@CurrentUser('businessId') businessId: string) {
    return this.reportsService.getBusinessSummary(businessId);
  }
}
