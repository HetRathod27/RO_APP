import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { JobStatus } from '@prisma/client';

@Injectable()
export class ReportsService {
  constructor(private readonly prisma: PrismaService) {}

  async getBusinessSummary(businessId: string) {
    const today = new Date(Date.now() + 330 * 60000);
    today.setUTCHours(0, 0, 0, 0);
    const start = new Date(today.getTime() - 330 * 60000);
    const tomorrow = new Date(start.getTime() + 86400000);
    const open = {
      businessId,
      status: { in: [JobStatus.SCHEDULED, JobStatus.ASSIGNED, JobStatus.IN_PROGRESS] },
    };
    const invoiceGroups = this.prisma.invoice.groupBy({
      where: { businessId },
      by: ['status'],
      _count: true,
      _sum: { totalPaise: true, paidAmountPaise: true },
    });
    const serviceJobGroups = this.prisma.serviceJob.groupBy({
      by: ['status'],
      where: { businessId },
      _count: { id: true },
    });
    const [
      todayVisits,
      overdueVisits,
      followUps,
      expiring,
      lowStockCount,
      // 1. Job counts by status
      jobCounts,
      // 2. Customer and unit counts
      totalCustomers,
      totalRoUnits,
      // 3. Financial aggregates
      invoices,
      payments,
      // 4. Inventory counts
      inventoryItems,
      // 5. AMC contract counts
      amcContracts,
    ] = await this.prisma.$transaction(
      [
        this.prisma.serviceJob.count({
          where: { ...open, scheduledAt: { gte: start, lt: tomorrow } },
        }),
        this.prisma.serviceJob.count({ where: { ...open, scheduledAt: { lt: start } } }),
        this.prisma.reminder.count({
          where: { businessId, status: 'PENDING', dueDate: { lt: tomorrow } },
        }),
        this.prisma.aMCContract.count({
          where: {
            businessId,
            status: 'ACTIVE',
            endDate: { gte: today, lt: new Date(today.getTime() + 31 * 86400000) },
          },
        }),
        this.prisma.inventoryItem.count({
          where: {
            businessId,
            quantityInStock: { lte: this.prisma.inventoryItem.fields.reorderThreshold },
          },
        }),
        serviceJobGroups,
        this.prisma.customer.count({
          where: { businessId, isArchived: false },
        }),
        this.prisma.rOUnit.count({
          where: { businessId, isArchived: false },
        }),
        invoiceGroups,
        this.prisma.payment.aggregate({ where: { businessId }, _sum: { amountPaise: true } }),
        this.prisma.inventoryItem.aggregate({
          where: { businessId },
          _count: true,
          _sum: { quantityInStock: true },
        }),
        this.prisma.aMCContract.aggregate({
          where: {
            businessId,
            status: 'ACTIVE',
            startDate: { lt: new Date(today.getTime() + 86400000) },
            endDate: { gte: today },
          },
          _count: true,
          _sum: { totalVisitsAllowed: true, visitsUsed: true },
        }),
      ],
      { isolationLevel: 'RepeatableRead' },
    );
    // Format job metrics
    const jobsByStatus: Record<string, number> = {
      [JobStatus.SCHEDULED]: 0,
      [JobStatus.ASSIGNED]: 0,
      [JobStatus.IN_PROGRESS]: 0,
      [JobStatus.COMPLETED]: 0,
      [JobStatus.CANCELLED]: 0,
      [JobStatus.RESCHEDULE_REQUIRED]: 0,
    };
    let totalJobs = 0;
    for (const group of jobCounts) {
      jobsByStatus[group.status] = group._count.id;
      totalJobs += group._count.id;
    }

    // Format financial metrics (strictly in integer paise using BigInt)
    let totalInvoicedPaise = BigInt(0);
    let totalPaidPaise = BigInt(0);
    const invoiceStatusCounts: Record<string, number> = {
      UNPAID: 0,
      PARTIALLY_PAID: 0,
      PAID: 0,
    };

    for (const inv of invoices) {
      totalInvoicedPaise += inv._sum.totalPaise ?? BigInt(0);
      totalPaidPaise += inv._sum.paidAmountPaise ?? BigInt(0);
      invoiceStatusCounts[inv.status] = inv._count;
    }

    const totalAllowedVisits = amcContracts._sum.totalVisitsAllowed ?? 0;
    const totalUsedVisits = amcContracts._sum.visitsUsed ?? 0;
    return {
      overview: {
        todayVisits,
        overdueVisits,
        followUps,
        expiring,
        totalCustomers,
        totalRoUnits,
        totalJobs,
      },
      jobs: {
        total: totalJobs,
        byStatus: jobsByStatus,
      },
      financial: {
        totalInvoicedPaise,
        totalCollectedPaise: payments._sum.amountPaise ?? BigInt(0),
        totalOutstandingPaise: totalInvoicedPaise - totalPaidPaise,
        invoicesCount: invoices.reduce((sum, row) => sum + row._count, 0),
        invoicesByStatus: invoiceStatusCounts,
      },
      inventory: {
        totalItemTypes: inventoryItems._count,
        totalStockUnits: inventoryItems._sum.quantityInStock ?? 0,
        lowStockCount,
      },
      amc: {
        activeContractsCount: amcContracts._count,
        totalVisitsAllowed: totalAllowedVisits,
        totalVisitsUsed: totalUsedVisits,
        remainingVisits: totalAllowedVisits - totalUsedVisits,
      },
    };
  }
}
