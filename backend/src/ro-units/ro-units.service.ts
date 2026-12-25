import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { AuthenticatedUser } from '../common/decorators/current-user.decorator';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { CreateROUnitDto } from './dto/create-ro-unit.dto';
import { UpdateROUnitDto } from './dto/update-ro-unit.dto';

@Injectable()
export class ROUnitsService {
  constructor(private readonly prisma: PrismaService) {}

  async create(
    businessId: string,
    dto: CreateROUnitDto,
    installation?: { jobId: string; user: AuthenticatedUser },
  ) {
    return this.prisma.$transaction(async (tx) => {
      if (installation) {
        const { jobId, user } = installation;
        if (!dto.addressId || dto.replacesId || dto.address)
          throw new BadRequestException(
            'Use the assigned installation address without replacement',
          );
        // Serialize retries and assignment/status changes before checking the current scope.
        await tx.$queryRaw`SELECT id FROM service_jobs WHERE business_id=${businessId} AND id=${jobId} FOR UPDATE`;
        const job = await tx.serviceJob.findFirst({
          where: {
            id: jobId,
            businessId,
            kind: 'INSTALLATION',
            customerId: dto.customerId,
            installationAddressId: dto.addressId,
            status: { in: ['ASSIGNED', 'IN_PROGRESS'] },
            ...(user.role === 'TECHNICIAN'
              ? {
                  assignedTechnician: {
                    businessId,
                    userId: user.userId,
                    role: 'TECHNICIAN',
                    status: 'ACTIVE',
                  },
                }
              : {}),
          },
          select: { roUnitId: true },
        });
        if (!job) throw new NotFoundException('Assigned installation not found');
        if (job.roUnitId) throw new ConflictException('Product already registered');
      }
      const customer = await tx.customer.findFirst({
        where: { id: dto.customerId, businessId },
      });

      if (!customer) {
        throw new NotFoundException('Customer not found in this business');
      }

      // D-022: Optional serial number must be unique within business when provided
      if (dto.serialNumber) {
        const cleanSerial = dto.serialNumber.trim();
        const existing = await tx.rOUnit.findFirst({
          where: { businessId, serialNumber: cleanSerial },
        });

        if (existing) {
          throw new ConflictException(
            `An RO unit with serial number "${cleanSerial}" already exists in this business.`,
          );
        }
      }

      const previous =
        dto.replacesId && !dto.addressId
          ? await tx.rOUnit.findFirst({
              where: { businessId, customerId: customer.id, id: dto.replacesId },
              select: { addressId: true },
            })
          : null;
      const addressId = dto.addressId ?? previous?.addressId ?? dto.customerId;
      if (
        !(await tx.customerAddress.findFirst({
          where: { id: addressId, businessId, customerId: dto.customerId },
        }))
      )
        throw new NotFoundException('Address not found');
      const business = await tx.business.findUniqueOrThrow({ where: { id: businessId } });
      const category = dto.category ?? 'RO';
      if (
        category === 'SOLAR' &&
        dto.capacityLitres != null &&
        ![150, 200, 250, 300, 500].includes(dto.capacityLitres)
      )
        throw new BadRequestException('Unsupported solar capacity');
      if (
        (category !== 'RO' && (dto.roModelId || dto.model || dto.color)) ||
        (category !== 'SOLAR' && dto.capacityLitres != null) ||
        (category !== 'GEYSER' && dto.geyserType)
      )
        throw new BadRequestException('Incompatible product fields');
      const model = dto.roModelId
        ? await tx.roModel.findFirst({
            select: { id: true, name: true },
            where: { id: dto.roModelId, businessId, active: true },
          })
        : null;
      if (dto.roModelId && !model) throw new NotFoundException('Active model not found');
      if (
        installation &&
        (!dto.installationDate ||
          (category === 'RO' && (!(model || dto.model?.trim()) || !dto.color?.trim())) ||
          (category === 'SOLAR' && !dto.capacityLitres) ||
          (category === 'GEYSER' && !dto.geyserType))
      )
        throw new BadRequestException('Complete the product details before registration');
      const product = await tx.rOUnit.create({
        data: {
          businessId,
          customerId: dto.customerId,
          brand: dto.brand?.trim() || business.defaultBrand,
          addressId,
          category: dto.category ?? 'RO',
          color: dto.color?.trim() || null,
          capacityLitres: dto.capacityLitres,
          geyserType: dto.geyserType,
          roModelId: model?.id,
          model: model?.name ?? (dto.model?.trim() || null),
          serialNumber: dto.serialNumber?.trim() ?? null,
          installationDate: dto.installationDate ? new Date(dto.installationDate) : null,
          address: dto.address?.trim() || null,
          notes: dto.notes?.trim() ?? null,
        },
      });
      if (dto.replacesId) {
        const updated = await tx.rOUnit.updateMany({
          where: {
            businessId,
            customerId: customer.id,
            id: dto.replacesId,
            status: 'ACTIVE',
            isArchived: false,
          },
          data: { replacedByProductId: product.id, replacedAt: new Date(), status: 'REPLACED' },
        });
        if (updated.count !== 1) throw new NotFoundException('Active product not found');
      }
      if (installation) {
        await tx.serviceJob.update({
          where: { id: installation.jobId, businessId, roUnitId: null },
          data: { roUnitId: product.id },
        });
      }
      return product;
    });
  }

