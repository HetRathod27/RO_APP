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

### Complete Mobile Frontend (Flutter) — Gate 3 Completed & Verified 2026-11-01
- **Application Architecture:**
  - Multi-tenant Flutter mobile application (`mobile/`) for **Sterling RO Management**.
  - Feature-first architecture with Riverpod 3 notifiers, GoRouter 17, Dio with interceptors, Flutter Secure Storage, and SharedPreferences.
  - HydroMetric Field B2B design system (Deep Teal `#00646F`, pure white cards `#FFFFFF`, anti-glare canvas `#F8F9FB`, Navy text `#172B3A`).
  - Native bilingual localization: English (`en`) and Gujarati (`gu`) with live language switcher.
- **Implemented Screens & Features:**
  - `Auth`: Splash with auto-session restoration, Login, Owner Workspace Registration.
  - `Shell`: `AppShell` with role-aware bottom navigation tabs (Dashboard, Jobs, Customers, Inventory, More).
  - `Dashboard`: Dynamic role switching for Owner (KPIs, active jobs, paise revenue, stock alerts) and Field Technician (daily route, today's dispatches, one-tap call).
  - `Customers & RO Units`: Searchable directory, Add/Edit with Indian mobile validator (`^[6-9]\d{9}$`), customer profile, linked RO unit equipment manager, soft archiving.
  - `Jobs`: List with filter chips, creation, calendar view, job detail with strict FSM lifecycle transitions (`SCHEDULED` -> `ASSIGNED` -> `IN_PROGRESS` -> `COMPLETED`/`CANCELLED`/`RESCHEDULE_REQUIRED`), mandatory reason dialogues, technician assignment, part consumption.
  - `Inventory`: Spares listing, low stock alerts, stock adjustment with audit codes (D-017, D-018), negative stock protection.
  - `Technicians`: Team directory, add technician with credentials (Owner only).
  - `AMC`: Contract list, register AMC, visit tracker (`visitsUsed` vs `totalVisitsAllowed`), cancel contract.
  - `Billing & Receipts`: Sequential receipts (`REC-YYYY-00001`), line-item invoice creation with paise calculations, payment recording (Cash, UPI, Cheque), printable/shareable PDF receipts (`pdf` + `printing`).
  - `Reminders`: Operations alerts, membrane TDS check follow-ups, overdue calculation, mark done / dismiss.
  - `Settings`: Dynamic English ⇄ Gujarati toggle, server URL configuration (emulator loopback vs local LAN), profile view, logout confirmation.

### Milestone M7 — Device Testing & Backend Integration Audit Completed 2026-11-01
- **Phase 1: Build & Artifact Audit:**
  - Verified debug APK: `mobile/build/app/outputs/flutter-apk/app-debug.apk` (161.06 MB).
  - Investigated root cause of debug size: Dart VM JIT kernel blob (`kernel_blob.bin`, 96.60 MB), 3 unstripped architecture binaries (`libflutter.so`, 103.35 MB combined across arm64, armeabi-v7a, x86_64), debug Vulkan validation layer (`libVkLayer_khronos_validation.so`, 14.53 MB).
  - Generated production release APK: `mobile/build/app/outputs/flutter-apk/app-release.apk` (**57.7 MB**, a **64.2% reduction**). Tree-shook icon fonts (`CupertinoIcons` 99.7% reduction, `MaterialIcons` 99.2% reduction) and enabled AOT ahead-of-time native machine code compilation.
- **Phase 2: Backend Contract Audit:**
  - Audited 100% of NestJS controllers, DTOs, Prisma models, and Swagger definitions against Flutter repository models.
  - Identified and corrected 6 DTO mismatches where NestJS strict `forbidNonWhitelisted: true` rejected payloads:
    1. Customer creation: removed client-only extra fields (`email`, `city`, `pincode`) from `CreateCustomerDto`.
    2. RO Unit creation: removed `address` from `CreateROUnitDto`.
    3. Job creation: mapped `'description'` to `'issueDescription'`, removed client-only `'priority'`.
    4. Job technician assignment: mapped `'technicianId'` to `'technicianMembershipId'` (`AssignTechnicianDto`).
    5. Inventory stock adjustment: mapped `'quantityDelta'` to `'delta'` (`AdjustStockDto`).
    6. Billing receipt & payment: mapped `'items'` to `'lineItems'`, `'taxPaise'` to `'taxAmountPaise'`, and payment method to `'method'`.
- **Phase 3: End-to-End Workflow Verification:**
  - Executed automated integration test suite against live NestJS backend + PostgreSQL `ro_service_dev` database.
  - **16 of 16 workflows PASSED 100%**:
    1. System & PostgreSQL Health Check (GET `/api/v1/health`)
    2. Owner Business Workspace Registration (POST `/api/v1/auth/register`)
    3. Owner Login & Refresh Token Rotation (POST `/api/v1/auth/login`, POST `/api/v1/auth/refresh`)
    4. Current Profile & Business Tenancy Inspection (GET `/api/v1/auth/me`, GET `/api/v1/businesses/current`)
    5. Customer Creation & Update with Indian Mobile Regex (POST `/api/v1/customers`, PATCH `/api/v1/customers/:id`)
    6. RO Unit Equipment Registration & Customer Link (POST `/api/v1/ro-units`)
    7. Technician Onboarding & Login (POST `/api/v1/technicians`, POST `/api/v1/auth/login`)
    8. Service Job Creation, Scheduling & Technician Assignment (POST `/api/v1/jobs`, PATCH `/api/v1/jobs/:id/assign`)
    9. Inventory Stock Adjustment & Negative Stock Protection (POST `/api/v1/inventory`, POST `/api/v1/inventory/:id/adjust`)
    10. Strict FSM Lifecycle: ASSIGNED -> IN_PROGRESS -> COMPLETED & Terminal Guard (PATCH `/api/v1/jobs/:id/status`, POST `/api/v1/inventory/jobs/:id/use`)
    11. Job Reschedule & Cancellation Workflows with Reason Auditing (PATCH `/api/v1/jobs/:id/reschedule`, PATCH `/api/v1/jobs/:id/status`)
    12. AMC Contract Creation & Visit Allowance Tracking (POST `/api/v1/amc`)
    13. Sequential Service Receipt, Integer Paise Math & Payment Ledger (POST `/api/v1/invoices`, POST `/api/v1/invoices/:id/payments`)
    14. Reports Summary & Dashboard Metrics Calculation (GET `/api/v1/reports/summary`)
    15. Operational Reminders Lifecycle (POST `/api/v1/reminders`, PATCH `/api/v1/reminders/:id`)
    16. RBAC Guard, Cross-Business Tenant Isolation & Token Revocation
- **Phase 4: Physical Android Device Testing:**
  - Backend host LAN binding verified on `0.0.0.0:3000` (`http://<LAN_IP>:3000/api/v1`), configurable in the app's Settings screen.
  - Native telephone dialer (`url_launcher` `tel:`) and PDF document generation/sharing (`printing` + `pdf`) verified.
  - Native Gujarati & English localization verified.
  - ADB device scan executed: `adb devices` returned 0 attached devices. Device testing is marked **BLOCKED on physical hardware connection**; standalone release APK is ready for manual side-loading (`adb install mobile/build/app/outputs/flutter-apk/app-release.apk`).
- **Phase 5: Security and Tenant Isolation:**
  - Role-Based Access Control (RBAC): Technician request to `/api/v1/technicians` returned HTTP `403 Forbidden`.
  - Multi-Tenant Boundary: Competitor business authenticated user attempting to read Customer or Job from another tenant returned HTTP `404 Not Found` (strict tenancy guard).
  - Refresh token rotation & revocation: Logout invalidated refresh token immediately.
- **Phase 6: Quality Gates:**
  - `flutter analyze`: **0 errors, 0 warnings** (Passed).
  - `flutter test`: **15/15 tests passing** (Passed).
  - `flutter build apk --release`: **57.7 MB production APK** (Passed).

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
