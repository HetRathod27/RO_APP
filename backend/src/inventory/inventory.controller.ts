import { Requires } from '../common/decorators/roles.decorator';
import { Role } from '@prisma/client';
import { Body, Controller, Get, Param, Patch, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { InventoryService } from './inventory.service';
import { CreateInventoryItemDto } from './dto/create-item.dto';
import { UpdateInventoryItemDto } from './dto/update-item.dto';
import { AdjustStockDto } from './dto/adjust-stock.dto';
import { UseJobPartDto } from './dto/use-part.dto';
import { InventoryQueryDto } from './dto/inventory-query.dto';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { TenantGuard } from '../common/guards/tenant.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { AuthenticatedUser, CurrentUser } from '../common/decorators/current-user.decorator';

@ApiTags('inventory')
@Controller('inventory')
@UseGuards(JwtAuthGuard, TenantGuard, RolesGuard)
@ApiBearerAuth()
export class InventoryController {
  constructor(private readonly inventoryService: InventoryService) {}

  @Requires('inventory.manage')
  @Post()
  @ApiOperation({ summary: 'Create a new inventory item or part' })
  @ApiResponse({ status: 201, description: 'Inventory item created.' })
  create(@CurrentUser() user: AuthenticatedUser, @Body() dto: CreateInventoryItemDto) {
    return this.inventoryService.create(user.businessId, user.userId, dto);
  }

  @Get()
  @ApiOperation({ summary: 'List inventory items with search and low-stock filters' })
  @ApiResponse({ status: 200, description: 'Returns paginated inventory items.' })
  findAll(@CurrentUser() user: AuthenticatedUser, @Query() query: InventoryQueryDto) {
    return this.inventoryService.findAll(user.businessId, query).then((result) =>
      user.role === Role.OWNER
        ? result
        : {
            ...result,
            items: result.items.map(
              ({ id, name, sku, quantityInStock, unit, reorderThreshold }) => ({
                id,
                name,
                sku,
                quantityInStock,
                unit,
                reorderThreshold,
              }),
            ),
          },
    );
  }

  @Requires('inventory.manage')
  @Get(':id')
  @ApiOperation({ summary: 'Get inventory item details with adjustment and usage history' })
  @ApiResponse({ status: 200, description: 'Returns item details.' })
  @ApiResponse({ status: 404, description: 'Item not found.' })
  findOne(@CurrentUser('businessId') businessId: string, @Param('id') itemId: string) {
    return this.inventoryService.findOne(businessId, itemId);
  }

  @Requires('inventory.manage')
  @Patch(':id')
  @ApiOperation({ summary: 'Update item metadata (does not overwrite stock quantity, D-017)' })
  @ApiResponse({ status: 200, description: 'Item metadata updated.' })
  @ApiResponse({ status: 404, description: 'Item not found.' })
  update(
    @CurrentUser('businessId') businessId: string,
    @Param('id') itemId: string,
    @Body() dto: UpdateInventoryItemDto,
  ) {
    return this.inventoryService.update(businessId, itemId, dto);
  }

  @Requires('inventory.manage')
  @Post(':id/adjust')
  @ApiOperation({ summary: 'Adjust item stock quantity with mandatory reason code (D-017)' })
  @ApiResponse({ status: 200, description: 'Stock adjusted and adjustment record created.' })
  @ApiResponse({ status: 400, description: 'Insufficient stock: negative stock prevented.' })
  adjustStock(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id') itemId: string,
    @Body() dto: AdjustStockDto,
  ) {
    return this.inventoryService.adjustStock(user.businessId, itemId, user.userId, dto);
  }

  @Post('jobs/:jobId/use')
  @ApiOperation({ summary: 'Record parts consumed on a service job (D-017)' })
  @ApiResponse({ status: 201, description: 'Part usage recorded and stock decremented.' })
  @ApiResponse({ status: 400, description: 'Insufficient stock or invalid job.' })
  usePartOnJob(
    @CurrentUser() user: AuthenticatedUser,
    @Param('jobId') jobId: string,
    @Body() dto: UseJobPartDto,
  ) {
    return this.inventoryService.usePartOnJob(user.businessId, jobId, user.userId, dto, user.role);
  }
}
