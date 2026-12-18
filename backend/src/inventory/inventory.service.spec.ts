import { Test, TestingModule } from '@nestjs/testing';
import { InventoryService } from './inventory.service';
import { PrismaService } from '../prisma/prisma.service';
import { BadRequestException, NotFoundException } from '@nestjs/common';
import { InventoryReasonCode } from '@prisma/client';

describe('InventoryService', () => {
  let service: InventoryService;
  let prisma: {
    inventoryItem: {
      create: jest.Mock;
      findFirst: jest.Mock;
      findMany: jest.Mock;
      update: jest.Mock;
    };
    inventoryAdjustment: { create: jest.Mock };
    jobPartUsage: { create: jest.Mock };
    serviceJob: { findFirst: jest.Mock };
    $queryRaw: jest.Mock;
    $transaction: jest.Mock;
  };

  const businessId = 'biz-1';
  const userId = 'u-1';

  beforeEach(async () => {
    prisma = {
      inventoryItem: {
        create: jest.fn(),
        findFirst: jest.fn(),
        findMany: jest.fn(),
        update: jest.fn(),
      },
      inventoryAdjustment: { create: jest.fn() },
      jobPartUsage: { create: jest.fn() },
      serviceJob: { findFirst: jest.fn() },
      $queryRaw: jest.fn(),
      $transaction: jest.fn((callback) => callback(prisma)),
    };

    const module: TestingModule = await Test.createTestingModule({
      providers: [InventoryService, { provide: PrismaService, useValue: prisma }],
    }).compile();

    service = module.get<InventoryService>(InventoryService);
  });

  describe('adjustStock', () => {
    it('should throw NotFoundException if item does not exist for business', async () => {
      prisma.inventoryItem.findFirst.mockResolvedValue(null);

      await expect(
        service.adjustStock(businessId, 'item-missing', userId, {
          delta: 5,
          reasonCode: InventoryReasonCode.PURCHASE_RECEIPT,
        }),
      ).rejects.toThrow(NotFoundException);
    });

    it('should throw BadRequestException if negative stock would result', async () => {
      prisma.inventoryItem.findFirst.mockResolvedValue({
        id: 'item-1',
        businessId,
        quantityInStock: 3,
      });

      await expect(
        service.adjustStock(businessId, 'item-1', userId, {
          delta: -5,
          reasonCode: InventoryReasonCode.DAMAGED_SCRAP,
        }),
      ).rejects.toThrow(BadRequestException);
    });

    it('should apply valid stock adjustment and record audit entry', async () => {
      prisma.inventoryItem.findFirst.mockResolvedValue({
        id: 'item-1',
        businessId,
        quantityInStock: 10,
      });

      prisma.inventoryItem.update.mockResolvedValue({
        id: 'item-1',
        quantityInStock: 15,
      });

      const result = await service.adjustStock(businessId, 'item-1', userId, {
        delta: 5,
        reasonCode: InventoryReasonCode.PURCHASE_RECEIPT,
        notes: 'Received batch from vendor',
      });

      expect(prisma.inventoryAdjustment.create).toHaveBeenCalledWith({
        data: expect.objectContaining({
          inventoryItemId: 'item-1',
          delta: 5,
          reasonCode: InventoryReasonCode.PURCHASE_RECEIPT,
          adjustedByUserId: userId,
        }),
      });
      expect(prisma.inventoryItem.update).toHaveBeenCalledWith({
        where: { id: 'item-1' },
        data: { quantityInStock: 15 },
      });
      expect(result.item.quantityInStock).toBe(15);
    });
  });

  describe('usePartOnJob', () => {
    it('should throw NotFoundException if job does not exist for business', async () => {
      prisma.serviceJob.findFirst.mockResolvedValue(null);

      await expect(
        service.usePartOnJob(businessId, 'job-missing', userId, {
          inventoryItemId: 'item-1',
          quantityUsed: 1,
        }),
      ).rejects.toThrow(NotFoundException);
    });

    it('should throw BadRequestException if insufficient stock is available', async () => {
      prisma.serviceJob.findFirst.mockResolvedValue({
        id: 'job-1',
        businessId,
        status: 'IN_PROGRESS',
      });

      prisma.inventoryItem.findFirst.mockResolvedValue({
        id: 'item-1',
        businessId,
        name: 'Membrane',
        quantityInStock: 0,
      });

      await expect(
        service.usePartOnJob(businessId, 'job-1', userId, {
          inventoryItemId: 'item-1',
          quantityUsed: 2,
        }),
      ).rejects.toThrow(BadRequestException);
    });

    it('should atomically deduct inventory and create JobPartUsage and InventoryAdjustment', async () => {
      prisma.serviceJob.findFirst.mockResolvedValue({
        id: 'job-1',
        businessId,
        status: 'IN_PROGRESS',
      });

      prisma.inventoryItem.findFirst.mockResolvedValue({
        id: 'item-1',
        businessId,
        name: 'Sediment Filter',
        quantityInStock: 10,
      });

      prisma.jobPartUsage.create.mockResolvedValue({
        id: 'usage-1',
        serviceJobId: 'job-1',
        inventoryItemId: 'item-1',
        quantityUsed: 2,
      });

      const result = await service.usePartOnJob(businessId, 'job-1', userId, {
        inventoryItemId: 'item-1',
        quantityUsed: 2,
      });

      expect(prisma.inventoryItem.update).toHaveBeenCalledWith({
        where: { id: 'item-1' },
        data: { quantityInStock: { decrement: 2 } },
      });
      expect(prisma.inventoryAdjustment.create).toHaveBeenCalledWith({
        data: expect.objectContaining({
          inventoryItemId: 'item-1',
          delta: -2,
          reasonCode: InventoryReasonCode.JOB_USAGE,
        }),
      });
      expect(result.id).toBe('usage-1');
    });
  });
});
