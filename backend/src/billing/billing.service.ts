import { IncomeDto } from './dto/income.dto';
import { claim } from '../common/mutation';
import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { CreateInvoiceDto } from './dto/create-invoice.dto';
import { RecordPaymentDto } from './dto/record-payment.dto';
import { InvoiceQueryDto } from './dto/invoice-query.dto';
import { InvoiceStatus, Prisma } from '@prisma/client';

@Injectable()
export class BillingService {
  constructor(private readonly prisma: PrismaService) {}

  private async lockJob(
    tx: Prisma.TransactionClient,
    businessId: string,
    customerId: string,
    jobId: string,
  ) {
    const jobs = await tx.$queryRaw<
      { id: string }[]
    >`SELECT id FROM service_jobs WHERE id=${jobId} AND business_id=${businessId} AND customer_id=${customerId} FOR UPDATE`;
    if (!jobs.length) throw new NotFoundException('Job not found');
  }

  async listUnallocatedIncome(businessId: string, customerId?: string, jobId?: string) {
    return this.prisma.payment.findMany({
      where: {
        businessId,
        invoiceId: null,
        allocation: null,
        amountPaise: { gt: 0 },
        ...(customerId ? { customerId } : {}),
        ...(jobId ? { jobId } : {}),
      },
      orderBy: [{ paidAt: 'desc' }, { id: 'asc' }],
      select: {
        id: true,
        customerId: true,
        jobId: true,
        type: true,
        method: true,
        amountPaise: true,
        paidAt: true,
        notes: true,
      },
    });
  }

  async income(businessId: string, recordedByUserId: string, dto: IncomeDto) {
    return this.prisma.$transaction(async (tx) => {
      await this.lockJob(tx, businessId, dto.customerId, dto.jobId);
      await claim(tx, businessId, 'record-payment', dto.requestId);
      if (await tx.invoice.findFirst({ where: { businessId, serviceJobId: dto.jobId } }))
        throw new BadRequestException('Record payment against existing invoice');
      return tx.payment.create({
        data: { ...dto, businessId, recordedByUserId, amountPaise: BigInt(dto.amountPaise) },
      });
    });
  }

