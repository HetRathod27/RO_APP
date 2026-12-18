# System Architecture

## 1. Architecture decision
Use a **single Flutter Android app + a single NestJS REST API + a single PostgreSQL database**, organized as a modular monolith.

This is the approved baseline architecture for planning. It is not an instruction to create code immediately.

## 2. High-level diagram

```text
┌─────────────────────────────┐
│ Flutter Android Application │
│ Dart · UI · state · routing │
└──────────────┬──────────────┘
               │ HTTPS + REST/JSON
               ▼
┌────────────────────────────────────────┐
│ NestJS Backend (one deployable service)│
│ Auth · Tenancy · Customers · RO Units  │
│ Jobs · Staff · Inventory · AMC · Billing│
│ Validation · Authorization · Logging   │
└───────────────────┬────────────────────┘
                    │ Prisma
                    ▼
┌────────────────────────────────────────┐
│ PostgreSQL                             │
│ Shared database and tables             │
│ Business/tenant-scoped records         │
└────────────────────────────────────────┘
```

External services are optional and must not be introduced without approval and a cost review.

## 3. Component responsibilities

### Flutter client
- Present mobile UI and navigation.
- Validate inputs for user experience; never treat client validation as a security boundary.
- Call the backend through a centralized API client.
- Keep authentication material in appropriate secure storage after the storage approach is selected.
- Show loading, empty, offline/network error, and server error states.
- Avoid direct database access.
- Avoid embedding server secrets in the app.

### NestJS backend
- Own business rules and authoritative validation.
- Authenticate callers and authorize each operation.
- Determine the active business/tenant from trusted server-side identity and membership data.
- Apply tenant scope to every tenant-owned query.
- Use modules for business domains.
- Expose versioned REST endpoints.
- Centralize error handling, request validation, logging, and API documentation.
- Use transactions where a business action changes multiple related records.

### PostgreSQL
- Persist relational business data.
- Enforce primary keys, foreign keys, uniqueness, and suitable indexes.
- Store tenant ownership on tenant-owned records.
- Use migrations under version control.
- Backups and restore procedures must be designed before production use.

### Prisma
- Provide typed database access and schema/migration workflow.
- Never use production data or destructive migration commands casually.
- Migration changes require review and approval.

## 4. Backend module boundaries
Potential NestJS modules:
- `auth`
- `businesses` / `tenancy`
- `users` / `memberships`
- `customers`
- `ro-units`
- `service-jobs`
- `technicians`
- `inventory`
- `amc`
- `invoices`
- `payments`
- `reminders`
- `reports`
- `health`

Create only modules required by the approved MVP. Do not scaffold every future module automatically.

## 5. Multi-tenancy model
- Shared database and shared tables are the starting model.
- Tenant-owned records have a `business_id` (or one consistently selected equivalent).
- Backend authorization must verify the caller's membership and permissions for that business.
- Client-supplied `business_id` is not trusted by itself.
- Tenant scoping must apply to reads, updates, deletes, searches, exports, background jobs, and nested resource lookups.
- PostgreSQL Row-Level Security may be added as defense in depth after its transaction/connection-pooling behavior is carefully designed and tested.
- Never rely on hiding UI elements as access control.

## 6. API and database boundaries
- Flutter communicates only with the backend API.
- The backend is the only application component that connects to PostgreSQL.
- Use REST + JSON, with a versioned path such as `/api/v1`.
- Keep API contracts stable and document changes.
- Use database transactions for operations that must succeed or fail together.
- Use idempotency keys for retryable create/payment-like operations where duplicate execution would be harmful.

## 7. Deployment shape
Development can run locally. A production deployment is not defined yet because the user wants to avoid spending money during development. Before any deployment, compare current free tiers, limits, card requirements, data-region options, sleep behavior, and backup/export options. Do not assume any free tier is permanent.

## 8. Architecture anti-goals
Do not introduce at MVP:
- Microservices.
- Kubernetes.
- Separate Python/AI service.
- Event streaming infrastructure.
- Redis or a queue server without a demonstrated need.
- Complex full offline sync engine.
- A separate web frontend before the Android workflow is proven.
