import { Roles } from '../common/decorators/roles.decorator';
import { Role } from '@prisma/client';
import { Body, Controller, Get, Param, Patch, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { AMCService } from './amc.service';
import { CreateAMCContractDto } from './dto/create-amc.dto';
import { UpdateAMCContractDto } from './dto/update-amc.dto';
import { AMCQueryDto } from './dto/amc-query.dto';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { TenantGuard } from '../common/guards/tenant.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { CurrentUser } from '../common/decorators/current-user.decorator';

@ApiTags('amc')
@Controller('amc')
@UseGuards(JwtAuthGuard, TenantGuard, RolesGuard)
@Roles(Role.OWNER)
@ApiBearerAuth()
export class AMCController {
  constructor(private readonly amcService: AMCService) {}

  @Post()
  @ApiOperation({ summary: 'Create an AMC maintenance contract (D-018)' })
  @ApiResponse({ status: 201, description: 'AMC contract created.' })
  create(@CurrentUser('businessId') businessId: string, @Body() dto: CreateAMCContractDto) {
    return this.amcService.create(businessId, dto);
  }

  @Get()
  @ApiOperation({ summary: 'List AMC contracts with pagination and filters' })
  @ApiResponse({ status: 200, description: 'Returns paginated AMC contracts.' })
  findAll(@CurrentUser('businessId') businessId: string, @Query() query: AMCQueryDto) {
    return this.amcService.findAll(businessId, query);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get AMC contract details and covered jobs' })
  @ApiResponse({ status: 200, description: 'Returns contract details.' })
  @ApiResponse({ status: 404, description: 'Contract not found.' })
  findOne(@CurrentUser('businessId') businessId: string, @Param('id') contractId: string) {
    return this.amcService.findOne(businessId, contractId);
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Update AMC contract status or notes' })
  @ApiResponse({ status: 200, description: 'Contract updated.' })
  @ApiResponse({ status: 404, description: 'Contract not found.' })
  update(
    @CurrentUser('businessId') businessId: string,
    @Param('id') contractId: string,
    @Body() dto: UpdateAMCContractDto,
  ) {
    return this.amcService.update(businessId, contractId, dto);
  }
}