  async createInvoice(businessId: string, actingUserId: string, dto: CreateInvoiceDto) {
    // 1. Verify customer belongs to this business
    const customer = await this.prisma.customer.findFirst({
      where: { id: dto.customerId, businessId },
    });
    if (!customer) {
      throw new NotFoundException('Customer not found in this business');
    }

    // 2. If serviceJobId provided, verify it belongs to this business and customer
    if (dto.serviceJobId) {
      const job = await this.prisma.serviceJob.findFirst({
        where: { id: dto.serviceJobId, businessId, customerId: dto.customerId },
      });
      if (!job) {
        throw new NotFoundException('Service job not found for this customer');
      }
    }

    // 3. Integer paise financial calculations (D-020)
    let subtotalPaise = BigInt(0);
    const preparedLineItems = dto.lineItems.map((item) => {
      const qty = BigInt(item.quantity);
      const rate = BigInt(item.unitRatePaise);
      const lineTotal = qty * rate;
      subtotalPaise += lineTotal;
      return {
        businessId,
        description: item.description.trim(),
        quantity: item.quantity,
        unitRatePaise: rate,
        lineTotalPaise: lineTotal,
        hsnSacCode: item.hsnSacCode?.trim() ?? null,
      };
    });

    const discountPaise = BigInt(dto.discountPaise ?? 0);
    if (discountPaise > subtotalPaise) throw new BadRequestException('Excess discount');
    const taxAmountPaise =
      dto.taxAmountPaise && dto.taxAmountPaise > 0
        ? BigInt(dto.taxAmountPaise)
        : dto.taxPercentBps && dto.taxPercentBps > 0
          ? ((subtotalPaise - discountPaise) * BigInt(dto.taxPercentBps) + 5000n) / 10000n
          : 0n;
    const totalPaise = subtotalPaise - discountPaise + taxAmountPaise;

    // 4. Sequential receipt number generation and invoice creation in transaction (D-019)
    return this.prisma.$transaction(async (tx) => {
      await claim(tx, businessId, 'create-invoice', dto.requestId);
      if (dto.serviceJobId) await this.lockJob(tx, businessId, dto.customerId, dto.serviceJobId);
      const payments = dto.serviceJobId
        ? await tx.payment.findMany({
            where: {
              businessId,
              jobId: dto.serviceJobId,
              customerId: dto.customerId,
              invoiceId: null,
              allocation: null,
            },
          })
        : [];
      const paidAmountPaise = payments.reduce((sum, p) => sum + p.amountPaise, 0n);
      if (paidAmountPaise > totalPaise)
        throw new BadRequestException('Existing income exceeds receipt total');
      const updatedBusiness = await tx.business.update({
        where: { id: businessId },
        data: { invoiceSequence: { increment: 1 } },
        select: { id: true, invoiceSequence: true, name: true, receiptSettings: true },
      });

      const receiptNumber = `REC-${updatedBusiness.id.substring(0, 4).toUpperCase()}-${String(
        updatedBusiness.invoiceSequence,
      ).padStart(5, '0')}`;

      const source = dto.serviceJobId
        ? await tx.serviceJob.findFirst({
            where: { businessId, id: dto.serviceJobId },
            select: {
              kind: true,
              serviceType: true,
              roUnit: {
                select: {
                  brand: true,
                  category: true,
                  model: true,
                  color: true,
                  capacityLitres: true,
                  geyserType: true,
                  serialNumber: true,
                  site: true,
                  components: { where: { businessId, replacedAt: null } },
                },
              },
            },
          })
        : null;
      const site = source?.roUnit?.site;
      const unit = source?.roUnit;
      const invoice = await tx.invoice.create({
        data: {
          businessId,
          customerId: dto.customerId,
          serviceJobId: dto.serviceJobId ?? null,
          receiptNumber,
          subtotalPaise,
          taxAmountPaise,
          totalPaise,
          paidAmountPaise,
          discountPaise,
          createdBy: actingUserId,
          receiptSnapshot: {
            businessName: updatedBusiness.name,
            settings: updatedBusiness.receiptSettings ?? {},
            customerName: customer.name,
            phone: customer.phone,
            address: [
              site?.lines ?? customer.address,
              site?.area,
              site?.city ?? customer.city,
              site?.pincode ?? customer.pincode,
            ]
              .filter(Boolean)
              .join(', '),
            reference: [customer.referenceSource, customer.referrerName]
              .filter(Boolean)
              .join(' · '),
            serviceType: source?.kind ?? source?.serviceType ?? null,
            taxPercentBps: dto.taxPercentBps ?? 0,
            product: unit
              ? {
                  brand: unit.brand,
                  category: unit.category,
                  model: unit.model,
                  color: unit.color,
                  capacityLitres: unit.capacityLitres,
                  geyserType: unit.geyserType,
                  serialNumber: unit.serialNumber,
                }
              : null,
            components: Object.fromEntries(
              (source?.roUnit?.components ?? []).map((c) => [
                c.type,
                c.identifier ?? String(c.value),
              ]),
            ),
          },
          status:
            paidAmountPaise === totalPaise ? 'PAID' : paidAmountPaise ? 'PARTIALLY_PAID' : 'UNPAID',
          gstin: dto.gstin?.trim() ?? null,
          lineItems: {
            create: preparedLineItems,
          },
        },
        include: {
          lineItems: true,
          customer: { select: { id: true, name: true, phone: true } },
        },
      });

      if (payments.length)
        await tx.paymentAllocation.createMany({
          data: payments.map((p) => ({
            businessId,
            paymentId: p.id,
            invoiceId: invoice.id,
            amountPaise: p.amountPaise,
            allocatedBy: actingUserId,
          })),
        });
      return invoice;
    });
  }

