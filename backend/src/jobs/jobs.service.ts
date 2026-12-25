import { StorageService } from '../ro-units/storage.service';
import { ActivityDto } from './dto/activity.dto';
import { ProductCategory } from '@prisma/client';
import { allowed } from '../common/decorators/roles.decorator';
import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { CreateJobDto } from './dto/create-job.dto';
import { UpdateJobStatusDto } from './dto/update-job-status.dto';
import { RescheduleJobDto } from './dto/reschedule-job.dto';
import { AssignTechnicianDto } from './dto/assign-technician.dto';
import { JobQueryDto } from './dto/job-query.dto';
import { JobStatus, Prisma, Role } from '@prisma/client';

function covers(
  contract: { startDate: Date; endDate: Date; roUnitId: string | null },
  unit: string | null | undefined,
  at: Date,
) {
  const day = new Date(at.getTime() + 330 * 60000).toISOString().slice(0, 10);
  return (
    (!contract.roUnitId || contract.roUnitId === unit) &&
    contract.startDate.toISOString().slice(0, 10) <= day &&
    day <= contract.endDate.toISOString().slice(0, 10)
  );
}
const installationSiteFields = {
  id: true,
  label: true,
  lines: true,
  area: true,
  city: true,
  pincode: true,
  latitude: true,
  longitude: true,
} as const;

@Injectable()
export class JobsService {
  async activity(businessId: string, dto: ActivityDto) {
    const { id, ...data } = dto;
    if (id) {
      const result = await this.prisma.serviceActivity.updateMany({
        where: { businessId, id, category: dto.category },
        data,
      });
      if (!result.count) throw new NotFoundException();
      return result;
    }
    return this.prisma.serviceActivity.create({ data: { ...data, businessId } });
  }
  catalogue(businessId: string, category: ProductCategory) {
    return this.prisma.serviceActivity.findMany({
      where: { businessId, category, active: true },
      orderBy: [{ sortOrder: 'asc' }, { name: 'asc' }],
    });
  }

  constructor(
    private readonly prisma: PrismaService,
    private readonly storage: StorageService,
  ) {}

