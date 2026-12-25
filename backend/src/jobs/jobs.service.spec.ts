import { Test, TestingModule } from '@nestjs/testing';
import { StorageService } from '../ro-units/storage.service';
import { JobsService } from './jobs.service';
import { PrismaService } from '../prisma/prisma.service';
import { BadRequestException, ForbiddenException, NotFoundException } from '@nestjs/common';
import { JobStatus, Role } from '@prisma/client';

describe('JobsService', () => {
  let service: JobsService;
  let prisma: {
    serviceJob: {
      create: jest.Mock;
      findFirst: jest.Mock;
      update: jest.Mock;
      updateMany: jest.Mock;
      findUniqueOrThrow: jest.Mock;
    };
    customer: { findFirst: jest.Mock };
    rOUnit: { findFirst: jest.Mock };
    aMCContract: { findFirst: jest.Mock; update: jest.Mock };
    businessMembership: { findFirst: jest.Mock };
    jobStatusHistory: { create: jest.Mock };
    jobScheduleHistory: { create: jest.Mock };
    $transaction: jest.Mock;
  };

  const businessId = 'biz-1';
  const userId = 'u-1';
  const role = Role.OWNER;

  beforeEach(async () => {
    prisma = {
      serviceJob: {
        create: jest.fn(),
        findFirst: jest.fn(),
        update: jest.fn(),
        updateMany: jest.fn().mockResolvedValue({ count: 1 }),
        findUniqueOrThrow: jest.fn(),
      },
      customer: { findFirst: jest.fn() },
      rOUnit: { findFirst: jest.fn() },
      aMCContract: { findFirst: jest.fn(), update: jest.fn() },
      businessMembership: { findFirst: jest.fn() },
      jobStatusHistory: { create: jest.fn() },
      jobScheduleHistory: { create: jest.fn() },
      $transaction: jest.fn((callback) => callback(prisma)),
    };

    const module: TestingModule = await Test.createTestingModule({
      providers: [JobsService, StorageService, { provide: PrismaService, useValue: prisma }],
    }).compile();

    service = module.get<JobsService>(JobsService);
  });

  describe('updateStatus (FSM rules)', () => {
    it('should throw NotFoundException if job does not exist for business', async () => {
      prisma.serviceJob.findFirst.mockResolvedValue(null);

      await expect(
        service.updateStatus(businessId, 'job-not-found', userId, role, {
          status: JobStatus.IN_PROGRESS,
        }),
      ).rejects.toThrow(NotFoundException);
    });

    it('should throw BadRequestException if job is in a terminal state (COMPLETED)', async () => {
      prisma.serviceJob.findFirst.mockResolvedValue({
        id: 'job-1',
        businessId,
        status: JobStatus.COMPLETED,
      });

      await expect(
        service.updateStatus(businessId, 'job-1', userId, role, { status: JobStatus.IN_PROGRESS }),
      ).rejects.toThrow(BadRequestException);
    });

    it('should throw BadRequestException if transition is invalid (SCHEDULED -> COMPLETED)', async () => {
      prisma.serviceJob.findFirst.mockResolvedValue({
        id: 'job-1',
        businessId,
        status: JobStatus.SCHEDULED,
      });

      await expect(
        service.updateStatus(businessId, 'job-1', userId, role, { status: JobStatus.COMPLETED }),
      ).rejects.toThrow(BadRequestException);
    });

    it('should require a cancellation reason when cancelling an IN_PROGRESS job', async () => {
      prisma.serviceJob.findFirst.mockResolvedValue({
        id: 'job-1',
        businessId,
        status: JobStatus.IN_PROGRESS,
      });

      await expect(
        service.updateStatus(businessId, 'job-1', userId, role, { status: JobStatus.CANCELLED }),
      ).rejects.toThrow(BadRequestException);
    });

    it('should forbid TECHNICIAN from cancelling a job', async () => {
      prisma.serviceJob.findFirst.mockResolvedValue({
        id: 'job-1',
        businessId,
        status: JobStatus.IN_PROGRESS,
      });

      await expect(
        service.updateStatus(businessId, 'job-1', 'u-tech', Role.TECHNICIAN, {
          status: JobStatus.CANCELLED,
          reason: 'Tech attempted cancellation',
        }),
      ).rejects.toThrow(ForbiddenException);
    });

    it('should update status and record JobStatusHistory for valid transition', async () => {
      prisma.serviceJob.findFirst.mockResolvedValue({
        id: 'job-1',
        businessId,
        status: JobStatus.ASSIGNED,
      });

      prisma.serviceJob.findUniqueOrThrow.mockResolvedValue({
        id: 'job-1',
        status: JobStatus.IN_PROGRESS,
      });

      const result = await service.updateStatus(businessId, 'job-1', userId, role, {
        status: JobStatus.IN_PROGRESS,
      });

      expect(prisma.jobStatusHistory.create).toHaveBeenCalledWith({
        data: expect.objectContaining({
          serviceJobId: 'job-1',
          previousStatus: JobStatus.ASSIGNED,
          newStatus: JobStatus.IN_PROGRESS,
          changedByUserId: userId,
        }),
      });
      expect(result.status).toBe(JobStatus.IN_PROGRESS);
    });
  });

  describe('reschedule', () => {
    it('should require reschedule reason and record schedule history', async () => {
      const oldDate = new Date('2026-11-01T10:00:00Z');
      const newDateStr = '2026-11-02T14:00:00.000Z';

      prisma.serviceJob.findFirst.mockResolvedValue({
        id: 'job-1',
        businessId,
        status: JobStatus.SCHEDULED,
        scheduledAt: oldDate,
      });

      prisma.serviceJob.update.mockResolvedValue({
        id: 'job-1',
        scheduledAt: new Date(newDateStr),
      });

      await service.reschedule(businessId, 'job-1', userId, role, {
        newScheduledAt: newDateStr,
        reason: 'Customer requested afternoon slot',
      });

      expect(prisma.jobScheduleHistory.create).toHaveBeenCalledWith({
        data: expect.objectContaining({
          serviceJobId: 'job-1',
          previousScheduledAt: oldDate,
          newScheduledAt: new Date(newDateStr),
          reason: 'Customer requested afternoon slot',
          changedByUserId: userId,
        }),
      });
    });
  });
});
