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
    const business = await this.prisma.business.findUnique({
      where: { id: businessId },
    });

    if (!business) {
      throw new NotFoundException('Active business not found');
    }

    return this.prisma.business.update({
      where: { id: businessId },
      data: {
        name: dto.name.trim(),
        receiptSettings: Object.keys(dto).some(
          (k) => k !== 'name' && dto[k as keyof UpdateBusinessDto] !== undefined,
        )
          ? {
              upiId: dto.upiId ?? '',
              payee: dto.payee ?? '',
              reviewUrl: dto.reviewUrl ?? '',
              address: dto.address ?? '',
              phones: dto.phones ?? '',
              signature: dto.signature ?? '',
              terms: dto.terms ?? '',
            }
          : undefined,
      },
    });
  }
}
