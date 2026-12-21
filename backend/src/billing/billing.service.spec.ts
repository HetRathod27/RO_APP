import { Test, TestingModule } from '@nestjs/testing';
import { BillingService } from './billing.service';
import { PrismaService } from '../prisma/prisma.service';
import { BadRequestException, NotFoundException } from '@nestjs/common';
import { InvoiceStatus, PaymentMethod } from '@prisma/client';

describe('BillingService', () => {
  let service: BillingService;
  let prisma: {
    customer: { findFirst: jest.Mock };
    serviceJob: { findFirst: jest.Mock };
    business: { update: jest.Mock };
    invoice: {
      create: jest.Mock;
      findFirst: jest.Mock;
      update: jest.Mock;
    };
    payment: {
      create: jest.Mock;
      findFirst: jest.Mock;
      findMany: jest.Mock;
    };
    $queryRaw: jest.Mock;
    $transaction: jest.Mock;
  };

  const businessId = 'biz-1';
  const userId = 'u-1';

  beforeEach(async () => {
    prisma = {
      customer: { findFirst: jest.fn() },
      serviceJob: { findFirst: jest.fn() },
      business: { update: jest.fn() },
      invoice: {
        create: jest.fn(),
        findFirst: jest.fn(),
        update: jest.fn(),
      },
      payment: {
        create: jest.fn(),
        findFirst: jest.fn(),
        findMany: jest.fn(),
      },
      $queryRaw: jest.fn(),
      $transaction: jest.fn((callback) => callback(prisma)),
    };

    const module: TestingModule = await Test.createTestingModule({
      providers: [BillingService, { provide: PrismaService, useValue: prisma }],
    }).compile();

    service = module.get<BillingService>(BillingService);
  });

  describe('createInvoice', () => {
    it('should throw NotFoundException if customer does not exist for business', async () => {
      prisma.customer.findFirst.mockResolvedValue(null);

      await expect(
        service.createInvoice(businessId, userId, {
          customerId: 'cust-missing',
          lineItems: [{ description: 'Filter replacement', quantity: 1, unitRatePaise: 50000 }],
        }),
      ).rejects.toThrow(NotFoundException);
    });

    it('should calculate paise correctly, support taxPercentBps and format sequential receipt number', async () => {
      prisma.customer.findFirst.mockResolvedValue({ id: 'cust-1', businessId });
      prisma.business.update.mockResolvedValue({ id: 'biz-1', invoiceSequence: 5 });

      prisma.invoice.create.mockImplementation(({ data }) => ({
        id: 'inv-1',
        ...data,
      }));

      const result = await service.createInvoice(businessId, userId, {
        customerId: 'cust-1',
        taxAmountPaise: 1800, // 18 Rs tax
        lineItems: [
          { description: 'Filter', quantity: 2, unitRatePaise: 50000 }, // 100000
          { description: 'Labour', quantity: 1, unitRatePaise: 30000 }, // 30000
        ],
      });

      // Subtotal: 100000 + 30000 = 130000 paise. Total: 130000 + 1800 = 131800 paise.
      expect(result.subtotalPaise).toBe(BigInt(130000));
      expect(result.totalPaise).toBe(BigInt(131800));
      expect(result.receiptNumber).toMatch(/^REC-[A-Z0-9-]+-00005$/);

      const percentResult = await service.createInvoice(businessId, userId, {
        customerId: 'cust-1',
        discountPaise: 5000,
        taxPercentBps: 500, // 5.00% of (130000 - 5000 = 125000) = 6250
        lineItems: [
          { description: 'Filter', quantity: 2, unitRatePaise: 50000 },
          { description: 'Labour', quantity: 1, unitRatePaise: 30000 },
        ],
      });
      expect(percentResult.taxAmountPaise).toBe(BigInt(6250));
      expect(percentResult.totalPaise).toBe(BigInt(131250));
    });
  });

  describe('recordPayment', () => {
    it('should reject payment exceeding remaining invoice balance', async () => {
      prisma.invoice.findFirst.mockResolvedValue({
        id: 'inv-1',
        businessId,
        paidAmountPaise: BigInt(0),
        totalPaise: BigInt(50000), // 500 Rs total
      });

      await expect(
        service.recordPayment(businessId, 'inv-1', userId, {
          amountPaise: 60000,
          method: PaymentMethod.CASH,
        }),
      ).rejects.toThrow(BadRequestException);
    });

    it('should require referencePaymentId for negative payment (refund)', async () => {
      prisma.invoice.findFirst.mockResolvedValue({
        id: 'inv-1',
        businessId,
        paidAmountPaise: BigInt(50000),
        totalPaise: BigInt(50000),
      });

      await expect(
        service.recordPayment(businessId, 'inv-1', userId, {
          amountPaise: -20000,
          method: PaymentMethod.CASH,
        }),
      ).rejects.toThrow(BadRequestException);
    });

    it('should record payment and update invoice status to PAID when balance reaches 0', async () => {
      prisma.invoice.findFirst.mockResolvedValue({
        id: 'inv-1',
        businessId,
        paidAmountPaise: BigInt(0),
        totalPaise: BigInt(50000),
      });

      prisma.payment.create.mockResolvedValue({
        id: 'pay-1',
        invoiceId: 'inv-1',
        amountPaise: BigInt(50000),
        method: PaymentMethod.UPI,
      });

      prisma.invoice.update.mockResolvedValue({
        id: 'inv-1',
        paidAmountPaise: BigInt(50000),
        status: InvoiceStatus.PAID,
      });

      const result = await service.recordPayment(businessId, 'inv-1', userId, {
        amountPaise: 50000,
        method: PaymentMethod.UPI,
      });

      expect(prisma.invoice.update).toHaveBeenCalledWith({
        where: { id: 'inv-1' },
        data: {
          paidAmountPaise: BigInt(50000),
          status: InvoiceStatus.PAID,
        },
      });
      expect(result.payment.id).toBe('pay-1');
    });

    it('should update invoice status to PARTIALLY_PAID for partial payment', async () => {
      prisma.invoice.findFirst.mockResolvedValue({
        id: 'inv-1',
        businessId,
        paidAmountPaise: BigInt(0),
        totalPaise: BigInt(50000),
      });

      prisma.payment.create.mockResolvedValue({
        id: 'pay-2',
        invoiceId: 'inv-1',
        amountPaise: BigInt(20000),
        method: PaymentMethod.CASH,
      });

      prisma.invoice.update.mockResolvedValue({
        id: 'inv-1',
        paidAmountPaise: BigInt(20000),
        status: InvoiceStatus.PARTIALLY_PAID,
      });

      await service.recordPayment(businessId, 'inv-1', userId, {
        amountPaise: 20000,
        method: PaymentMethod.CASH,
      });

      expect(prisma.invoice.update).toHaveBeenCalledWith({
        where: { id: 'inv-1' },
        data: {
          paidAmountPaise: BigInt(20000),
          status: InvoiceStatus.PARTIALLY_PAID,
        },
      });
    });
  });
});
