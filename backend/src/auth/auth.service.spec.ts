import { Test, TestingModule } from '@nestjs/testing';
import { AuthService } from './auth.service';
import { PrismaService } from '../prisma/prisma.service';
import { JwtService } from '@nestjs/jwt';
import { ConflictException, UnauthorizedException } from '@nestjs/common';
import * as bcrypt from 'bcrypt';

describe('AuthService', () => {
  let service: AuthService;
  let prisma: {
    user: { findUnique: jest.Mock; create: jest.Mock; update: jest.Mock };
    business: { create: jest.Mock };
    businessMembership: { create: jest.Mock };
    refreshToken: {
      findUnique: jest.Mock;
      findFirst: jest.Mock;
      update: jest.Mock;
      create: jest.Mock;
      updateMany: jest.Mock;
    };
    $transaction: jest.Mock;
  };
  let jwt: { signAsync: jest.Mock };

  beforeEach(async () => {
    prisma = {
      user: {
        findUnique: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
      },
      business: {
        create: jest.fn(),
      },
      businessMembership: {
        create: jest.fn(),
      },
      refreshToken: {
        findUnique: jest.fn(),
        findFirst: jest.fn(),
        update: jest.fn(),
        create: jest.fn(),
        updateMany: jest.fn(),
      },
      $transaction: jest.fn((callback) => callback(prisma)),
    };

    jwt = {
      signAsync: jest.fn().mockResolvedValue('mock-access-jwt'),
    };

    const module: TestingModule = await Test.createTestingModule({
      providers: [
        AuthService,
        { provide: PrismaService, useValue: prisma },
        { provide: JwtService, useValue: jwt },
      ],
    }).compile();

    service = module.get<AuthService>(AuthService);
  });

  describe('register', () => {
    it('should throw ConflictException if user already exists', async () => {
      prisma.user.findUnique.mockResolvedValue({ id: 'existing-id' });

      await expect(
        service.register({
          name: 'Owner',
          email: 'test@example.com',
          password: 'Password123!',
          businessName: 'My RO Business',
        }),
      ).rejects.toThrow(ConflictException);
    });

    it('should create user, business, membership and return tokens', async () => {
      prisma.user.findUnique.mockResolvedValue(null);
      prisma.user.create.mockResolvedValue({
        id: 'u-1',
        name: 'Owner',
        email: 'test@example.com',
      });
      prisma.business.create.mockResolvedValue({
        id: 'b-1',
        name: 'My RO Business',
      });
      prisma.businessMembership.create.mockResolvedValue({
        id: 'bm-1',
        userId: 'u-1',
        businessId: 'b-1',
        role: 'OWNER',
      });
      prisma.refreshToken.create.mockResolvedValue({ id: 'rt-1' });

      const result = await service.register({
        name: 'Owner',
        email: 'test@example.com',
        password: 'Password123!',
        businessName: 'My RO Business',
      });

      expect(result).toHaveProperty('accessToken', 'mock-access-jwt');
      expect(result).toHaveProperty('refreshToken');
      expect(result.expiresIn).toBe(900);
    });
  });

  describe('login', () => {
    it('should throw UnauthorizedException if user not found', async () => {
      prisma.user.findUnique.mockResolvedValue(null);

      await expect(
        service.login({
          email: 'wrong@example.com',
          password: 'Password123!',
        }),
      ).rejects.toThrow(UnauthorizedException);
    });

    it('should throw UnauthorizedException if password does not match', async () => {
      const hashed = await bcrypt.hash('CorrectPass123!', 10);
      prisma.user.findUnique.mockResolvedValue({
        id: 'u-1',
        passwordHash: hashed,
        memberships: [{ businessId: 'b-1', role: 'OWNER', business: { id: 'b-1', name: 'Biz' } }],
      });

      await expect(
        service.login({
          email: 'test@example.com',
          password: 'WrongPassword!',
        }),
      ).rejects.toThrow(UnauthorizedException);
    });

    it('should authenticate user and return tokens when valid', async () => {
      const hashed = await bcrypt.hash('CorrectPass123!', 10);
      prisma.user.findUnique.mockResolvedValue({
        id: 'u-1',
        email: 'test@example.com',
        name: 'Owner',
        passwordHash: hashed,
        memberships: [{ businessId: 'b-1', role: 'OWNER', business: { id: 'b-1', name: 'Biz' } }],
      });
      prisma.refreshToken.create.mockResolvedValue({ id: 'rt-1' });

      const result = await service.login({
        email: 'test@example.com',
        password: 'CorrectPass123!',
      });

      expect(result.accessToken).toBe('mock-access-jwt');
      expect(result.refreshToken).toBeDefined();
    });
  });

  describe('refreshTokens (rotation & reuse detection)', () => {
    it('should detect reuse and revoke all tokens if token already revoked', async () => {
      prisma.refreshToken.findUnique.mockResolvedValue({
        id: 'rt-old',
        userId: 'u-1',
        revoked: true,
        expiresAt: new Date(Date.now() + 100000),
      });

      await expect(service.refreshTokens('dummy-raw-token')).rejects.toThrow(UnauthorizedException);

      expect(prisma.refreshToken.updateMany).toHaveBeenCalledWith({
        where: { userId: 'u-1' },
        data: { revoked: true },
      });
    });

    it('should rotate valid token and return new tokens', async () => {
      prisma.refreshToken.findUnique.mockResolvedValue({
        id: 'rt-valid',
        userId: 'u-1',
        businessId: 'b-1',
        role: 'OWNER',
        revoked: false,
        expiresAt: new Date(Date.now() + 100000),
        user: {
          id: 'u-1',
          email: 'test@example.com',
          name: 'Owner',
          memberships: [
            {
              businessId: 'b-1',
              role: 'OWNER',
              business: { name: 'My RO Business' },
            },
          ],
        },
      });
      prisma.refreshToken.updateMany.mockResolvedValue({ count: 1 });
      prisma.refreshToken.create.mockResolvedValue({ id: 'rt-new' });

      const result = await service.refreshTokens('dummy-raw-token');

      expect(prisma.refreshToken.updateMany).toHaveBeenCalledWith({
        where: { id: 'rt-valid', revoked: false },
        data: { revoked: true },
      });
      expect(result.accessToken).toBe('mock-access-jwt');
      expect(result.refreshToken).toBeDefined();
    });
  });
});
