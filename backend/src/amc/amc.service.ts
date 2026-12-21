import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { CreateAMCContractDto } from './dto/create-amc.dto';
import { UpdateAMCContractDto } from './dto/update-amc.dto';
import { AMCQueryDto } from './dto/amc-query.dto';
import { AMCContractStatus, Prisma } from '@prisma/client';

@Injectable()
export class AMCService {
  constructor(private readonly prisma: PrismaService) {}

  async create(businessId: string, dto: CreateAMCContractDto) {
    const customer = await this.prisma.customer.findFirst({
      where: { id: dto.customerId, businessId },
    });
    if (!customer) {
      throw new NotFoundException('Customer not found in this business');
    }

    if (dto.roUnitId) {
      const roUnit = await this.prisma.rOUnit.findFirst({
        where: { id: dto.roUnitId, businessId, customerId: dto.customerId },
      });
      if (!roUnit) {
        throw new NotFoundException('RO unit not found for this customer');
      }
    }

    const start = new Date(dto.startDate);
    const end = new Date(dto.endDate);

    if (end <= start) {
      throw new BadRequestException('Contract end date must be after start date');
    }

    return this.prisma.aMCContract.create({
      data: {
        businessId,
        customerId: dto.customerId,
        roUnitId: dto.roUnitId ?? null,
        startDate: start,
        endDate: end,
        totalVisitsAllowed: dto.totalVisitsAllowed,
        amountPaise: dto.amountPaise,
        visitsUsed: 0,
        status: AMCContractStatus.ACTIVE,
        notes: dto.notes?.trim() ?? null,
      },
      include: {
        customer: { select: { id: true, name: true, phone: true } },
        roUnit: { select: { id: true, brand: true, model: true, serialNumber: true } },
      },
    });
  }

  async findAll(businessId: string, query: AMCQueryDto) {
    const where: Prisma.AMCContractWhereInput = { businessId };

    if (query.status) {
      where.status = query.status;
    }
    if (query.customerId) {
      where.customerId = query.customerId;
    }

    const [total, items] = await Promise.all([
      this.prisma.aMCContract.count({ where }),
      this.prisma.aMCContract.findMany({
        where,
        skip: query.skip,
        take: query.limit ?? 20,
        orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
        include: {
          customer: { select: { id: true, name: true, phone: true } },
          roUnit: { select: { id: true, brand: true, model: true } },
          _count: {
            select: { serviceJobs: true },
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

  async findOne(businessId: string, contractId: string) {
    const contract = await this.prisma.aMCContract.findFirst({
      where: { id: contractId, businessId },
      include: {
        customer: true,
        roUnit: true,
        serviceJobs: {
          where: { businessId },
          orderBy: { createdAt: 'desc' },
          select: {
            id: true,
            serviceType: true,
            status: true,
            scheduledAt: true,
            createdAt: true,
          },
        },
      },
    });

    if (!contract) {
      throw new NotFoundException('AMC contract not found');
    }

    return contract;
  }

  async update(businessId: string, contractId: string, dto: UpdateAMCContractDto) {
    const current = await this.findOne(businessId, contractId);
    if (current.status !== 'ACTIVE' && dto.status && dto.status !== current.status)
      throw new BadRequestException('Closed contracts cannot be reopened');

    const data: Prisma.AMCContractUpdateInput = {};
    if (dto.status !== undefined) data.status = dto.status;
    if (dto.notes !== undefined) data.notes = dto.notes?.trim() ?? null;

    return this.prisma.aMCContract.update({
      where: { id: contractId, businessId, status: current.status },
      data,
    });
  }
}
