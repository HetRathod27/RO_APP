# Project Progress

## Current snapshot
- **Project:** RO Service Management SaaS.
- **Stage:** Milestone 1 (Project Foundation & Tooling) Completed & Verified.
- **Implementation:** Backend modular monolith foundation initialized in `backend/`. Milestone 2 (Auth) awaiting authorization.
- **Stack decision:** Flutter + Dart; Node.js + TypeScript + NestJS; PostgreSQL; Prisma; REST + JSON.
- **Architecture:** Modular monolith, one mobile app, one API, one database.
- **Tenant model:** Shared tables with `business_id`, enforced by server-side authorization.
- **Cost target:** ₹0 during development.
- **Deployment:** Not selected.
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

### Milestone 1 — Project Foundation & Tooling (Gate 1) — Completed 2026-10-24
- **Backend initialization:** NestJS 10 modular monolith initialized in `backend/` with Node.js 24 compatibility and pinned dependencies.
- **Environment & security baseline:** Created `backend/.env.example` without credentials, `.gitignore` excluding all secrets, build artifacts, and node_modules.
- **Error envelope & validation:** Implemented `HttpExceptionFilter` and `AllExceptionsFilter` enforcing standardized `{ statusCode, code, message, details, timestamp, path }` error envelopes and zero internal error/stack trace leakage. Configured global `ValidationPipe` with strict whitelisting to eliminate over-posting.
- **Health monitoring & Swagger:** Built `/api/v1/health` with `@nestjs/terminus` and `PrismaHealthIndicator` verifying PostgreSQL connectivity via lightweight `SELECT 1`. Configured Swagger docs at `/api/v1/docs` (development only).
- **Prisma & database configuration:** Configured Prisma ORM with PostgreSQL provider and client generator.
- **Testing & quality tooling:** Configured Jest 29 and Supertest 7 for unit and end-to-end testing. Configured ESLint (flat config) with zero warnings policy and Prettier.
- **Documentation:** Added comprehensive setup, configuration, and verification instructions in `backend/README.md`.
- **Verification results:**
  - `npm run typecheck`: Passed (0 errors).
  - `npm run lint`: Passed (0 errors, 0 warnings).
  - `npm run format:check`: Passed (all files match Prettier style).
  - `npm run test`: Passed (11 unit tests across 3 suites).
  - `npm run test:e2e`: Passed (2 end-to-end tests across 1 suite).
  - `npm run build`: Passed (production dist generated).
- **Known environment prerequisite:** Local PostgreSQL 16 service is running. Operator must create `ro_service_dev` database and specify credentials in `.env` before runtime database connection is established.
- **Next authorized step:** STOP and wait for review and explicit authorization for Milestone 2 (Authentication & Tenancy Foundation). Milestone 2 has NOT been started.

## Not yet confirmed / genuinely unresolved
- **Account recovery and password reset:** Token flow, expiry, and rate-limiting behavior. (D-013 deferred)
- **Technician invitation and acceptance flow.** (D-014 deferred to Gate 4)
- **AMC renewal, grace periods, and visit-type distinction.** (D-018 deferred)
- **Terminal job state administrative correction workflow.** (D-015 deferred)
- **Required customer fields beyond name and phone.** (address, alt contact, customer type — TBD)
- **Active business switching in V1 API.** (D-014 data model supports it; API behavior TBD)
- **Appointment structure:** Fixed datetime vs. time window vs. queue.
- **Appointment visibility for technicians.**
- **Offline support level.**
- **Data retention, export, and deletion policy.**
- **Deployment provider and backup plan.**
- **PostgreSQL Row-Level Security as defense in depth.**
- **Future statutory GST invoicing.** (D-019 deferred)
- **Audit depth for customer/RO unit edits** (what previous-value fields to capture).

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
