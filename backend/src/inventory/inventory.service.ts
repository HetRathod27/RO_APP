import { claim } from '../common/mutation';
import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { CreateInventoryItemDto } from './dto/create-item.dto';
import { UpdateInventoryItemDto } from './dto/update-item.dto';
import { AdjustStockDto } from './dto/adjust-stock.dto';
import { UseJobPartDto } from './dto/use-part.dto';
import { InventoryQueryDto } from './dto/inventory-query.dto';
import { InventoryReasonCode, JobStatus, Prisma } from '@prisma/client';

@Injectable()
export class InventoryService {
  constructor(private readonly prisma: PrismaService) {}

  async create(businessId: string, userId: string, dto: CreateInventoryItemDto) {
    const initialQty = dto.initialStock ?? 0;

    return this.prisma.$transaction(async (tx) => {
      const item = await tx.inventoryItem.create({
        data: {
          businessId,
          name: dto.name.trim(),
          unitPricePaise: dto.unitPricePaise,
          sku: dto.sku?.trim() ?? null,
          category: dto.category?.trim() ?? null,
          unit: dto.unit?.trim() ?? 'piece',
          reorderThreshold: dto.reorderThreshold ?? 0,
          quantityInStock: initialQty,
        },
      });

      if (initialQty > 0) {
        await tx.inventoryAdjustment.create({
          data: {
            businessId,
            inventoryItemId: item.id,
            delta: initialQty,
            reasonCode: InventoryReasonCode.PURCHASE_RECEIPT,
            notes: 'Initial inventory on hand',
            adjustedByUserId: userId,
          },
        });
      }

      return item;
    });
  }

  async findAll(businessId: string, query: InventoryQueryDto) {
    const where: Prisma.InventoryItemWhereInput = { businessId };

    if (query.category) {
      where.category = query.category;
    }

    if (query.search) {
      const term = query.search.trim();
      where.OR = [
        { name: { contains: term, mode: 'insensitive' } },
        { sku: { contains: term, mode: 'insensitive' } },
      ];
    }

    // Low stock filter: quantityInStock <= reorderThreshold
    if (query.lowStockOnly) {
      where.quantityInStock = {
        lte: this.prisma.inventoryItem.fields.reorderThreshold,
      };
    }

    const [total, items] = await Promise.all([
      this.prisma.inventoryItem.count({ where }),
      this.prisma.inventoryItem.findMany({
        where,
        skip: query.skip,
        take: query.limit ?? 20,
        orderBy: [{ name: 'asc' }, { id: 'asc' }],
      }),
    ]);

    const limit = query.limit ?? 20;
    const page = query.page ?? 1;

    return {
      items,
      meta: {
        total,
        page,
        limit,
        pages: Math.ceil(total / limit),
      },
    };
  }

  async findOne(businessId: string, itemId: string) {
    const item = await this.prisma.inventoryItem.findFirst({
      where: { id: itemId, businessId },
      include: {
        adjustments: {
          take: 10,
          orderBy: { adjustedAt: 'desc' },
          include: {
            adjustedByUser: { select: { id: true, name: true } },
          },
        },
        partUsages: {
          take: 10,
          orderBy: { createdAt: 'desc' },
          include: {
            serviceJob: { select: { id: true, serviceType: true, scheduledAt: true } },
            recordedByUser: { select: { id: true, name: true } },
          },
        },
      },
    });

    if (!item) {
      throw new NotFoundException('Inventory item not found');
    }

    return item;
  }

  async update(businessId: string, itemId: string, dto: UpdateInventoryItemDto) {
    await this.findOne(businessId, itemId);

    const data: Prisma.InventoryItemUpdateInput = {};
    if (dto.name !== undefined) data.name = dto.name.trim();
    if (dto.sku !== undefined) data.sku = dto.sku?.trim() ?? null;
    if (dto.category !== undefined) data.category = dto.category?.trim() ?? null;
    if (dto.unit !== undefined) data.unit = dto.unit?.trim() ?? 'piece';
    if (dto.reorderThreshold !== undefined) data.reorderThreshold = dto.reorderThreshold;

    return this.prisma.inventoryItem.update({
      where: { id: itemId },
      data,
    });
  }

