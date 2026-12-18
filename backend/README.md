# RO Service Management — Backend

Production-ready backend REST API modular monolith for the RO Service Management SaaS system, built with NestJS, TypeScript, Prisma ORM, and PostgreSQL.

## Prerequisites

- **Node.js**: `>= 20.0.0` (LTS recommended)
- **npm**: `>= 10.0.0`
- **PostgreSQL**: Local PostgreSQL 16+ instance running on `localhost:5432`

## Local Setup

### 1. Environment Configuration

Copy `.env.example` to `.env`:

```bash
cp .env.example .env
```

Ensure `DATABASE_URL` matches your local PostgreSQL configuration:
```env
DATABASE_URL="postgresql://postgres:YOUR_PASSWORD@localhost:5432/ro_service_dev?schema=public"
JWT_SECRET="dev-insecure-jwt-secret-replace-in-production-min-32-chars"
JWT_EXPIRES_IN="15m"
REFRESH_TOKEN_EXPIRES_IN_DAYS="7"
```

### 2. Database Creation & Migration

Connect to your local PostgreSQL instance and create the development database:

```sql
CREATE DATABASE ro_service_dev;
```

Run database migrations to initialize all 17 tables, 8 enums, foreign keys, and indexes:

```bash
npx prisma migrate dev
```

Generate Prisma Client types:

```bash
npm run prisma:generate
```

### 3. Run the Backend Locally

```bash
# Development mode with watch:
npm run start:dev

# Production build and run:
npm run build
npm run start:prod
```

Server starts by default at `http://localhost:3000`.

- Health check endpoint: `GET http://localhost:3000/api/v1/health`
- OpenAPI/Swagger UI: `http://localhost:3000/api/v1/docs`

## Implemented API Modules & Endpoints

| Domain | Base Path | Methods & Descriptions |
| :--- | :--- | :--- |
| **Auth** | `/api/v1/auth` | `POST /register`, `POST /login`, `POST /refresh`, `POST /logout`, `GET /me`, `PATCH /me` |
| **Tenancy** | `/api/v1/business` | `GET /current`, `PATCH /current` (Owner only) |
| **Technicians** | `/api/v1/technicians` | `POST /`, `GET /`, `GET /:id`, `PATCH /:id` (Owner only staff management) |
| **Customers** | `/api/v1/customers` | `POST /`, `GET /`, `GET /:id`, `PATCH /:id`, `DELETE /:id` (Indian phone format, duplicate warning) |
| **RO Units** | `/api/v1/ro-units` | `POST /`, `GET /`, `GET /:id`, `PATCH /:id`, `DELETE /:id` (Serial unique per business) |
| **Jobs** | `/api/v1/jobs` | `POST /`, `GET /`, `GET /:id`, `PATCH /:id/status` (FSM rules), `PATCH /:id/reschedule` (Owner only), `PATCH /:id/assign` |
| **Inventory** | `/api/v1/inventory` | `POST /items`, `GET /items`, `GET /items/:id`, `PATCH /items/:id`, `POST /items/:id/adjust` (No negative stock), `POST /jobs/:id/parts` |
| **AMC** | `/api/v1/amc` | `POST /contracts`, `GET /contracts`, `GET /contracts/:id`, `PATCH /contracts/:id` |
| **Billing** | `/api/v1/billing` | `POST /invoices` (Integer paise math, receipt counter), `GET /invoices`, `GET /invoices/:id`, `POST /invoices/:id/payments` (Ledger, refund reference), `GET /invoices/:id/payments` |
| **Reports** | `/api/v1/reports` | `GET /summary` (Aggregated counts, financial totals in paise, low-stock count) |
| **Reminders** | `/api/v1/reminders` | `POST /`, `GET /`, `GET /:id`, `PATCH /:id` |
| **Health** | `/api/v1/health` | `GET /` (Live database connectivity check) |

## Verification & Automated Testing

Run the full suite of checks:

```bash
# 1. Typecheck (tsc --noEmit)
npm run typecheck

# 2. Linter (zero warnings policy)
npm run lint

# 3. Code formatting check (Prettier)
npm run format:check

# 4. Unit tests (Jest)
npm run test

# 5. End-to-end tests (Supertest + Jest)
npm run test:e2e

# 6. Production build check (nest build)
npm run build
```

## Architecture & Security Principles

- **Server-Side Tenancy Isolation (D-014)**: All operations resolve `businessId` from the authenticated JWT session (`TenantGuard`). Client cannot supply or alter tenant IDs.
- **Service Job State Machine (D-015, D-016)**: Strict valid transitions (`SCHEDULED` -> `ASSIGNED` -> `IN_PROGRESS` -> `COMPLETED`/`RESCHEDULE_REQUIRED`/`CANCELLED`). Terminal states (`COMPLETED`, `CANCELLED`) are immutable. Owner-only cancellation with mandatory reason. Append-only `JobStatusHistory` and `JobScheduleHistory`.
- **Negative Stock Prevention (D-017)**: All stock modifications go through atomic transactions (`InventoryAdjustment` audit record with reason code). Requests causing negative stock are rejected with `INSUFFICIENT_STOCK`.
- **AMC Visit Limits (D-018)**: When creating jobs with `amc_covered = true`, active contract visit allowances are validated and decremented transactionally.
- **Receipts & Integer Paise Financials (D-019, D-020, D-021)**: Service receipts (not statutory GST invoices). Currency stored as 64-bit integer paise (`BigInt`) in PostgreSQL; converted to JSON-safe numbers/strings via `BigIntInterceptor`. Sequential receipt counters (`REC-XXXX-00001`). Immutable payment ledger; refunds require valid reference payment ID.
- **Indian Phone Validation (D-022)**: 10-digit Indian mobile format regex (`^[6-9]\d{9}$`). Phone numbers are not unique per business, but emit duplicate warnings. RO serial numbers are unique per business when provided.