  async recordPayment(
    businessId: string,
    invoiceId: string,
    actingUserId: string,
    dto: RecordPaymentDto,
  ) {
    return this.prisma.$transaction(async (tx) => {
      await claim(tx, businessId, 'record-payment', dto.requestId);
      await tx.$queryRaw`SELECT id FROM invoices WHERE id=${invoiceId} AND business_id=${businessId} FOR UPDATE`;
      if (
        !Number.isSafeInteger(dto.amountPaise) ||
        !dto.amountPaise ||
        (dto.amountPaise > 0 && dto.referencePaymentId) ||
        (dto.type &&
          ((dto.amountPaise > 0 && dto.type !== 'RECEIPT') ||
            (dto.amountPaise < 0 && dto.type !== 'REFUND' && dto.type !== 'CORRECTION')))
      )
        throw new BadRequestException('Invalid payment amount, type, or reference');
      const invoice = await tx.invoice.findFirst({
        where: { id: invoiceId, businessId },
      });

      if (!invoice) {
        throw new NotFoundException('Invoice not found in this business');
      }

      const amountPaise = BigInt(dto.amountPaise);

      if (amountPaise > BigInt(0)) {
        // Payment: cannot exceed remaining balance
        const remainingBalance = invoice.totalPaise - invoice.paidAmountPaise;
        if (amountPaise > remainingBalance) {
          throw new BadRequestException(
            `Payment amount (${amountPaise} paise) exceeds remaining invoice balance (${remainingBalance} paise).`,
          );
        }
      } else {
        // Refund / Correction (D-021): amount < 0
        if (!dto.referencePaymentId) {
          throw new BadRequestException(
            'referencePaymentId is mandatory when recording a negative refund or correction payment (D-021).',
          );
        }

        const originalPayment = await tx.payment.findFirst({
          where: {
            id: dto.referencePaymentId,
            OR: [{ invoiceId }, { allocation: { businessId, invoiceId } }],
            businessId,
          },
        });

        if (!originalPayment) {
          throw new NotFoundException('Referenced original payment not found on this invoice');
        }

        if (originalPayment.amountPaise <= BigInt(0)) {
          throw new BadRequestException(
            'Referenced payment must be a positive original payment entry',
          );
        }

        const refunds = await tx.payment.aggregate({
          where: {
            invoiceId,
            businessId,
            referencePaymentId: dto.referencePaymentId,
            amountPaise: { lt: 0 },
          },
          _sum: { amountPaise: true },
        });
        if (
          originalPayment.amountPaise + (refunds._sum.amountPaise ?? BigInt(0)) + amountPaise <
          BigInt(0)
        )
          throw new BadRequestException('Refund exceeds original payment');
        // Check that refund does not exceed total paid amount
        if (invoice.paidAmountPaise + amountPaise < BigInt(0)) {
          throw new BadRequestException('Refund amount exceeds total paid amount on this invoice');
        }
      }

      const payment = await tx.payment.create({
        data: {
          businessId,
          invoiceId,
          amountPaise,
          customerId: invoice.customerId,
          jobId: invoice.serviceJobId,
          requestId: dto.requestId,
          type:
            amountPaise < 0n ? (dto.type === 'CORRECTION' ? 'CORRECTION' : 'REFUND') : 'RECEIPT',
          balanceBefore: invoice.totalPaise - invoice.paidAmountPaise,
          balanceAfter: invoice.totalPaise - invoice.paidAmountPaise - amountPaise,
          method: dto.method,
          referenceNumber: dto.referenceNumber?.trim() ?? null,
          referencePaymentId: dto.referencePaymentId ?? null,
          notes: dto.notes?.trim() ?? null,
          recordedByUserId: actingUserId,
        },
      });

      const newPaidAmount = invoice.paidAmountPaise + amountPaise;

      let newStatus: InvoiceStatus;
      if (newPaidAmount <= BigInt(0)) {
        newStatus = InvoiceStatus.UNPAID;
      } else if (newPaidAmount < invoice.totalPaise) {
        newStatus = InvoiceStatus.PARTIALLY_PAID;
      } else {
        newStatus = InvoiceStatus.PAID;
      }

      const updatedInvoice = await tx.invoice.update({
        where: { id: invoiceId },
        data: {
          paidAmountPaise: newPaidAmount,
          status: newStatus,
        },
      });

      return {
        payment,
        invoice: {
          id: updatedInvoice.id,
          receiptNumber: updatedInvoice.receiptNumber,
          totalPaise: updatedInvoice.totalPaise,
          paidAmountPaise: updatedInvoice.paidAmountPaise,
          status: updatedInvoice.status,
        },
      };
    });
  }

  async findInvoices(businessId: string, query: InvoiceQueryDto) {
    const where: Prisma.InvoiceWhereInput = { businessId };

    if (query.status) {
      where.status = query.status;
    }
    if (query.customerId) {
      where.customerId = query.customerId;
    }

    const [total, items] = await Promise.all([
      this.prisma.invoice.count({ where }),
      this.prisma.invoice.findMany({
        where,
        skip: query.skip,
        take: query.limit ?? 20,
        orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
        include: {
          customer: { select: { id: true, name: true, phone: true } },
          _count: { select: { lineItems: true, payments: true } },
        },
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

  async findOneInvoice(businessId: string, invoiceId: string) {
    const invoice = await this.prisma.invoice.findFirst({
      where: { id: invoiceId, businessId },
      include: {
        customer: true,
        serviceJob: {
          select: {
            id: true,
            serviceType: true,
            status: true,
            scheduledAt: true,
          },
        },
        lineItems: true,
        allocations: {
          where: { businessId },
          include: {
            payment: { include: { recordedByUser: { select: { id: true, name: true } } } },
          },
        },
        payments: {
          orderBy: { paidAt: 'desc' },
          include: {
            recordedByUser: { select: { id: true, name: true } },
            originalPayment: { select: { id: true, amountPaise: true, referenceNumber: true } },
          },
        },
      },
    });

    if (!invoice) {
      throw new NotFoundException('Invoice not found');
    }

    const { allocations, ...detail } = invoice;
    return {
      ...detail,
      payments: [...invoice.payments, ...allocations.map((a) => a.payment)].sort(
        (a, b) => b.paidAt.getTime() - a.paidAt.getTime(),
      ),
    };
  }

  async findPayments(businessId: string, invoiceId: string) {
    await this.findOneInvoice(businessId, invoiceId);

    return this.prisma.payment.findMany({
      where: { businessId, OR: [{ invoiceId }, { allocation: { businessId, invoiceId } }] },
      orderBy: { paidAt: 'desc' },
      include: {
        recordedByUser: { select: { id: true, name: true } },
      },
    });
  }
}
