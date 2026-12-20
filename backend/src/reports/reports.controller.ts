import { Query } from '@nestjs/common';
import { RangeDto, NearbyDto } from './queries';
import { Requires } from '../common/decorators/roles.decorator';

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
@Requires('reports.view')
@ApiBearerAuth()
export class ReportsController {
  constructor(private readonly reportsService: ReportsService) {}

  @Get('nearby')
  @Requires('location.nearby')
  nearby(@CurrentUser('businessId') id: string, @Query() query: NearbyDto) {
    return this.reportsService.nearby(id, query);
  }
  @Get('finance')
  finance(@CurrentUser('businessId') id: string, @Query() query: RangeDto) {
    return this.reportsService.finance(id, query);
  }
  @Get('summary')
  @ApiOperation({ summary: 'Get business operations, jobs, financial, and AMC summary' })
  @ApiResponse({ status: 200, description: 'Returns tenant-isolated business summary metrics.' })
  getBusinessSummary(@CurrentUser('businessId') businessId: string) {
    return this.reportsService.getBusinessSummary(businessId);
  }
}
