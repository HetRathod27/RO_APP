import { AuthenticatedUser } from '../common/decorators/current-user.decorator';
import { SiteDto, CoordinatesDto } from './dto/site.dto';
import { claim } from '../common/mutation';
import { Injectable, NotFoundException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { CreateCustomerDto } from './dto/create-customer.dto';
import { UpdateCustomerDto } from './dto/update-customer.dto';
import { CustomerQueryDto } from './dto/customer-query.dto';

@Injectable()
export class CustomersService {
  constructor(private readonly prisma: PrismaService) {}

  async addSite(businessId: string, customerId: string, dto: SiteDto) {
    if (
      !(await this.prisma.customer.findFirst({
        where: { id: customerId, businessId, isArchived: false },
      }))
    )
      throw new NotFoundException();
    const { requestId, ...fields } = dto;
    return this.prisma.$transaction(async (tx) => {
      await claim(tx, businessId, 'customer-address:' + customerId, requestId);
      return tx.customerAddress.create({ data: { ...fields, customerId, businessId } });
    });
  }
  async capture(user: AuthenticatedUser, customerId: string, id: string, dto: CoordinatesDto) {
    const businessId = user.businessId;
    const result = await this.prisma.customerAddress.updateMany({
      where: {
        id,
        customerId,
        businessId,
        ...(user.role === 'TECHNICIAN'
          ? {
              products: {
                some: {
                  businessId,
                  serviceJobs: {
                    some: { businessId, assignedTechnician: { userId: user.userId } },
                  },
                },
              },
            }
          : {}),
      },
      data: {
        ...dto,
        accuracyMeters: dto.accuracyMeters ?? null,
        locationCapturedBy: user.userId,
        locationCapturedAt: new Date(),
      },
    });
    if (!result.count) throw new NotFoundException();
    return result;
  }
  async create(businessId: string, dto: CreateCustomerDto) {
    const cleanPhone = dto.phone.trim();

    // D-022: Phone is not unique, but return warning if duplicate exists in this business
    const existingSamePhone = await this.prisma.customer.findFirst({
      where: {
        businessId,
        phoneNormalized: cleanPhone,
        isArchived: false,
      },
      select: { id: true, name: true },
    });

    const customer = await this.prisma.$transaction(async (tx) => {
      await claim(tx, businessId, 'create-customer', dto.requestId);
      const record = await tx.customer.create({
        data: {
          businessId,
          name: dto.name.trim(),
          phoneNormalized: cleanPhone,
          referenceSource: dto.referenceSource,
          referrerName: dto.referrerName,
          referenceNotes: dto.referenceNotes,
          phone: cleanPhone,
          address: dto.address?.trim() ?? null,
          city: dto.city?.trim() || null,
          email: dto.email?.trim() || null,
          pincode: dto.pincode?.trim() || null,
          notes: dto.notes?.trim() ?? null,
        },
      });

      await tx.customerAddress.create({
        data: {
          id: record.id,
          businessId,
          customerId: record.id,
          lines: record.address,
          city: record.city,
          pincode: record.pincode,
        },
      });
      return record;
    });
    return {
      ...customer,
      duplicateWarning: existingSamePhone
        ? `Another active customer (${existingSamePhone.name}) shares this phone number.`
        : null,
    };
  }

  async findAll(businessId: string, query: CustomerQueryDto, technicianUserId?: string) {
    const where: Prisma.CustomerWhereInput = {
      businessId,
      isArchived: technicianUserId ? false : (query.isArchived ?? false),
      ...(technicianUserId
        ? {
            serviceJobs: {
              some: { businessId, assignedTechnician: { userId: technicianUserId } },
            },
          }
        : {}),
    };

    if (query.search) {
      const term = query.search.trim();
      const contains = { contains: term, mode: Prisma.QueryMode.insensitive };
      const digits = term.replace(/[\s-]/g, '').replace(/^(\+91|0)/, '');
      where.OR = /^\d{10}$/.test(digits)
        ? [{ phoneNormalized: digits }, { phone: digits }]
        : /^\d+$/.test(digits)
          ? [{ phoneNormalized: { contains: digits } }, { phone: { contains: digits } }]
          : [
              { name: contains },
              { address: contains },
              { city: contains },
              {
                addresses: {
                  some: {
                    businessId,
                    OR: [{ area: contains }, { lines: contains }, { city: contains }],
                  },
                },
              },
            ];
    }

    const limit = query.limit ?? 20;
    const page = query.page ?? 1;
    const items = await (technicianUserId
      ? this.prisma.customer.findMany({
          where,
          skip: query.skip,
          take: limit,
          orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
          select: {
            id: true,
            name: true,
            phone: true,
            phoneNormalized: true,
            address: true,
            city: true,
            pincode: true,
            notes: true,
            isArchived: true,
            createdAt: true,
            _count: {
              select: {
                roUnits: { where: { isArchived: false } },
                serviceJobs: { where: { assignedTechnician: { userId: technicianUserId } } },
              },
            },
          },
        })
      : this.prisma.customer.findMany({
          where,
          skip: query.skip,
          take: limit,
          orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
          select: {
            id: true,
            businessId: true,
            name: true,
            phone: true,
            phoneNormalized: true,
            address: true,
            city: true,
            pincode: true,
            referenceSource: true,
            referrerName: true,
            isArchived: true,
            createdAt: true,
            _count: {
              select: {
                roUnits: true,
                serviceJobs: true,
                amcContracts: true,
              },
            },
          },
        }));

    const total =
      query.skip === 0 && items.length < limit
        ? items.length
        : await this.prisma.customer.count({ where });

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

  async findOne(businessId: string, customerId: string, technicianUserId?: string) {
    const customer = technicianUserId
      ? await this.prisma.customer.findFirst({
          where: {
            id: customerId,
            businessId,
            isArchived: false,
            serviceJobs: {
              some: { businessId, assignedTechnician: { userId: technicianUserId } },
            },
          },
          select: {
            id: true,
            businessId: true,
            name: true,
            phone: true,
            phoneNormalized: true,
            address: true,
            city: true,
            pincode: true,
            notes: true,
            isArchived: true,
            createdAt: true,
            updatedAt: true,
            addresses: {
              where: { businessId },
              orderBy: { createdAt: 'asc' },
              select: {
                id: true,
                label: true,
                lines: true,
                area: true,
                city: true,
                pincode: true,
                latitude: true,
                longitude: true,
                accuracyMeters: true,
              },
            },
            roUnits: {
              where: { businessId, isArchived: false },
              select: {
                id: true,
                customerId: true,
                addressId: true,
                category: true,
                brand: true,
                model: true,
                color: true,
                capacityLitres: true,
                geyserType: true,
                status: true,
                serialNumber: true,
                installationDate: true,
                address: true,
                notes: true,
                isArchived: true,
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
                  select: { id: true, isPrimary: true },
                  orderBy: { isPrimary: 'desc' },
                  take: 1,
                },
                components: {
                  where: { businessId, replacedAt: null },
                  select: {
                    id: true,
                    type: true,
                    identifier: true,
                    value: true,
                    installedAt: true,
                  },
                },
              },
              orderBy: { createdAt: 'desc' },
            },
            serviceJobs: {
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
                roUnit: {
                  select: {
                    id: true,
                    brand: true,
                    model: true,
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
                  },
                },
              },
            },
          },
        })
      : await this.prisma.customer.findFirst({
          where: { id: customerId, businessId },
          include: {
            addresses: { where: { businessId }, orderBy: { createdAt: 'asc' } },
            invoices: { where: { businessId }, take: 10, orderBy: { createdAt: 'desc' } },
            roUnits: {
              where: { businessId, isArchived: false },
              include: {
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
                  select: { id: true, isPrimary: true },
                  orderBy: { isPrimary: 'desc' },
                  take: 1,
                },
                components: { where: { businessId, replacedAt: null } },
              },
              orderBy: { createdAt: 'desc' },
            },
            serviceJobs: {
              orderBy: { createdAt: 'desc' },
              take: 10,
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

    const data: Prisma.CustomerUpdateInput = {
      referenceSource: dto.referenceSource,
      referrerName: dto.referrerName,
      referenceNotes: dto.referenceNotes,
      phoneNormalized: dto.phone?.trim(),
    };
    if (dto.name !== undefined) data.name = dto.name.trim();
    if (dto.phone !== undefined) data.phone = dto.phone.trim();
    if (dto.address !== undefined) data.address = dto.address?.trim() ?? null;
    if (dto.city !== undefined) data.city = dto.city?.trim() || null;
    if (dto.email !== undefined) data.email = dto.email?.trim() || null;
    if (dto.pincode !== undefined) data.pincode = dto.pincode?.trim() || null;
    if (dto.notes !== undefined) data.notes = dto.notes?.trim() ?? null;
    if (dto.isArchived !== undefined) {
      data.isArchived = dto.isArchived;
      data.archivedAt = dto.isArchived ? new Date() : null;
    }

    return this.prisma.$transaction(async (tx) => {
      const customer = await tx.customer.update({ where: { id: customerId, businessId }, data });
      await tx.customerAddress.updateMany({
        where: { id: customerId, businessId, customerId },
        data: { lines: customer.address, city: customer.city, pincode: customer.pincode },
      });
      return customer;
    });
  }

  async archive(businessId: string, customerId: string) {
    await this.findOne(businessId, customerId);

    return this.prisma.customer.update({
      where: { id: customerId, businessId },
      data: { isArchived: true, archivedAt: new Date() },
    });
  }
}
