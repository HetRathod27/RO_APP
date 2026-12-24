import { Body, Controller, Get, Patch, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { TenancyService } from './tenancy.service';
import { UpdateBusinessDto } from './dto/update-business.dto';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { TenantGuard } from '../common/guards/tenant.guard';
import { Requires } from '../common/decorators/roles.decorator';

import { CurrentUser } from '../common/decorators/current-user.decorator';

@ApiTags('businesses')
@Controller('businesses')
@UseGuards(JwtAuthGuard, TenantGuard, RolesGuard)
@ApiBearerAuth()
export class TenancyController {
  constructor(private readonly tenancyService: TenancyService) {}

  @Get('current')
  @Requires('settings.manage')
  @ApiOperation({ summary: 'Get current active business information' })
  @ApiResponse({ status: 200, description: 'Returns business profile and entity counts.' })
  getCurrentBusiness(@CurrentUser('businessId') businessId: string) {
    return this.tenancyService.getCurrentBusiness(businessId);
  }

  @Patch('current')
  @Requires('settings.manage')
  @ApiOperation({ summary: 'Update active business details (Owner only)' })
  @ApiResponse({ status: 200, description: 'Business details updated.' })
  @ApiResponse({ status: 403, description: 'Forbidden: Requires OWNER role.' })
  updateCurrentBusiness(
    @CurrentUser('businessId') businessId: string,
    @Body() dto: UpdateBusinessDto,
  ) {
    return this.tenancyService.updateCurrentBusiness(businessId, dto);
  }
}
