import { ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { CreateROUnitDto } from './dto/create-ro-unit.dto';
import { UpdateROUnitDto } from './dto/update-ro-unit.dto';

@Injectable()
export class ROUnitsService {
  constructor(private readonly prisma: PrismaService) {}

  async create(businessId: string, dto: CreateROUnitDto) {
    // Cross-tenant verification: Customer must belong to the same business
    const customer = await this.prisma.customer.findFirst({
      where: { id: dto.customerId, businessId },
    });

    if (!customer) {
      throw new NotFoundException('Customer not found in this business');
    }

    // D-022: Optional serial number must be unique within business when provided
    if (dto.serialNumber) {
      const cleanSerial = dto.serialNumber.trim();
      const existing = await this.prisma.rOUnit.findFirst({
        where: { businessId, serialNumber: cleanSerial },
      });

      if (existing) {
        throw new ConflictException(
          `An RO unit with serial number "${cleanSerial}" already exists in this business.`,
        );
      }
    }

    return this.prisma.rOUnit.create({
      data: {
        businessId,
        customerId: dto.customerId,
        brand: dto.brand?.trim() ?? null,
        model: dto.model?.trim() ?? null,
        serialNumber: dto.serialNumber?.trim() ?? null,
        installationDate: dto.installationDate ? new Date(dto.installationDate) : null,
        address: dto.address?.trim() || null,
        notes: dto.notes?.trim() ?? null,
      },
    });
  }

  async findAll(businessId: string, customerId?: string, isArchived: boolean = false) {
    const where: Prisma.ROUnitWhereInput = {
      businessId,
      isArchived,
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
        _count: {
          select: {
            serviceJobs: true,
            amcContracts: true,
          },
        },
      },
    });
  }

  async findOne(businessId: string, unitId: string) {
    const unit = await this.prisma.rOUnit.findFirst({
      where: { id: unitId, businessId },
      include: {
        customer: true,
        serviceJobs: {
          orderBy: { createdAt: 'desc' },
          take: 10,
        },
        amcContracts: {
          orderBy: { createdAt: 'desc' },
        },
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

    const data: Prisma.ROUnitUpdateInput = {};
    if (dto.brand !== undefined) data.brand = dto.brand?.trim() ?? null;
    if (dto.model !== undefined) data.model = dto.model?.trim() ?? null;
    if (dto.serialNumber !== undefined) data.serialNumber = dto.serialNumber?.trim() ?? null;
    if (dto.installationDate !== undefined) {
      data.installationDate = dto.installationDate ? new Date(dto.installationDate) : null;
    }
    if (dto.address !== undefined) data.address = dto.address?.trim() || null;
    if (dto.notes !== undefined) data.notes = dto.notes?.trim() ?? null;
    if (dto.isArchived !== undefined) data.isArchived = dto.isArchived;

    return this.prisma.rOUnit.update({
      where: { id: unitId },
      data,
    });
  }

  async archive(businessId: string, unitId: string) {
    await this.findOne(businessId, unitId);

    return this.prisma.rOUnit.update({
      where: { id: unitId },
      data: { isArchived: true },
    });
  }
}