  async create(businessId: string, actingUserId: string, dto: CreateJobDto) {
    const registerOnSite = dto.serviceType === 'INSTALLATION' && !dto.roUnitId;
    if (registerOnSite !== !!dto.installationAddressId)
      throw new BadRequestException('Choose either a product or an installation address');
    if (
      registerOnSite &&
      !(await this.prisma.customerAddress.findFirst({
        where: { businessId, customerId: dto.customerId, id: dto.installationAddressId },
        select: { id: true },
      }))
    )
      throw new NotFoundException('Installation address not found');
    if (dto.amcContractId && !dto.amcCovered)
      throw new BadRequestException('Coverage required for linked contract');
    // 1. Verify customer belongs to this business
    const customer = await this.prisma.customer.findFirst({
      where: { id: dto.customerId, businessId },
    });
    if (!customer) {
      throw new NotFoundException('Customer not found in this business');
    }

    // 2. If roUnitId provided, verify it belongs to this business and customer
    if (dto.roUnitId) {
      const roUnit = await this.prisma.rOUnit.findFirst({
        where: { id: dto.roUnitId, businessId, customerId: dto.customerId },
      });
      if (!roUnit) {
        throw new NotFoundException('RO unit not found for this customer');
      }
    }

    // 3. If assignedTechnicianId provided, verify it belongs to this business
    if (dto.assignedTechnicianId) {
      const techMembership = await this.prisma.businessMembership.findFirst({
        where: {
          id: dto.assignedTechnicianId,
          businessId,
          role: Role.TECHNICIAN,
          status: 'ACTIVE',
        },
      });
      if (!techMembership) {
        throw new NotFoundException('Assigned technician not found in this business');
      }
    }

    // 4. Validate AMC contract if amcCovered is requested (D-018)
    if (dto.amcCovered) {
      if (!dto.amcContractId) {
        throw new BadRequestException('amcContractId is required when amcCovered is true');
      }

      const contract = await this.prisma.aMCContract.findFirst({
        where: { id: dto.amcContractId, businessId, customerId: dto.customerId },
      });

      if (!contract) {
        throw new NotFoundException('AMC contract not found for this customer');
      }

      if (
        contract.status !== 'ACTIVE' ||
        !covers(contract, dto.roUnitId, new Date(dto.scheduledAt ?? Date.now()))
      ) {
        throw new BadRequestException(
          'Cannot mark job as AMC covered: contract is expired or inactive',
        );
      }

      if (contract.visitsUsed >= contract.totalVisitsAllowed) {
        throw new BadRequestException(
          'Cannot mark job as AMC covered: all allowed visits have been consumed',
        );
      }
    }

    const initialStatus = dto.assignedTechnicianId ? JobStatus.ASSIGNED : JobStatus.SCHEDULED;

    return this.prisma.$transaction(async (tx) => {
      const job = await tx.serviceJob.create({
        data: {
          businessId,
          customerId: dto.customerId,
          installationAddressId: dto.installationAddressId,
          roUnitId: dto.roUnitId ?? null,
          kind:
            dto.serviceType === 'INSTALLATION'
              ? 'INSTALLATION'
              : dto.serviceType === 'REPAIR'
                ? 'REPAIR'
                : 'SERVICE',
          serviceType: dto.serviceType?.trim() || 'SERVICE',
          issueDescription: dto.issueDescription.trim(),
          scheduledAt: dto.scheduledAt ? new Date(dto.scheduledAt) : null,
          status: initialStatus,
          assignedTechnicianId: dto.assignedTechnicianId ?? null,
          amcCovered: dto.amcCovered ?? false,
          amcContractId: dto.amcCovered ? dto.amcContractId : null,
        },
      });

      // Record initial creation in status history (D-015)
      await tx.jobStatusHistory.create({
        data: {
          serviceJobId: job.id,
          previousStatus: JobStatus.SCHEDULED,
          newStatus: initialStatus,
          reason: 'Initial job creation',
          changedByUserId: actingUserId,
        },
      });

      // If scheduled date provided at creation, record in schedule history (D-016)
      if (dto.scheduledAt) {
        await tx.jobScheduleHistory.create({
          data: {
            serviceJobId: job.id,
            previousScheduledAt: null,
            newScheduledAt: new Date(dto.scheduledAt),
            reason: 'Initial schedule',
            changedByUserId: actingUserId,
          },
        });
      }

      return job;
    });
  }

