import { DriveController } from './backup/drive.controller';
import { BackupController } from './backup/backup.controller';
import { Module } from '@nestjs/common';
import { HealthModule } from './health/health.module';
import { PrismaModule } from './prisma/prisma.module';
import { AuthModule } from './auth/auth.module';
import { TenancyModule } from './tenancy/tenancy.module';
import { CustomersModule } from './customers/customers.module';
import { ROUnitsModule } from './ro-units/ro-units.module';
import { JobsModule } from './jobs/jobs.module';
import { TechniciansModule } from './technicians/technicians.module';

import { AMCModule } from './amc/amc.module';
import { BillingModule } from './billing/billing.module';
import { ReportsModule } from './reports/reports.module';
import { RemindersModule } from './reminders/reminders.module';

/**
 * Root application module uniting all modular monolith domains.
 */
@Module({
  controllers: [BackupController, DriveController],
  imports: [
    PrismaModule,
    HealthModule,
    AuthModule,
    TenancyModule,
    CustomersModule,
    ROUnitsModule,
    JobsModule,
    TechniciansModule,

    AMCModule,
    BillingModule,
    ReportsModule,
    RemindersModule,
  ],
})
export class AppModule {}
