import { breakdowns } from './analytics';
import { BadRequestException } from '@nestjs/common';
import { RangeDto, NearbyDto } from './queries';
import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { JobStatus } from '@prisma/client';

@Injectable()
export class ReportsService {
  constructor(private readonly prisma: PrismaService) {}

  async finance(businessId: string, q: RangeDto) {
    const start = new Date(q.from + 'T00:00:00+05:30');
    const end = new Date(Date.parse(q.to + 'T00:00:00+05:30') + 86400000);
    if (start >= end) throw new BadRequestException();
    const span = { gte: start, lt: end };
    const where = { businessId, paidAt: span };
    const [bills, collections, unbilled, refunds, methods, groups] = await this.prisma.$transaction(
      [
        this.prisma.invoice.aggregate({
          where: { businessId, issueDate: span },
          _sum: { totalPaise: true, discountPaise: true, paidAmountPaise: true },
        }),
        this.prisma.payment.aggregate({ where, _sum: { amountPaise: true } }),
        this.prisma.payment.aggregate({
          where: { ...where, invoiceId: null, allocation: null },
          _sum: { amountPaise: true },
        }),
        this.prisma.payment.aggregate({
          where: { ...where, amountPaise: { lt: 0 } },
          _sum: { amountPaise: true },
        }),
        this.prisma.payment.groupBy({
          by: ['method'],
          orderBy: { method: 'asc' },
          where,
          _sum: { amountPaise: true },
        }),
        breakdowns(this.prisma, businessId, start, end),
      ],
      { isolationLevel: 'RepeatableRead' },
    );
    const billed = bills._sum.totalPaise ?? 0n;
    return {
      billed,
      collections: collections._sum.amountPaise ?? 0n,
      unbilled: unbilled._sum.amountPaise ?? 0n,
      discounts: bills._sum.discountPaise ?? 0n,
      refunds: -(refunds._sum.amountPaise ?? 0n),
      outstanding: billed - (bills._sum.paidAmountPaise ?? 0n),
      groups,
      methods: Object.fromEntries(methods.map((m) => [m.method, m._sum?.amountPaise])),
    };
  }
  async nearby(businessId: string, q: NearbyDto) {
    const { latitude: lat, longitude: lng, radius, filter } = q;
    const dy = radius / 111;
    const dx = Math.min(180, dy / Math.cos((Math.min(90, Math.abs(lat) + dy) * Math.PI) / 180));
    const months = Number(filter) || 0;
    const items = await this.prisma.$queryRaw`
 WITH sites AS (
 SELECT a.id,a."customerId",a.latitude,a.longitude,c.name,c.phone,concat_ws(', ',a.lines,a.area,a.city) AS address,
 12742*asin(sqrt(least(1,power(sin(radians(a.latitude-${lat}::float8)/2),2)+cos(radians(a.latitude))*cos(radians(${lat}::float8))*power(sin(radians(a.longitude-${lng}::float8)/2),2)))) AS km
 FROM "CustomerAddress" a JOIN customers c ON c.id=a."customerId" AND c.business_id=a.business_id
 WHERE a.business_id=${businessId} AND NOT c.is_archived
 AND a.latitude BETWEEN ${lat - dy} AND ${lat + dy}
 AND (a.longitude BETWEEN ${lng - dx} AND ${lng + dx} OR abs(a.longitude-${lng}::float8)>=${360 - dx})
 ), details AS (
 SELECT s.*,u.category,u.model,u.id AS "productId",
 (SELECT max(j.updated_at) FROM service_jobs j WHERE j.business_id=${businessId} AND j.ro_unit_id=u.id AND j.status='COMPLETED' AND j.service_type='SERVICE') AS "lastService",
 EXISTS(SELECT FROM service_jobs j WHERE j.business_id=${businessId} AND j.ro_unit_id=u.id AND j.status NOT IN ('COMPLETED','CANCELLED')) AS pending,
 EXISTS(SELECT FROM amc_contracts ac WHERE ac.business_id=${businessId} AND ac.customer_id=s."customerId" AND (ac.ro_unit_id=u.id OR ac.ro_unit_id IS NULL) AND ac.status='ACTIVE' AND ac.end_date>=(now() AT TIME ZONE 'Asia/Kolkata')::date) AS amc
 FROM sites s LEFT JOIN ro_units u ON u."addressId"=s.id AND u.business_id=${businessId} AND u.status='ACTIVE' AND NOT u.is_archived
 WHERE s.km<=${radius})
 SELECT * FROM details WHERE CASE ${filter}::text WHEN 'all' THEN true WHEN 'pending' THEN pending WHEN 'amc' THEN amc WHEN 'never' THEN "lastService" IS NULL ELSE "lastService"<(now() AT TIME ZONE 'UTC')-make_interval(months=>${months}::int) END
 ORDER BY km,id,"productId" LIMIT 25 OFFSET ${(q.page - 1) * 25}`;
    const missing = await this.prisma.customer.count({
      where: {
        businessId,
        isArchived: false,
        addresses: { none: { businessId, latitude: { not: null }, longitude: { not: null } } },
      },
    });
    return { items, missing };
  }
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
      recentBackup,
      recentVisits,
      installations,
      todayVisits,
      overdueVisits,
      followUps,
      expiring,
      // 1. Job counts by status
      jobCounts,
      // 2. Customer and unit counts
      totalCustomers,
      totalRoUnits,
      // 3. Financial aggregates
      invoices,
      payments,
      // 5. AMC contract counts
      amcContracts,
    ] = await this.prisma.$transaction(
      [
        this.prisma.backupRun.findFirst({
          where: {
            businessId,
            status: 'VERIFIED',
            finishedAt: { gte: new Date(Date.now() - 36 * 3600000) },
          },
          select: { id: true },
        }),
        this.prisma.serviceJob.findMany({
          where: { businessId, customer: { businessId, isArchived: false } },
          orderBy: [{ updatedAt: 'desc' }, { id: 'asc' }],
          take: 3,
          select: { id: true, issueDescription: true, customer: { select: { name: true } } },
        }),
        this.prisma.serviceJob.count({
          where: {
            ...open,
            scheduledAt: { gte: start, lt: tomorrow },
            OR: [{ kind: 'INSTALLATION' }, { kind: null, serviceType: 'INSTALLATION' }],
          },
        }),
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
        serviceJobGroups,
        this.prisma.customer.count({
          where: { businessId, isArchived: false },
        }),
        this.prisma.rOUnit.count({
          where: { businessId, isArchived: false },
        }),
        invoiceGroups,
        this.prisma.payment.aggregate({ where: { businessId }, _sum: { amountPaise: true } }),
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
        backupDue: !recentBackup,
        recentVisits,
        installations,
        todayServices: todayVisits - installations,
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
      amc: {
        activeContractsCount: amcContracts._count,
        totalVisitsAllowed: totalAllowedVisits,
        totalVisitsUsed: totalUsedVisits,
        remainingVisits: totalAllowedVisits - totalUsedVisits,
      },
    };
  }
}
