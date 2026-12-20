import { ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import * as bcrypt from 'bcrypt';
import { PrismaService } from '../prisma/prisma.service';
import { CreateTechnicianDto } from './dto/create-technician.dto';
import { UpdateTechnicianDto } from './dto/update-technician.dto';
import { MembershipStatus, Role } from '@prisma/client';

@Injectable()
export class TechniciansService {
  private readonly bcryptRounds = 12;

  constructor(private readonly prisma: PrismaService) {}

  async create(businessId: string, dto: CreateTechnicianDto) {
    const normalizedEmail = dto.email.trim().toLowerCase();

    // Check if user already exists
    let user = await this.prisma.user.findUnique({
      where: { email: normalizedEmail },
    });

    if (user) {
      throw new ConflictException('Choose a new technician email address.');
    } else {
      const passwordHash = await bcrypt.hash(dto.password, this.bcryptRounds);
      user = await this.prisma.user.create({
        data: {
          email: normalizedEmail,
          passwordHash,
          name: dto.name.trim(),
          phone: dto.phone?.trim() ?? null,
        },
      });
    }

    const membership = await this.prisma.businessMembership.create({
      data: {
        businessId,
        userId: user.id,
        role: Role.TECHNICIAN,
        status: MembershipStatus.ACTIVE,
      },
      include: {
        user: {
          select: { id: true, email: true, name: true, phone: true },
        },
      },
    });

    return membership;
  }

  async findAll(businessId: string) {
    return this.prisma.businessMembership.findMany({
      where: {
        businessId,
        role: Role.TECHNICIAN,
      },
      include: {
        user: {
          select: { id: true, email: true, name: true, phone: true },
        },
        _count: {
          select: {
            assignedJobs: true,
          },
        },
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  async findOne(businessId: string, membershipId: string) {
    const membership = await this.prisma.businessMembership.findFirst({
      where: {
        id: membershipId,
        businessId,
        role: Role.TECHNICIAN,
      },
      include: {
        user: {
          select: { id: true, email: true, name: true, phone: true, createdAt: true },
        },
        assignedJobs: {
          take: 10,
          orderBy: { createdAt: 'desc' },
          include: {
            customer: { select: { id: true, name: true } },
          },
        },
      },
    });

    if (!membership) {
      throw new NotFoundException('Technician not found in this business');
    }

    return membership;
  }

  async update(businessId: string, membershipId: string, dto: UpdateTechnicianDto) {
    const existing = await this.findOne(businessId, membershipId);

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.businessMembership.update({
        where: { id: membershipId },
        data: {
          status: dto.status,
        },
        include: {
          user: {
            select: { id: true, email: true, name: true, phone: true },
          },
        },
      });

      if (dto.status === MembershipStatus.INACTIVE) {
        await tx.refreshToken.updateMany({
          where: { userId: existing.userId, revoked: false },
          data: { revoked: true },
        });
      }

      return updated;
    });
  }
}
