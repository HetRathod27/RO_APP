# RO Service Management — Backend

Backend REST API modular monolith for the RO Service Management SaaS system, built with NestJS, TypeScript, Prisma ORM, and PostgreSQL.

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
```

### 2. Database Creation (Local PostgreSQL)

Connect to your local PostgreSQL instance and create the development database:

```sql
CREATE DATABASE ro_service_dev;
```

### 3. Generate Prisma Client

```bash
npm run prisma:generate
```

### 4. Run the Backend Locally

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

## Verification & Automated Testing

Run the full suite of checks:

```bash
# 1. Typecheck
npm run typecheck

# 2. Linter (zero warnings policy)
npm run lint

# 3. Code formatting check
npm run format:check

# 4. Unit tests
npm run test

# 5. End-to-end tests
npm run test:e2e

# 6. Production build check
npm run build
```

## Project Structure

```
backend/
├── prisma/
│   └── schema.prisma         # Prisma data schema & generator
├── src/
│   ├── common/
│   │   └── filters/          # Global exception filters (HttpExceptionFilter, AllExceptionsFilter)
│   ├── health/               # Health check module & Prisma health indicator (/api/v1/health)
│   ├── prisma/               # PrismaService and PrismaModule lifecycle wrapper
│   ├── app.module.ts         # Root NestJS application module
│   └── main.ts               # Application entrypoint, pipes, prefix, Swagger
├── test/
│   ├── app.e2e-spec.ts       # Supertest end-to-end test suite
│   └── jest-e2e.json         # Jest E2E configuration
├── .env.example              # Environment variables template
├── eslint.config.js          # ESLint flat config
├── nest-cli.json             # NestJS CLI configuration
├── package.json              # Project dependencies and npm scripts
├── tsconfig.json             # TypeScript configuration
└── tsconfig.build.json       # Production build TS configuration
```

## Architecture & Security Principles (Milestone 1)

- **Standardized Error Envelope**: All API error responses conform to `{ statusCode, code, message, details, timestamp, path }`.
- **Zero Information Leakage**: Unexpected server exceptions return generic HTTP 500 error envelopes without internal error details or stack traces (`AllExceptionsFilter`).
- **Input Validation**: `ValidationPipe` with `whitelist: true` and `forbidNonWhitelisted: true` prevents over-posting attacks.
- **Tenant Isolation Preparedness**: Server derives business tenancy context server-side; client cannot supply foreign tenant IDs.