  async findAll(businessId: string, query: JobQueryDto, technician?: string) {
    const where: Prisma.ServiceJobWhereInput = {
      businessId,
      ...(technician ? { assignedTechnician: { userId: technician } } : {}),
    };

    if (query.schedule) {
      where.status = { in: ['ASSIGNED', 'SCHEDULED', 'IN_PROGRESS'] };
    } else if (query.status) {
      where.status = query.status;
    }
    if (query.customerId) {
      where.customerId = query.customerId;
    }
    if (query.technicianId) {
      where.assignedTechnicianId = query.technicianId;
    }
    if (query.fromScheduledAt || query.toScheduledAt) {
      where.scheduledAt = {};
      if (query.fromScheduledAt) {
        where.scheduledAt.gte = new Date(query.fromScheduledAt);
      }
      if (query.toScheduledAt) {
        where.scheduledAt.lte = new Date(query.toScheduledAt);
      }
    }

    const [total, items] = await Promise.all([
      this.prisma.serviceJob.count({ where }),
      this.prisma.serviceJob.findMany({
        where,
        skip: query.skip,
        take: query.limit ?? 20,
        orderBy: query.schedule
          ? [{ scheduledAt: 'asc' }, { id: 'asc' }]
          : [{ createdAt: 'desc' }, { id: 'asc' }],
        include: {
          customer: {
            select: { id: true, name: true, phone: true, address: true },
          },
          installationSite: { select: installationSiteFields },
          roUnit: {
            select: {
              id: true,
              brand: true,
              model: true,
              serialNumber: true,
              category: true,
              site: {
                select: {
                  id: true,
                  lines: true,
                  area: true,
                  city: true,
                  pincode: true,
                  latitude: true,
                  longitude: true,
                },
              },
              ...(query.schedule
                ? ({
                    photos: {
                      where: { businessId, status: 'READY' },
                      orderBy: { isPrimary: 'desc' },
                      take: 1,
                      select: { id: true },
                    },
                    serviceJobs: {
                      where: { businessId, status: 'COMPLETED' },
                      orderBy: { updatedAt: 'desc' },
                      take: 1,
                      select: { issueDescription: true, completionNotes: true },
                    },
                  } as const)
                : {}),
            },
          },
          assignedTechnician: {
            include: {
              user: { select: { id: true, name: true, phone: true } },
            },
          },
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

  async findOne(businessId: string, jobId: string, technician?: string) {
    const job = await this.prisma.serviceJob.findFirst({
      where: {
        id: jobId,
        businessId,
        ...(technician ? { assignedTechnician: { userId: technician } } : {}),
      },
      include: {
        customer: technician
          ? { select: { id: true, name: true, address: true, phone: true } }
          : true,
        installationSite: { select: installationSiteFields },
        activities: { where: { businessId } },
        roUnit: {
          include: {
            site: {
              select: {
                id: true,
                lines: true,
                area: true,
                city: true,
                pincode: true,
                latitude: true,
                longitude: true,
              },
            },
            photos: {
              where: { businessId, status: 'READY' },
              orderBy: { isPrimary: 'desc' },
              take: 1,
              select: { id: true },
            },
            serviceJobs: {
              where: { businessId, status: 'COMPLETED', id: { not: jobId } },
              orderBy: { updatedAt: 'desc' },
              take: 3,
              select: {
                id: true,
                kind: true,
                issueDescription: true,
                completionNotes: true,
                scheduledAt: true,
                updatedAt: true,
              },
            },
            components: { where: { businessId, replacedAt: null } },
          },
        },
        assignedTechnician: {
          include: {
            user: { select: { id: true, name: true, email: true, phone: true } },
          },
        },
        amcContract: !technician,
        statusHistory: {
          orderBy: { changedAt: 'desc' },
          include: {
            changedByUser: { select: { id: true, name: true } },
          },
        },
        scheduleHistory: {
          orderBy: { changedAt: 'desc' },
          include: {
            changedByUser: { select: { id: true, name: true } },
          },
        },
        partUsages: {
          include: {
            inventoryItem: { select: { id: true, name: true, unit: true, sku: true } },
          },
        },
        invoices: !technician,
      },
    });

    if (!job) {
      throw new NotFoundException('Service job not found');
    }

    if (
      job.installationAddressId &&
      !job.roUnitId &&
      ['ASSIGNED', 'IN_PROGRESS'].includes(job.status)
    ) {
      const installationModels = await this.prisma.roModel.findMany({
        where: { businessId, active: true },
        select: { id: true, name: true, active: true, referenceThumbnail: true },
        orderBy: { name: 'asc' },
      });
      return {
        ...job,
        installationModels: await this.storage.withPreviews(businessId, installationModels),
      };
    }
    return job;
  }

  async updateStatus(
    businessId: string,
    jobId: string,
    actingUserId: string,
    actingRole: Role,
    dto: UpdateJobStatusDto,
  ) {
    const job = await this.findOne(
      businessId,
      jobId,
      actingRole === Role.TECHNICIAN ? actingUserId : undefined,
    );

    if (job.status === 'COMPLETED' && dto.status === 'COMPLETED') return job;
    if (dto.status !== 'COMPLETED' && (dto.components?.length || dto.activityIds?.length))
      throw new BadRequestException('Complete the job to record work');
    // 1. Terminal states are immutable in V1 (D-015)
    if (job.status === JobStatus.COMPLETED || job.status === JobStatus.CANCELLED) {
      throw new BadRequestException(
        `Job is in terminal state "${job.status}". Terminal states cannot be changed in V1 (D-015).`,
      );
    }

    if (job.status === 'SCHEDULED' && dto.status === 'IN_PROGRESS' && actingRole !== 'OWNER')
      throw new ForbiddenException();
    // 2. Validate valid forward transitions (D-015)
    this.assertValidTransition(job.status, dto.status);

    if (dto.status === JobStatus.ASSIGNED || dto.status === JobStatus.SCHEDULED)
      throw new BadRequestException('Use assign or reschedule');
    // 3. Authority checks (D-016)
    if (dto.status === JobStatus.CANCELLED) {
      if (!allowed(actingRole, 'jobs.cancel')) {
        throw new ForbiddenException(
          'Only business owners have the authority to cancel jobs (D-016).',
        );
      }
      if (job.status === JobStatus.IN_PROGRESS && (!dto.reason || dto.reason.trim().length === 0)) {
        throw new BadRequestException(
          'A mandatory cancellation reason is required when cancelling an IN_PROGRESS job (D-016).',
        );
      }
    }

    if (
      dto.status === JobStatus.RESCHEDULE_REQUIRED &&
      (!dto.reason || dto.reason.trim().length === 0)
    ) {
      throw new BadRequestException(
        'A mandatory reason is required when transitioning to RESCHEDULE_REQUIRED (D-015, D-016).',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const claimed = await tx.serviceJob.updateMany({
        where: { id: jobId, businessId, status: job.status, updatedAt: job.updatedAt },
        data: {
          status: dto.status,
          completionNotes: dto.completionNotes?.trim() ?? job.completionNotes,
        },
      });
      if (!claimed.count) {
        if (dto.status === 'COMPLETED') {
          const existing = await tx.serviceJob.findFirst({
            where: {
              id: jobId,
              businessId,
              status: 'COMPLETED',
              ...(actingRole === 'TECHNICIAN'
                ? { assignedTechnician: { userId: actingUserId } }
                : {}),
            },
          });
          if (existing) return existing;
        }
        throw new BadRequestException('Job changed. Refresh and try again.');
      }
      if (
        dto.status === 'COMPLETED' &&
        (job.kind === 'INSTALLATION' || dto.components?.length || dto.activityIds?.length)
      ) {
        const productId = job.roUnitId;
        if (!productId) throw new BadRequestException('Choose a product');
        await tx.$queryRaw`SELECT id FROM ro_units WHERE business_id=${businessId} AND id=${productId} FOR UPDATE`;
        const product = await tx.rOUnit.findFirst({
          where: {
            businessId,
            id: productId,
            customerId: job.customerId,
            status: 'ACTIVE',
            isArchived: false,
          },
        });
        if (!product) throw new BadRequestException('Active product required');
        if (job.kind === 'INSTALLATION') {
          if (
            !product.addressId ||
            (job.installationAddressId && job.installationAddressId !== product.addressId) ||
            !product.installationDate ||
            (product.category === 'RO' && (!product.model || !product.color)) ||
            (product.category === 'SOLAR' &&
              ![150, 200, 250, 300, 500].includes(product.capacityLitres ?? 0)) ||
            (product.category === 'GEYSER' && !product.geyserType)
          )
            throw new BadRequestException('Missing installation details');
          if (
            !(await tx.productPhoto.findFirst({
              where: { productId, businessId, status: 'READY' },
            }))
          )
            throw new BadRequestException('Installation photo required');
        }
        const seen = new Set<string>();
        const now = new Date();
        for (const item of dto.components ?? []) {
          const type = item.type,
            identifier = item.identifier.trim();
          const flag = ['COVER', 'OPENER'].includes(type);
          if (
            !identifier ||
            product.category !== 'RO' ||
            seen.has(type) ||
            (flag && !['true', 'false'].includes(identifier)) ||
            (type === 'TDS' && !/^\d{1,5}$/.test(identifier))
          )
            throw new BadRequestException('Invalid component');
          seen.add(type);
          await tx.productComponent.updateMany({
            where: { businessId, productId, type, replacedAt: null },
            data: { replacedAt: now },
          });
          await tx.productComponent.create({
            data: {
              businessId,
              productId,
              type,
              identifier: flag ? null : identifier,
              value: flag ? identifier === 'true' : null,
              installedAt: now,
              visitId: jobId,
              actedBy: actingUserId,
            },
          });
        }
        if (dto.activityIds?.length) {
          const activities = await tx.serviceActivity.findMany({
            where: {
              businessId,
              category: product.category,
              active: true,
              id: { in: dto.activityIds },
            },
          });
          if (activities.length !== dto.activityIds.length)
            throw new BadRequestException('Invalid activities');
          await tx.jobActivity.createMany({
            data: activities.map((a) => ({
              businessId,
              jobId,
              activityId: a.id,
              nameSnapshot: a.name,
              nameGuSnapshot: a.nameGu,
            })),
          });
        }
      }
      const updated = await tx.serviceJob.findUniqueOrThrow({ where: { id: jobId } });
      if (job.amcCovered && dto.status === JobStatus.COMPLETED) {
        if (!job.amcContractId) throw new BadRequestException('Missing contract');
        const contract = await tx.aMCContract.findFirst({
          where: {
            id: job.amcContractId,
            businessId,
            customerId: job.customerId,
            status: 'ACTIVE',
          },
        });
        if (
          !contract ||
          !covers(contract, job.roUnitId, new Date()) ||
          !covers(contract, job.roUnitId, job.scheduledAt ?? new Date())
        )
          throw new BadRequestException('Visit outside coverage');
        const result = await tx.aMCContract.updateMany({
          where: {
            id: contract.id,
            businessId,
            status: 'ACTIVE',
            totalVisitsAllowed: contract.totalVisitsAllowed,
            visitsUsed: { lt: contract.totalVisitsAllowed },
          },
          data: { visitsUsed: { increment: 1 } },
        });
        if (!result.count)
          throw new BadRequestException(
            'No visits available or contract changed. Refresh and check coverage.',
          );
      }
      // Record immutable status audit history (D-015)
      await tx.jobStatusHistory.create({
        data: {
          serviceJobId: jobId,
          previousStatus: job.status,
          newStatus: dto.status,
          reason: dto.reason?.trim() ?? null,
          changedByUserId: actingUserId,
        },
      });

      return updated;
    });
  }

  async reschedule(
    businessId: string,
    jobId: string,
    actingUserId: string,
    actingRole: Role,
    dto: RescheduleJobDto,
  ) {
    // Only owners can finalize rescheduled appointments (D-016)
    if (!allowed(actingRole, 'jobs.reschedule')) {
      throw new ForbiddenException(
        'Only business owners have the authority to set new schedule dates (D-016).',
      );
    }

    const job = await this.findOne(businessId, jobId);

    if (job.status === JobStatus.COMPLETED || job.status === JobStatus.CANCELLED) {
      throw new BadRequestException(`Cannot reschedule a ${job.status} job.`);
    }

    if (!dto.reason.trim()) throw new BadRequestException('Reason required');
    const newDate = new Date(dto.newScheduledAt);
    if (
      job.amcCovered &&
      (!job.amcContract ||
        job.amcContract.status !== 'ACTIVE' ||
        job.amcContract.visitsUsed >= job.amcContract.totalVisitsAllowed ||
        !covers(job.amcContract, job.roUnitId, newDate))
    )
      throw new BadRequestException('Visit outside coverage');

    return this.prisma.$transaction(async (tx) => {
      // Move from RESCHEDULE_REQUIRED back to SCHEDULED (D-015, D-016)
      const targetStatus = JobStatus.SCHEDULED;

      const updated = await tx.serviceJob.update({
        where: { id: jobId, businessId, status: job.status, updatedAt: job.updatedAt },
        data: {
          scheduledAt: newDate,
          assignedTechnicianId: null,
          status: targetStatus,
        },
      });

      // Record schedule history (D-016)
      await tx.jobScheduleHistory.create({
        data: {
          serviceJobId: jobId,
          previousScheduledAt: job.scheduledAt,
          newScheduledAt: newDate,
          reason: dto.reason.trim(),
          changedByUserId: actingUserId,
        },
      });

      // If status changed to SCHEDULED, record status history as well
      if (job.status !== targetStatus) {
        await tx.jobStatusHistory.create({
          data: {
            serviceJobId: jobId,
            previousStatus: job.status,
            newStatus: targetStatus,
            reason: `Rescheduled: ${dto.reason.trim()}`,
            changedByUserId: actingUserId,
          },
        });
      }

      return updated;
    });
  }

  async assignTechnician(
    businessId: string,
    jobId: string,
    actingUserId: string,
    actingRole: Role,
    dto: AssignTechnicianDto,
  ) {
    if (!allowed(actingRole, 'jobs.assign')) {
      throw new ForbiddenException('Only business owners can assign technicians to jobs.');
    }

    const job = await this.findOne(businessId, jobId);

    if (job.status === JobStatus.COMPLETED || job.status === JobStatus.CANCELLED) {
      throw new BadRequestException(`Cannot assign technician to a ${job.status} job.`);
    }

    // Verify technician membership belongs to same business
    const techMembership = await this.prisma.businessMembership.findFirst({
      where: {
        id: dto.technicianMembershipId,
        businessId,
        role: Role.TECHNICIAN,
        status: 'ACTIVE',
      },
    });

    if (!techMembership) {
      throw new NotFoundException('Technician not found in this business');
    }

    return this.prisma.$transaction(async (tx) => {
      const nextStatus = job.status === JobStatus.SCHEDULED ? JobStatus.ASSIGNED : job.status;

      const updated = await tx.serviceJob.update({
        where: { id: jobId, businessId, status: job.status, updatedAt: job.updatedAt },
        data: {
          assignedTechnicianId: dto.technicianMembershipId,
          status: nextStatus,
        },
      });

      if (nextStatus !== job.status) {
        await tx.jobStatusHistory.create({
          data: {
            serviceJobId: jobId,
            previousStatus: job.status,
            newStatus: nextStatus,
            reason: 'Technician assigned',
            changedByUserId: actingUserId,
          },
        });
      }

      return updated;
    });
  }

  private assertValidTransition(current: JobStatus, target: JobStatus) {
    const validMap: Record<JobStatus, JobStatus[]> = {
      [JobStatus.SCHEDULED]: [
        JobStatus.IN_PROGRESS,
        JobStatus.ASSIGNED,
        JobStatus.CANCELLED,
        JobStatus.RESCHEDULE_REQUIRED,
      ],
      [JobStatus.ASSIGNED]: [
        JobStatus.IN_PROGRESS,
        JobStatus.CANCELLED,
        JobStatus.RESCHEDULE_REQUIRED,
      ],
      [JobStatus.IN_PROGRESS]: [
        JobStatus.COMPLETED,
        JobStatus.CANCELLED,
        JobStatus.RESCHEDULE_REQUIRED,
      ],
      [JobStatus.RESCHEDULE_REQUIRED]: [JobStatus.SCHEDULED, JobStatus.CANCELLED],
      [JobStatus.COMPLETED]: [],
      [JobStatus.CANCELLED]: [],
    };

    const allowed = validMap[current] ?? [];
    if (!allowed.includes(target)) {
      throw new BadRequestException(
        `Invalid status transition from "${current}" to "${target}". Permitted transitions: ${allowed.join(', ') || 'none'}`,
      );
    }
  }
}
