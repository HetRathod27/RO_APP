import { SiteDto, CoordinatesDto } from './dto/site.dto';
import { Requires } from '../common/decorators/roles.decorator';
import { Role } from '@prisma/client';

import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { CustomersService } from './customers.service';
import { CreateCustomerDto } from './dto/create-customer.dto';
import { UpdateCustomerDto } from './dto/update-customer.dto';
import { CustomerQueryDto } from './dto/customer-query.dto';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { TenantGuard } from '../common/guards/tenant.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { AuthenticatedUser, CurrentUser } from '../common/decorators/current-user.decorator';

@ApiTags('customers')
@Controller('customers')
@UseGuards(JwtAuthGuard, TenantGuard, RolesGuard)
@Requires('customers.manage')
@ApiBearerAuth()
export class CustomersController {
  constructor(private readonly customersService: CustomersService) {}

  @Post()
  @ApiOperation({ summary: 'Create a new customer' })
  @ApiResponse({ status: 201, description: 'Customer created.' })
  create(@CurrentUser('businessId') businessId: string, @Body() dto: CreateCustomerDto) {
    return this.customersService.create(businessId, dto);
  }

  @Get()
  @Requires('customers.view')
  @ApiOperation({ summary: 'List and search customers with pagination' })
  @ApiResponse({ status: 200, description: 'Returns paginated customer list.' })
  findAll(@CurrentUser() user: AuthenticatedUser, @Query() query: CustomerQueryDto) {
    return this.customersService.findAll(
      user.businessId,
      query,
      user.role === Role.TECHNICIAN ? user.userId : undefined,
    );
  }

  @Post(':id/addresses')
  address(
    @CurrentUser('businessId') businessId: string,
    @Param('id') customerId: string,
    @Body() dto: SiteDto,
  ) {
    return this.customersService.addSite(businessId, customerId, dto);
  }
  @Patch(':id/addresses/:addressId/location')
  @Requires('location.capture')
  capture(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id') customerId: string,
    @Param('addressId') addressId: string,
    @Body() dto: CoordinatesDto,
  ) {
    return this.customersService.capture(user, customerId, addressId, dto);
  }
  @Get(':id')
  @Requires('customers.view')
  @ApiOperation({ summary: 'Get customer details by ID' })
  @ApiResponse({ status: 200, description: 'Returns customer details, units, and history.' })
  @ApiResponse({ status: 404, description: 'Customer not found.' })
  findOne(@CurrentUser() user: AuthenticatedUser, @Param('id') customerId: string) {
    return this.customersService.findOne(
      user.businessId,
      customerId,
      user.role === Role.TECHNICIAN ? user.userId : undefined,
    );
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Update customer details' })
  @ApiResponse({ status: 200, description: 'Customer updated.' })
  @ApiResponse({ status: 404, description: 'Customer not found.' })
  update(
    @CurrentUser('businessId') businessId: string,
    @Param('id') customerId: string,
    @Body() dto: UpdateCustomerDto,
  ) {
    return this.customersService.update(businessId, customerId, dto);
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Archive (soft-delete) customer' })
  @ApiResponse({ status: 200, description: 'Customer archived.' })
  @ApiResponse({ status: 404, description: 'Customer not found.' })
  archive(@CurrentUser('businessId') businessId: string, @Param('id') customerId: string) {
    return this.customersService.archive(businessId, customerId);
  }
}
