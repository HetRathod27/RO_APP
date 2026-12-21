import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { CreateReminderDto } from './dto/create-reminder.dto';
import { UpdateReminderDto } from './dto/update-reminder.dto';
import { Prisma, ReminderStatus } from '@prisma/client';

@Injectable()
export class RemindersService {
  constructor(private readonly prisma: PrismaService) {}

  async create(businessId: string, dto: CreateReminderDto) {
    const job = dto.serviceJobId
      ? await this.prisma.serviceJob.findFirst({
          where: { id: dto.serviceJobId, businessId },
          select: { customerId: true, roUnitId: true },
        })
      : null;
    if (dto.serviceJobId && !job) throw new NotFoundException('Visit not found');
    const productId = dto.productId ?? job?.roUnitId ?? null;
    if (job?.roUnitId && job.roUnitId !== productId)
      throw new BadRequestException('Visit product mismatch');
    const product = productId
      ? await this.prisma.rOUnit.findFirst({
          where: { id: productId, businessId },
          select: { customerId: true, addressId: true },
        })
      : null;
    if (productId && !product) throw new NotFoundException('Product not found');
    const addressId = dto.addressId ?? product?.addressId ?? null;
    if (product?.addressId && product.addressId !== addressId)
      throw new BadRequestException('Product address mismatch');
    const site = addressId
      ? await this.prisma.customerAddress.findFirst({
          where: { id: addressId, businessId },
          select: { customerId: true },
        })
      : null;
    if (addressId && !site) throw new NotFoundException('Address not found');
    const customerId =
      dto.customerId ?? job?.customerId ?? product?.customerId ?? site?.customerId ?? null;
    if ([job, product, site].some((row) => row && row.customerId !== customerId))
      throw new BadRequestException('Customer mismatch');
    if (
      customerId &&
      !(await this.prisma.customer.findFirst({
        where: { id: customerId, businessId },
        select: { id: true },
      }))
    )
      throw new NotFoundException('Customer not found');
    const links = { customerId, productId, addressId, category: dto.category ?? 'GENERAL' };

    return this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM businesses WHERE id=${businessId} FOR UPDATE`;
      const existing = await tx.reminder.findFirst({
        where: {
          businessId,
          ...links,
          serviceJobId: dto.serviceJobId ?? null,
          title: dto.title.trim(),
          description: dto.description?.trim() ?? null,
          dueDate: new Date(dto.dueDate),
          status: 'PENDING',
        },
      });
      if (existing) return existing;
      return tx.reminder.create({
        data: {
          businessId,
          ...links,
          serviceJobId: dto.serviceJobId ?? null,
          title: dto.title.trim(),
          description: dto.description?.trim() ?? null,
          dueDate: new Date(dto.dueDate),
          status: ReminderStatus.PENDING,
        },
      });
    });
  }

  async findAll(businessId: string, status?: ReminderStatus) {
    const where: Prisma.ReminderWhereInput = { businessId };
    if (status) {
      where.status = status;
    }

    return this.prisma.reminder.findMany({
      where,
      orderBy: { dueDate: 'asc' },
    });
  }

  async findOne(businessId: string, reminderId: string) {
    const reminder = await this.prisma.reminder.findFirst({
      where: { id: reminderId, businessId },
    });

    if (!reminder) {
      throw new NotFoundException('Reminder not found');
    }

    return reminder;
  }

  async update(businessId: string, reminderId: string, dto: UpdateReminderDto) {
    const current = await this.findOne(businessId, reminderId);
    if (current.status !== 'PENDING') {
      if (current.status === dto.status && Object.keys(dto).length === 1) return current;
      throw new BadRequestException('Reminder already closed');
    }

    const data: Prisma.ReminderUpdateInput = {};
    if (dto.dueDate) data.dueDate = new Date(dto.dueDate);
    if (dto.category) data.category = dto.category;
    if (dto.title) data.title = dto.title.trim();
    if (dto.status !== undefined) data.status = dto.status;
    if (dto.description !== undefined) data.description = dto.description?.trim() ?? null;

    return this.prisma.reminder.update({
      where: { id: reminderId, businessId, status: ReminderStatus.PENDING },
      data,
    });
  }
}
