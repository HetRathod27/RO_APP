import { Injectable, NotFoundException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { CreateCustomerDto } from './dto/create-customer.dto';
import { UpdateCustomerDto } from './dto/update-customer.dto';
import { CustomerQueryDto } from './dto/customer-query.dto';

@Injectable()
export class CustomersService {
  constructor(private readonly prisma: PrismaService) {}

  async create(businessId: string, dto: CreateCustomerDto) {
    const cleanPhone = dto.phone.trim();

    // D-022: Phone is not unique, but return warning if duplicate exists in this business
    const existingSamePhone = await this.prisma.customer.findFirst({
      where: {
        businessId,
        phone: cleanPhone,
        isArchived: false,
      },
      select: { id: true, name: true },
    });

    const customer = await this.prisma.customer.create({
      data: {
        businessId,
        name: dto.name.trim(),
        phone: cleanPhone,
        address: dto.address?.trim() ?? null,
        city: dto.city?.trim() || null,
        email: dto.email?.trim() || null,
        pincode: dto.pincode?.trim() || null,
        notes: dto.notes?.trim() ?? null,
      },
    });

    return {
      ...customer,
      duplicateWarning: existingSamePhone
        ? `Another active customer (${existingSamePhone.name}) shares this phone number.`
        : null,
    };
  }

  async findAll(businessId: string, query: CustomerQueryDto) {
    const where: Prisma.CustomerWhereInput = {
      businessId,
      isArchived: query.isArchived ?? false,
    };

    if (query.search) {
      const term = query.search.trim();
      where.OR = [{ name: { contains: term, mode: 'insensitive' } }, { phone: { contains: term } }];
    }

    const [total, items] = await Promise.all([
      this.prisma.customer.count({ where }),
      this.prisma.customer.findMany({
        where,
        skip: query.skip,
        take: query.limit ?? 20,
        orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
        include: {
          _count: {
            select: {
              roUnits: true,
              serviceJobs: true,
              amcContracts: true,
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

  async findOne(businessId: string, customerId: string) {
    const customer = await this.prisma.customer.findFirst({
      where: { id: customerId, businessId },
      include: {
        roUnits: {
          where: { isArchived: false },
          orderBy: { createdAt: 'desc' },
        },
        serviceJobs: {
          orderBy: { createdAt: 'desc' },
          take: 5,
        },
        amcContracts: {
          orderBy: { createdAt: 'desc' },
          take: 5,
        },
      },
    });

    if (!customer) {
      throw new NotFoundException('Customer not found');
    }

    return customer;
  }

  async update(businessId: string, customerId: string, dto: UpdateCustomerDto) {
    await this.findOne(businessId, customerId);

    const data: Prisma.CustomerUpdateInput = {};
    if (dto.name !== undefined) data.name = dto.name.trim();
    if (dto.phone !== undefined) data.phone = dto.phone.trim();
    if (dto.address !== undefined) data.address = dto.address?.trim() ?? null;
    if (dto.city !== undefined) data.city = dto.city?.trim() || null;
    if (dto.email !== undefined) data.email = dto.email?.trim() || null;
    if (dto.pincode !== undefined) data.pincode = dto.pincode?.trim() || null;
    if (dto.notes !== undefined) data.notes = dto.notes?.trim() ?? null;
    if (dto.isArchived !== undefined) data.isArchived = dto.isArchived;

    return this.prisma.customer.update({
      where: { id: customerId },
      data,
    });
  }

  async archive(businessId: string, customerId: string) {
    await this.findOne(businessId, customerId);

    return this.prisma.customer.update({
      where: { id: customerId },
      data: { isArchived: true },
    });
  }
}
