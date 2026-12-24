import { Requires } from '../common/decorators/roles.decorator';
import { Role } from '@prisma/client';

import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiQuery, ApiResponse, ApiTags } from '@nestjs/swagger';
import { ROUnitsService } from './ro-units.service';
import { CreateROUnitDto } from './dto/create-ro-unit.dto';
import { UpdateROUnitDto } from './dto/update-ro-unit.dto';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { TenantGuard } from '../common/guards/tenant.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { AuthenticatedUser, CurrentUser } from '../common/decorators/current-user.decorator';

@ApiTags('ro-units')
@Controller('ro-units')
@UseGuards(JwtAuthGuard, TenantGuard, RolesGuard)
@Requires('products.manage')
@ApiBearerAuth()
export class ROUnitsController {
  constructor(private readonly roUnitsService: ROUnitsService) {}

  @Post()
  @ApiOperation({ summary: 'Register a new RO purifier unit for a customer' })
  @ApiResponse({ status: 201, description: 'RO unit created.' })
  @ApiResponse({ status: 409, description: 'Serial number already exists in business.' })
  create(@CurrentUser('businessId') businessId: string, @Body() dto: CreateROUnitDto) {
    return this.roUnitsService.create(businessId, dto);
  }

  @Post('installation/:jobId')
  @Requires('products.install')
  install(
    @CurrentUser() user: AuthenticatedUser,
    @Param('jobId', ParseUUIDPipe) jobId: string,
    @Body() dto: CreateROUnitDto,
  ) {
    return this.roUnitsService.create(user.businessId, dto, { jobId, user });
  }

  @Get()
  @Requires('products.view')
  @ApiOperation({ summary: 'List RO purifier units (optionally filtered by customer)' })
  @ApiQuery({ name: 'customerId', required: false })
  @ApiQuery({ name: 'isArchived', required: false, type: Boolean })
  findAll(
    @CurrentUser() user: AuthenticatedUser,
    @Query('customerId') customerId?: string,
    @Query('isArchived') isArchived?: string,
  ) {
    return this.roUnitsService.findAll(
      user.businessId,
      customerId,
      isArchived === 'true',
      user.role === Role.TECHNICIAN ? user.userId : undefined,
    );
  }

  @Get(':id')
  @Requires('products.view')
  @ApiOperation({ summary: 'Get RO purifier details and service history' })
  @ApiResponse({ status: 200, description: 'Returns unit details.' })
  @ApiResponse({ status: 404, description: 'Unit not found.' })
  findOne(@CurrentUser() user: AuthenticatedUser, @Param('id') unitId: string) {
    return this.roUnitsService.findOne(
      user.businessId,
      unitId,
      user.role === Role.TECHNICIAN ? user.userId : undefined,
    );
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Update RO purifier details' })
  @ApiResponse({ status: 200, description: 'Unit updated.' })
  @ApiResponse({ status: 409, description: 'Serial number already in use.' })
  update(
    @CurrentUser('businessId') businessId: string,
    @Param('id') unitId: string,
    @Body() dto: UpdateROUnitDto,
  ) {
    return this.roUnitsService.update(businessId, unitId, dto);
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Archive RO purifier unit' })
  @ApiResponse({ status: 200, description: 'Unit archived.' })
  archive(@CurrentUser('businessId') businessId: string, @Param('id') unitId: string) {
    return this.roUnitsService.archive(businessId, unitId);
  }
}
