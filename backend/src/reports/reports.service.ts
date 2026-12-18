import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { AMCContractStatus, JobStatus } from '@prisma/client';

@Injectable()
export class ReportsService {
  constructor(private readonly prisma: PrismaService) {}

  async getBusinessSummary(businessId: string) {
    const [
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
    ] = await Promise.all([
      this.prisma.serviceJob.groupBy({
        by: ['status'],
        where: { businessId },
        _count: { id: true },
      }),
      this.prisma.customer.count({
        where: { businessId, isArchived: false },
      }),
      this.prisma.rOUnit.count({
        where: { businessId, isArchived: false },
      }),
      this.prisma.invoice.findMany({
        where: { businessId },
        select: {
          totalPaise: true,
          paidAmountPaise: true,
          status: true,
        },
      }),
      this.prisma.payment.findMany({
        where: { businessId },
        select: { amountPaise: true },
      }),
      this.prisma.inventoryItem.findMany({
        where: { businessId },
        select: {
          quantityInStock: true,
          reorderThreshold: true,
        },
      }),
      this.prisma.aMCContract.findMany({
        where: { businessId },
        select: {
          status: true,
          totalVisitsAllowed: true,
          visitsUsed: true,
        },
      }),
    ]);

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
      totalInvoicedPaise += inv.totalPaise;
      totalPaidPaise += inv.paidAmountPaise;
      invoiceStatusCounts[inv.status] = (invoiceStatusCounts[inv.status] ?? 0) + 1;
    }

    let actualCollectionsPaise = BigInt(0);
    for (const p of payments) {
      actualCollectionsPaise += p.amountPaise;
    }

    const totalOutstandingPaise = totalInvoicedPaise - totalPaidPaise;

    // Format inventory metrics
    let totalStockUnits = 0;
    let lowStockCount = 0;
    for (const item of inventoryItems) {
      totalStockUnits += item.quantityInStock;
      if (item.quantityInStock <= item.reorderThreshold) {
        lowStockCount++;
      }
    }

    // Format AMC metrics
    let activeAmcCount = 0;
    let totalAllowedVisits = 0;
    let totalUsedVisits = 0;
    for (const amc of amcContracts) {
      if (amc.status === AMCContractStatus.ACTIVE) {
        activeAmcCount++;
        totalAllowedVisits += amc.totalVisitsAllowed;
        totalUsedVisits += amc.visitsUsed;
      }
    }

    return {
      overview: {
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
        totalCollectedPaise: actualCollectionsPaise,
        totalOutstandingPaise,
        invoicesCount: invoices.length,
        invoicesByStatus: invoiceStatusCounts,
      },
      inventory: {
        totalItemTypes: inventoryItems.length,
        totalStockUnits,
        lowStockCount,
      },
      amc: {
        activeContractsCount: activeAmcCount,
        totalVisitsAllowed: totalAllowedVisits,
        totalVisitsUsed: totalUsedVisits,
        remainingVisits: totalAllowedVisits - totalUsedVisits,
      },
    };
  }
}
