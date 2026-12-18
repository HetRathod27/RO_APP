import {
  ConflictException,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import * as bcrypt from 'bcrypt';
import * as crypto from 'crypto';
import { PrismaService } from '../prisma/prisma.service';
import { RegisterDto } from './dto/register.dto';
import { LoginDto } from './dto/login.dto';
import { UpdateProfileDto } from './dto/update-profile.dto';
import { Prisma, Role } from '@prisma/client';

export interface TokenResponse {
  accessToken: string;
  refreshToken: string;
  expiresIn: number; // in seconds (900 for 15m)
  user: {
    id: string;
    email: string;
    name: string;
    businessId: string;
    businessName: string;
    role: Role;
  };
}

@Injectable()
export class AuthService {
  private readonly bcryptRounds = 12; // Approved in D-013
  private readonly accessExpirySeconds = 15 * 60; // 15 minutes (D-013)
  private readonly refreshExpiryDays = 7; // 7 days (D-013)

  constructor(
    private readonly prisma: PrismaService,
    private readonly jwtService: JwtService,
  ) {}

  async register(dto: RegisterDto): Promise<TokenResponse> {
    const normalizedEmail = dto.email.trim().toLowerCase();

    const existingUser = await this.prisma.user.findUnique({
      where: { email: normalizedEmail },
    });

    if (existingUser) {
      throw new ConflictException('A user with this email address already exists');
    }

    const passwordHash = await bcrypt.hash(dto.password, this.bcryptRounds);

    // Atomic onboarding: creates User, Business, and OWNER BusinessMembership in one transaction (D-014)
    const result = await this.prisma.$transaction(async (tx) => {
      const user = await tx.user.create({
        data: {
          email: normalizedEmail,
          passwordHash,
          name: dto.name.trim(),
          phone: dto.phone?.trim() ?? null,
        },
      });

      const business = await tx.business.create({
        data: {
          name: dto.businessName.trim(),
        },
      });

      const membership = await tx.businessMembership.create({
        data: {
          businessId: business.id,
          userId: user.id,
          role: Role.OWNER,
        },
      });

      return { user, business, membership };
    });

    return this.generateAndStoreTokens(
      result.user.id,
      result.user.email,
      result.user.name,
      result.business.id,
      result.business.name,
      result.membership.role,
    );
  }

  async login(dto: LoginDto): Promise<TokenResponse> {
    const normalizedEmail = dto.email.trim().toLowerCase();

    const user = await this.prisma.user.findUnique({
      where: { email: normalizedEmail },
      include: {
        memberships: {
          where: { status: 'ACTIVE' },
          include: { business: true },
        },
      },
    });

    if (!user) {
      // Generic error message to prevent account enumeration
      throw new UnauthorizedException('Invalid email or password');
    }

    const isPasswordValid = await bcrypt.compare(dto.password, user.passwordHash);
    if (!isPasswordValid) {
      throw new UnauthorizedException('Invalid email or password');
    }

    const primaryMembership = user.memberships[0];
    if (!primaryMembership) {
      throw new UnauthorizedException('No active business membership found for this user');
    }

    return this.generateAndStoreTokens(
      user.id,
      user.email,
      user.name,
      primaryMembership.businessId,
      primaryMembership.business.name,
      primaryMembership.role,
    );
  }

  async refreshTokens(rawRefreshToken: string): Promise<TokenResponse> {
    const tokenHash = this.hashToken(rawRefreshToken);

    const tokenRecord = await this.prisma.refreshToken.findUnique({
      where: { tokenHash },
      include: {
        user: {
          include: {
            memberships: {
              where: { status: 'ACTIVE' },
              include: { business: true },
            },
          },
        },
      },
    });

    if (!tokenRecord) {
      throw new UnauthorizedException('Invalid or unrecognized refresh token');
    }

    // Reuse detection (D-013): If a revoked token is presented, revoke all active sessions for this user
    if (tokenRecord.revoked) {
      await this.prisma.refreshToken.updateMany({
        where: { userId: tokenRecord.userId },
        data: { revoked: true },
      });
      throw new UnauthorizedException(
        'Compromised session detected: token has already been rotated. Please log in again.',
      );
    }

    if (tokenRecord.expiresAt < new Date()) {
      throw new UnauthorizedException('Refresh token has expired. Please log in again.');
    }

    // Invalidate old token immediately as part of rotation
    const claimed = await this.prisma.refreshToken.updateMany({
      where: { id: tokenRecord.id, revoked: false },
      data: { revoked: true },
    });
    if (!claimed.count) throw new UnauthorizedException('Session already refreshed');

    const primaryMembership = tokenRecord.user.memberships[0];
    if (!primaryMembership) {
      throw new UnauthorizedException('No active business membership found for this user');
    }

    return this.generateAndStoreTokens(
      tokenRecord.user.id,
      tokenRecord.user.email,
      tokenRecord.user.name,
      primaryMembership.businessId,
      primaryMembership.business.name,
      primaryMembership.role,
    );
  }

  async logout(rawRefreshToken: string): Promise<{ success: boolean; message: string }> {
    const tokenHash = this.hashToken(rawRefreshToken);

    await this.prisma.refreshToken.updateMany({
      where: { tokenHash },
      data: { revoked: true },
    });

    return { success: true, message: 'Logged out successfully' };
  }

  async getProfile(userId: string, businessId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        email: true,
        name: true,
        phone: true,
        createdAt: true,
        memberships: {
          where: { businessId },
          select: {
            role: true,
            status: true,
            business: {
              select: {
                id: true,
                name: true,
                invoiceSequence: true,
              },
            },
          },
        },
      },
    });

    if (!user) {
      throw new NotFoundException('User profile not found');
    }

    const membership = user.memberships[0];
    return {
      id: user.id,
      email: user.email,
      name: user.name,
      phone: user.phone,
      createdAt: user.createdAt,
      business: membership?.business,
      role: membership?.role,
    };
  }

  async updateProfile(userId: string, dto: UpdateProfileDto) {
    const data: Prisma.UserUpdateInput = {};

    if (dto.name !== undefined) {
      data.name = dto.name.trim();
    }
    if (dto.phone !== undefined) {
      data.phone = dto.phone.trim();
    }
    if (dto.password) {
      data.passwordHash = await bcrypt.hash(dto.password, this.bcryptRounds);
    }

    return this.prisma.user.update({
      where: { id: userId },
      data,
      select: {
        id: true,
        email: true,
        name: true,
        phone: true,
        updatedAt: true,
      },
    });
  }

  private async generateAndStoreTokens(
    userId: string,
    email: string,
    name: string,
    businessId: string,
    businessName: string,
    role: Role,
  ): Promise<TokenResponse> {
    const payload = {
      userId,
      email,
      name,
      businessId,
      role,
    };

    const accessToken = await this.jwtService.signAsync(payload, {
      expiresIn: `${this.accessExpirySeconds}s`,
    });

    const rawRefreshToken = crypto.randomBytes(40).toString('hex');
    const tokenHash = this.hashToken(rawRefreshToken);
    const expiresAt = new Date(Date.now() + this.refreshExpiryDays * 24 * 60 * 60 * 1000);

    await this.prisma.refreshToken.create({
      data: {
        userId,
        tokenHash,
        expiresAt,
      },
    });

    return {
      accessToken,
      refreshToken: rawRefreshToken,
      expiresIn: this.accessExpirySeconds,
      user: {
        id: userId,
        email,
        name,
        businessId,
        businessName,
        role,
      },
    };
  }

  private hashToken(rawToken: string): string {
    return crypto.createHash('sha256').update(rawToken).digest('hex');
  }
}
