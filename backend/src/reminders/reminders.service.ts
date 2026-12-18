import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { CreateReminderDto } from './dto/create-reminder.dto';
import { UpdateReminderDto } from './dto/update-reminder.dto';
import { Prisma, ReminderStatus } from '@prisma/client';

@Injectable()
export class RemindersService {
  constructor(private readonly prisma: PrismaService) {}

  async create(businessId: string, dto: CreateReminderDto) {
    if (dto.customerId) {
      const customer = await this.prisma.customer.findFirst({
        where: { id: dto.customerId, businessId },
      });
      if (!customer) {
        throw new NotFoundException('Customer not found in this business');
      }
    }

    if (dto.serviceJobId) {
      const job = await this.prisma.serviceJob.findFirst({
        where: { id: dto.serviceJobId, businessId, customerId: dto.customerId ?? undefined },
      });
      if (!job) {
        throw new NotFoundException('Service job not found in this business');
      }
    }

    return this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM businesses WHERE id=${businessId} FOR UPDATE`;
      const existing = await tx.reminder.findFirst({
        where: {
          businessId,
          customerId: dto.customerId ?? null,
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
          customerId: dto.customerId ?? null,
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
    await this.findOne(businessId, reminderId);

    const data: Prisma.ReminderUpdateInput = {};
    if (dto.dueDate) data.dueDate = new Date(dto.dueDate);
    if (dto.title) data.title = dto.title.trim();
    if (dto.status !== undefined) data.status = dto.status;
    if (dto.description !== undefined) data.description = dto.description?.trim() ?? null;

    return this.prisma.reminder.update({
      where: { id: reminderId },
      data,
    });
  }
}
