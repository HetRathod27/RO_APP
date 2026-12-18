import { Body, Controller, Get, Param, Patch, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { TechniciansService } from './technicians.service';
import { CreateTechnicianDto } from './dto/create-technician.dto';
import { UpdateTechnicianDto } from './dto/update-technician.dto';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { TenantGuard } from '../common/guards/tenant.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Roles } from '../common/decorators/roles.decorator';
import { Role } from '@prisma/client';
import { CurrentUser } from '../common/decorators/current-user.decorator';

@ApiTags('technicians')
@Controller('technicians')
@UseGuards(JwtAuthGuard, TenantGuard, RolesGuard)
@Roles(Role.OWNER)
@ApiBearerAuth()
export class TechniciansController {
  constructor(private readonly techniciansService: TechniciansService) {}

  @Post()
  @ApiOperation({ summary: 'Onboard a technician into the business (Owner only)' })
  @ApiResponse({ status: 201, description: 'Technician onboarded successfully.' })
  @ApiResponse({ status: 409, description: 'User already belongs to this business.' })
  create(@CurrentUser('businessId') businessId: string, @Body() dto: CreateTechnicianDto) {
    return this.techniciansService.create(businessId, dto);
  }

  @Get()
  @ApiOperation({ summary: 'List all technicians in the business (Owner only)' })
  @ApiResponse({ status: 200, description: 'Returns list of technicians.' })
  findAll(@CurrentUser('businessId') businessId: string) {
    return this.techniciansService.findAll(businessId);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get technician details and recent jobs (Owner only)' })
  @ApiResponse({ status: 200, description: 'Returns technician details.' })
  @ApiResponse({ status: 404, description: 'Technician not found.' })
  findOne(@CurrentUser('businessId') businessId: string, @Param('id') membershipId: string) {
    return this.techniciansService.findOne(businessId, membershipId);
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Update technician status (ACTIVE / INACTIVE) (Owner only)' })
  @ApiResponse({ status: 200, description: 'Technician status updated.' })
  @ApiResponse({ status: 404, description: 'Technician not found.' })
  update(
    @CurrentUser('businessId') businessId: string,
    @Param('id') membershipId: string,
    @Body() dto: UpdateTechnicianDto,
  ) {
    return this.techniciansService.update(businessId, membershipId, dto);
  }
}