  async findAll(
    businessId: string,
    customerId?: string,
    isArchived: boolean = false,
    technicianUserId?: string,
  ) {
    const where: Prisma.ROUnitWhereInput = {
      businessId,
      isArchived: technicianUserId ? false : isArchived,
      ...(technicianUserId
        ? {
            serviceJobs: {
              some: { businessId, assignedTechnician: { userId: technicianUserId } },
            },
          }
        : {}),
    };

    if (customerId) {
      where.customerId = customerId;
    }

    return this.prisma.rOUnit.findMany({
      where,
      orderBy: { createdAt: 'desc' },
      include: {
        customer: {
          select: { id: true, name: true, phone: true },
        },
        site: {
          select: {
            id: true,
            label: true,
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
          select: { id: true, isPrimary: true },
        },
        components: {
          where: { businessId, replacedAt: null },
          select: { id: true, type: true, identifier: true, value: true, installedAt: true },
        },
        _count: {
          select: {
            serviceJobs: true,
            ...(technicianUserId ? {} : { amcContracts: true }),
          },
        },
      },
    });
  }

  async findOne(businessId: string, unitId: string, technicianUserId?: string) {
    const unit = await this.prisma.rOUnit.findFirst({
      where: {
        id: unitId,
        businessId,
        ...(technicianUserId
          ? {
              serviceJobs: {
                some: { businessId, assignedTechnician: { userId: technicianUserId } },
              },
            }
          : {}),
      },
      include: {
        customer: technicianUserId
          ? {
              select: {
                id: true,
                name: true,
                phone: true,
                address: true,
                city: true,
                pincode: true,
              },
            }
          : true,
        site: {
          select: {
            id: true,
            label: true,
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
          select: { id: true, isPrimary: true },
        },
        components: {
          where: { businessId, replacedAt: null },
          select: { id: true, type: true, identifier: true, value: true, installedAt: true },
        },
        serviceJobs: technicianUserId
          ? {
              where: {
                businessId,
                OR: [{ assignedTechnician: { userId: technicianUserId } }, { status: 'COMPLETED' }],
              },
              orderBy: { createdAt: 'desc' },
              take: 10,
              select: {
                id: true,
                customerId: true,
                roUnitId: true,
                kind: true,
                serviceType: true,
                issueDescription: true,
                completionNotes: true,
                status: true,
                scheduledAt: true,
                updatedAt: true,
                createdAt: true,
              },
            }
          : {
              orderBy: { createdAt: 'desc' },
              take: 10,
            },
        ...(technicianUserId
          ? {}
          : {
              amcContracts: {
                orderBy: { createdAt: 'desc' },
              },
            }),
      },
    });

    if (!unit) {
      throw new NotFoundException('RO unit not found');
    }

    return unit;
  }

  async update(businessId: string, unitId: string, dto: UpdateROUnitDto) {
    const existing = await this.findOne(businessId, unitId);

    if (dto.serialNumber && dto.serialNumber.trim() !== existing.serialNumber) {
      const cleanSerial = dto.serialNumber.trim();
      const duplicate = await this.prisma.rOUnit.findFirst({
        where: {
          businessId,
          serialNumber: cleanSerial,
          NOT: { id: unitId },
        },
      });

      if (duplicate) {
        throw new ConflictException(
          `An RO unit with serial number "${cleanSerial}" already exists in this business.`,
        );
      }
    }

    if (
      (existing.category !== 'RO' && (dto.roModelId || dto.model || dto.color)) ||
      (existing.category !== 'SOLAR' && dto.capacityLitres != null) ||
      (existing.category !== 'GEYSER' && dto.geyserType)
    ) {
      throw new BadRequestException('Incompatible product fields');
    }
    if (
      existing.category === 'SOLAR' &&
      dto.capacityLitres != null &&
      ![150, 200, 250, 300, 500].includes(dto.capacityLitres)
    ) {
      throw new BadRequestException('Unsupported solar capacity');
    }

    const data: Prisma.ROUnitUpdateInput = {};
    if (dto.addressId !== undefined) {
      const site = await this.prisma.customerAddress.findFirst({
        where: { id: dto.addressId, businessId, customerId: existing.customerId },
      });
      if (!site) throw new NotFoundException('Address not found');
      data.site = { connect: { id: site.id } };
    }
    if (dto.roModelId !== undefined) {
      const model = await this.prisma.roModel.findFirst({
        select: { id: true, name: true },
        where: { id: dto.roModelId, businessId, active: true },
      });
      if (!model) throw new NotFoundException('Active model not found');
      data.roModelId = model.id;
      data.model = model.name;
    }
    if (dto.brand !== undefined) data.brand = dto.brand?.trim() ?? null;
    if (dto.model !== undefined && !existing.roModelId && dto.roModelId === undefined) {
      data.model = dto.model?.trim() ?? null;
    }
    if (dto.color !== undefined) data.color = dto.color?.trim() || null;
    if (dto.capacityLitres !== undefined) data.capacityLitres = dto.capacityLitres;
    if (dto.geyserType !== undefined) data.geyserType = dto.geyserType;
    if (dto.status !== undefined && existing.status !== 'REPLACED') {
      data.status = dto.status;
    }
    if (dto.serialNumber !== undefined) data.serialNumber = dto.serialNumber?.trim() ?? null;
    if (dto.installationDate !== undefined) {
      data.installationDate = dto.installationDate ? new Date(dto.installationDate) : null;
    }
    if (dto.address !== undefined) data.address = dto.address?.trim() || null;
    if (dto.notes !== undefined) data.notes = dto.notes?.trim() ?? null;
    if (dto.isArchived !== undefined) data.isArchived = dto.isArchived;

    return this.prisma.rOUnit.update({
      where: { id: unitId, businessId },
      data,
    });
  }

  async archive(businessId: string, unitId: string) {
    await this.findOne(businessId, unitId);

    return this.prisma.rOUnit.update({
      where: { id: unitId, businessId },
      data: { isArchived: true },
    });
  }
}
