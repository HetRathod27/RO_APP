# Project Progress

## Current snapshot
- **Project:** RO Service Management SaaS.
- **Stage:** Complete Backend V1 (All Domains & Migration) Completed & Verified.
- **Implementation:** Backend modular monolith in `backend/` with all 13 modules, 17 Prisma models, applied PostgreSQL database migration on `ro_service_dev`, and full unit/e2e test coverage.
- **Stack decision:** Flutter + Dart; Node.js + TypeScript + NestJS; PostgreSQL; Prisma; REST + JSON.
- **Architecture:** Modular monolith, one mobile app, one API, one database.
- **Tenant model:** Shared tables with `business_id`, enforced by server-side authorization (`TenantGuard`).
- **Cost target:** ₹0 during development.
- **Deployment:** Not selected (local development).
- **Web dashboard:** Future possibility; not in initial mobile MVP.
- **Python service:** Not planned unless an approved future requirement justifies it.
- **Full offline sync:** Not planned for the initial version.

## Completed planning decisions
- Product is aimed at independent RO service businesses in India.
- Mobile-first Android app is the initial client.
- Backend is a single modular monolith.
- PostgreSQL is the selected database.
- Prisma is the selected ORM.
- Future clients should reuse the same API.
- Paid services must not be introduced without approval.
- Antigravity must not implement without explicit approval.
- **Authentication method:** Email + password, bcrypt (WF12), JWT (15 min access), hashed refresh tokens with rotation (7-day). (D-013, 2026-10-24)
- **Tenancy model:** `BusinessMembership` table with `OWNER` and `TECHNICIAN` roles. Active business derived server-side. (D-014, 2026-10-24)
- **Service-job statuses:** `SCHEDULED`, `ASSIGNED`, `IN_PROGRESS`, `COMPLETED`, `CANCELLED`, `RESCHEDULE_REQUIRED`. FSM with enforced transitions. Terminal states immutable in V1. (D-015, 2026-10-24)
- **Rescheduling authority and history:** OWNER cancels; technician requests reschedule. Full history in `JobStatusHistory` and `JobScheduleHistory`. (D-016, 2026-10-24)
- **Inventory stock policy:** Negative stock prevented. All changes via `InventoryAdjustment` with mandatory reason codes. (D-017, 2026-10-24)
- **AMC contracts:** Date range + `total_visits_allowed` + `visits_used`. Explicit OWNER action to mark a job AMC-covered and consume a visit. (D-018, 2026-10-24)
- **V1 billing scope:** Service receipts only; not statutory GST invoices. Schema extensible for future GST. (D-019, 2026-10-24)
- **Monetary storage:** Integer paise stored as PostgreSQL BIGINT. No floating-point arithmetic for money. (D-020, 2026-10-24)
- **Payments:** Immutable records; partial payments supported; corrections via negative-amount entries referencing original. (D-021, 2026-10-24)
- **Uniqueness:** Customer phone required but not unique per business; RO serial optional but unique per business when present. (D-022, 2026-10-24)

## Completed implementation milestones

### Complete Backend V1 — Implemented & Verified 2026-10-27
- **Database & Migration:**
  - 17 models defined in `prisma/schema.prisma` (`User`, `Business`, `BusinessMembership`, `RefreshToken`, `Customer`, `ROUnit`, `ServiceJob`, `JobStatusHistory`, `JobScheduleHistory`, `InventoryItem`, `InventoryAdjustment`, `JobPartUsage`, `AMCContract`, `Invoice`, `InvoiceLineItem`, `Payment`, `Reminder`, `SystemCheck`).
  - Migration review package reviewed and authorized by user; applied via `npx prisma migrate dev --name init_v1` to local PostgreSQL `ro_service_dev` database.
  - Live PostgreSQL database queries verified with `@prisma/client`.
- **Implemented Domains:**
  - `Auth`: Email/password registration, login, refresh token rotation with reuse detection, profile get/patch.
  - `Tenancy`: Business profile get/patch with owner role guard.
  - `Technicians`: Owner-only staff management (add technician, view list/profile, deactivate).
  - `Customers`: Create with 10-digit Indian phone regex (`^[6-9]\d{9}$`), duplicate warning emission, search, list, patch, archive.
  - `RO Units`: Create with customer foreign key validation, serial uniqueness per business, update, archive.
  - `Jobs`: Create with atomic initial status and history, FSM transition validator, owner-only cancellation with mandatory reason, technician reschedule request with reason, owner reschedule with schedule history, technician assignment.
  - `Inventory`: Create item, adjust stock with atomic adjustment history and negative stock guard (`INSUFFICIENT_STOCK`), job part usage with atomic quantity deduction.
  - `AMC`: Contract creation with visit allowances, job amc-covered deduction check.
  - `Billing`: Integer paise math, sequential receipt counter (`REC-XXXX-00001`), line items, immutable payment ledger, partial payment tracking, refund/correction with reference payment ID check.
  - `Reports`: Business summary metrics (jobs by status, financial totals in paise, inventory stock & low-stock count, active AMC contracts).
  - `Reminders`: Create, query, mark completed/dismissed.
  - `Health`: Real-time PostgreSQL database check.
- **Verification results:**
  - `npm run typecheck`: Passed (0 errors).
  - `npm run lint`: Passed (0 errors, 0 warnings with `--max-warnings 0`).
  - `npm run format:check`: Passed (all files Prettier formatted).
  - `npm run test`: Passed (37 unit tests across 7 suites).
  - `npm run test:e2e`: Passed (6 end-to-end tests across 1 suite).
  - `npm run build`: Passed (clean production build in `dist/`).
  - Live PostgreSQL verification: Connected and queried `ro_service_dev` with 0 errors.

## Not yet confirmed / genuinely unresolved
- **Account recovery and password reset:** Token flow, expiry, and rate-limiting behavior. (D-013 deferred)
- **Technician invitation via SMS/WhatsApp** (deferred to when external communication services are approved).
- **AMC renewal, grace periods, and visit-type distinction.** (D-018 deferred)
- **Terminal job state administrative correction workflow.** (D-015 deferred)
- **Mobile Client Implementation (Flutter):** Gate 2 mobile client integration.
- **Production Deployment Provider & CI/CD Pipeline.**
- **PostgreSQL Row-Level Security as defense in depth.**

## How to update this file
After an approved task is actually completed, record:
- Date.
- Milestone.
- What changed.
- Files created/modified.
- Tests and build results.
- Known limitations.
- Next approved step.

Do not list planned work as completed.
