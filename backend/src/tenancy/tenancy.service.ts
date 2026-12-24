import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { UpdateBusinessDto } from './dto/update-business.dto';

@Injectable()
export class TenancyService {
  constructor(private readonly prisma: PrismaService) {}

  async getCurrentBusiness(businessId: string) {
    const business = await this.prisma.business.findUnique({
      where: { id: businessId },
      include: {
        _count: {
          select: {
            memberships: true,
            customers: true,
            serviceJobs: true,
            roUnits: true,
          },
        },
      },
    });

    if (!business) {
      throw new NotFoundException('Active business not found');
    }

    return business;
  }

  async updateCurrentBusiness(businessId: string, dto: UpdateBusinessDto) {
    return this.prisma.$transaction(async (tx) => {
      // Serialize partial JSON updates from multiple owner sessions.
      await tx.$queryRaw`SELECT id FROM businesses WHERE id=${businessId} FOR UPDATE`;
      const business = await tx.business.findUnique({
        where: { id: businessId },
        select: { receiptSettings: true },
      });
      if (!business) throw new NotFoundException('Active business not found');
      const { name, ...fields } = dto;
      const changes = Object.entries(fields).filter(([, value]) => value !== undefined);
      const settings = business.receiptSettings;
      const previous =
        settings && typeof settings === 'object' && !Array.isArray(settings) ? settings : {};
      return tx.business.update({
        where: { id: businessId },
        data: {
          name: name?.trim(),
          receiptSettings: changes.length
            ? {
                ...previous,
                ...Object.fromEntries(changes.map(([key, value]) => [key, value?.trim() ?? ''])),
              }
            : undefined,
        },
      });
    });
  }
}
