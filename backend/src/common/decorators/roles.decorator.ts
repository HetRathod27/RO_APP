import { SetMetadata } from '@nestjs/common';
import { Role } from '@prisma/client';
export const ROLES_KEY = 'capability';
const owner = [Role.OWNER];
const member = [Role.OWNER, Role.TECHNICIAN];
export const access = {
  'customers.view': member,
  'customers.manage': owner,
  'jobs.create': owner,
  'jobs.execute': member,
  'jobs.assign': owner,
  'jobs.reschedule': owner,
  'jobs.cancel': owner,
  'settings.manage': owner,
  'reports.view': owner,
  'billing.create': owner,
  'finance.record': owner,
  'products.view': member,
  'products.manage': owner,
  'products.install': member,
  'location.capture': member,
  'location.nearby': owner,
  'photos.upload': member,
  'photos.delete': owner,
  'backup.manage': owner,
  'amc.manage': owner,
  'reminders.manage': owner,
};
export type Capability = keyof typeof access;
export const Requires = (capability: Capability) => SetMetadata(ROLES_KEY, capability);
export const allowed = (role: Role, capability: Capability) =>
  access[capability].some((value) => role === value);