  async adjustStock(businessId: string, itemId: string, actingUserId: string, dto: AdjustStockDto) {
    return this.prisma.$transaction(async (tx) => {
      await claim(tx, businessId, 'adjust-stock', dto.requestId);
      await tx.$queryRaw`SELECT id FROM inventory_items WHERE id=${itemId} AND business_id=${businessId} FOR UPDATE`;

      const item = await tx.inventoryItem.findFirst({ where: { businessId, id: itemId } });
      if (!item) throw new NotFoundException('Inventory item not found');

      const newStock = item.quantityInStock + dto.delta;

      // D-017: Negative stock is strictly rejected
      if (newStock < 0) {
        throw new BadRequestException(
          `INSUFFICIENT_STOCK: Stock cannot be reduced below zero (D-017). Current stock: ${item.quantityInStock}, requested deduction: ${Math.abs(dto.delta)}.`,
        );
      }

      const updatedItem = await tx.inventoryItem.update({
        where: { id: itemId },
        data: { quantityInStock: newStock },
      });

      const adjustment = await tx.inventoryAdjustment.create({
        data: {
          businessId,
          inventoryItemId: itemId,
          delta: dto.delta,
          reasonCode: dto.reasonCode,
          notes: dto.notes?.trim() ?? null,
          adjustedByUserId: actingUserId,
        },
      });

      return {
        item: updatedItem,
        adjustment,
      };
    });
  }

  async usePartOnJob(
    businessId: string,
    jobId: string,
    actingUserId: string,
    dto: UseJobPartDto,
    role?: string,
  ) {
    return this.prisma.$transaction(async (tx) => {
      await claim(tx, businessId, 'use-part', dto.requestId);
      await tx.$queryRaw`SELECT id FROM service_jobs WHERE id=${jobId} AND business_id=${businessId} FOR UPDATE`;

      // 1. Verify job belongs to this business
      const job = await tx.serviceJob.findFirst({
        where: {
          id: jobId,
          businessId,
          ...(role === 'TECHNICIAN' ? { assignedTechnician: { userId: actingUserId } } : {}),
        },
      });

      if (!job) {
        throw new NotFoundException('Service job not found');
      }

      if (job.status === JobStatus.COMPLETED || job.status === JobStatus.CANCELLED) {
        throw new BadRequestException(`Cannot add parts to a ${job.status} job.`);
      }

      await tx.$queryRaw`SELECT id FROM inventory_items WHERE id=${dto.inventoryItemId} AND business_id=${businessId} FOR UPDATE`;
      // 2. Verify inventory item belongs to this business
      const item = await tx.inventoryItem.findFirst({
        where: { id: dto.inventoryItemId, businessId },
      });

      if (!item) {
        throw new NotFoundException('Inventory item not found');
      }

      // 3. D-017: Stock must be sufficient
      if (item.quantityInStock < dto.quantityUsed) {
        throw new BadRequestException(
          `INSUFFICIENT_STOCK: Cannot consume ${dto.quantityUsed} "${item.name}". Only ${item.quantityInStock} available in stock (D-017).`,
        );
      }

      // 4. Atomic transaction: update stock, create part usage, create adjustment record

      await tx.inventoryItem.update({
        where: { id: dto.inventoryItemId },
        data: { quantityInStock: { decrement: dto.quantityUsed } },
      });

      const partUsage = await tx.jobPartUsage.create({
        data: {
          businessId,
          serviceJobId: jobId,
          inventoryItemId: dto.inventoryItemId,
          quantityUsed: dto.quantityUsed,
          recordedByUserId: actingUserId,
        },
        include: {
          inventoryItem: { select: { id: true, name: true, sku: true, unit: true } },
        },
      });

      await tx.inventoryAdjustment.create({
        data: {
          businessId,
          inventoryItemId: dto.inventoryItemId,
          delta: -dto.quantityUsed,
          reasonCode: InventoryReasonCode.JOB_USAGE,
          referenceJobId: jobId,
          notes: `Parts consumed on Service Job #${jobId.substring(0, 8)}`,
          adjustedByUserId: actingUserId,
        },
      });

      return partUsage;
    });
  }
}
