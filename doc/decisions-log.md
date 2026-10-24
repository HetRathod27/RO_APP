# Decisions Log

Use this file to record architecture and product decisions. New decisions should include date, status, rationale, and any superseded decision.

## D-001 — Mobile framework
- **Status:** Approved
- **Decision:** Flutter + Dart.
- **Rationale:** Cross-platform-capable mobile framework, with Android as the initial target.

## D-002 — Backend runtime and framework
- **Status:** Approved
- **Decision:** Node.js + TypeScript + NestJS.
- **Rationale:** Structured modular backend for business workflows, validation, and authorization.
- **Clarification:** Node.js is the runtime; NestJS is the framework. They are used together.

## D-003 — Database
- **Status:** Approved
- **Decision:** PostgreSQL.
- **Rationale:** Relational model, transactions, constraints, and reporting needs.

## D-004 — ORM
- **Status:** Approved
- **Decision:** Prisma ORM.
- **Rationale:** Typed queries and a defined schema/migration workflow.

## D-005 — API style
- **Status:** Approved
- **Decision:** REST + JSON.
- **Rationale:** Straightforward mobile/backend integration and future client reuse.

## D-006 — Architecture shape
- **Status:** Approved
- **Decision:** Modular monolith: one backend service with domain modules.
- **Rationale:** Lower operational complexity and easier early development than microservices.

## D-007 — Tenant data model
- **Status:** Approved baseline
- **Decision:** Shared database/tables with a `business_id` tenant key on tenant-owned records.
- **Rationale:** Simple initial SaaS model. Backend authorization and query scoping are mandatory.

## D-008 — Development budget
- **Status:** Approved
- **Decision:** Target ₹0 spending during development.
- **Rationale:** Use local and free/open-source tools. Do not use paid services without explicit approval.
- **Caveat:** Future hosting/free-tier conditions must be checked; free tiers may change.

## D-009 — Initial client scope
- **Status:** Approved baseline
- **Decision:** Android mobile app first. No separate customer-facing app in the initial version.
- **Rationale:** Focus on the service business workflow before adding more clients.

## D-010 — Future web dashboard
- **Status:** Future possibility
- **Decision:** Keep API reusable by a future web dashboard, but do not build the dashboard in the initial mobile MVP.
- **Rationale:** Avoid expanding scope too early.

## D-011 — Python backend
- **Status:** Not selected
- **Decision:** Do not add a Python backend initially.
- **Rationale:** Initial functionality is business workflow and transactional API logic. Add a separate service only for a specific approved need.

## D-012 — Offline synchronization
- **Status:** Initial baseline
- **Decision:** Do not build full offline-first sync for the first release unless explicitly approved.
- **Rationale:** Avoid conflict resolution and sync complexity before the core workflow is validated.

## D-013 — Authentication method (B1)
- **Status:** Approved — 2026-10-24
- **Decision:** Email + password authentication. Passwords hashed with bcrypt (work factor 12). Session represented by a short-lived JWT access token (15-minute expiry) and a database-persisted, hashed refresh token (7-day expiry) with rotation and revocation on each use or logout.
- **Rationale:** Zero external dependency; fully testable locally; compatible with ₹0 cost policy. Phone OTP or third-party identity provider may be added later as a separate auth strategy if explicitly approved.
- **Supersedes:** Open decision "Authentication, verification, session, and account recovery."

## D-014 — Multi-tenancy topology and membership model (B2)
- **Status:** Approved — 2026-10-24
- **Decision:** `BusinessMembership` join table linking `User` to `Business` with a role (`OWNER`, `TECHNICIAN`). Initial onboarding: one call atomically creates a `User`, a `Business`, and an `OWNER` `BusinessMembership`. Active `business_id` is derived server-side from the verified membership; it is never trusted from the client request body.
- **Rationale:** Supports future multi-business users without a schema migration; enforces server-side tenant isolation as required by D-007 and `security-and-tenancy.md`.
- **Supersedes:** Open decision "Technician permissions and invitations" (partially; full technician invitation flow remains TBD for Gate 4).

## D-015 — Service-job status model (B3)
- **Status:** Approved — 2026-10-24
- **Decision:** Six statuses: `SCHEDULED`, `ASSIGNED`, `IN_PROGRESS`, `COMPLETED`, `CANCELLED`, `RESCHEDULE_REQUIRED`.
  - Valid forward transitions: SCHEDULED → ASSIGNED, SCHEDULED → CANCELLED, SCHEDULED → RESCHEDULE_REQUIRED; ASSIGNED → IN_PROGRESS, ASSIGNED → CANCELLED, ASSIGNED → RESCHEDULE_REQUIRED; IN_PROGRESS → COMPLETED, IN_PROGRESS → CANCELLED (requires reason), IN_PROGRESS → RESCHEDULE_REQUIRED; RESCHEDULE_REQUIRED → SCHEDULED.
  - `COMPLETED` and `CANCELLED` are terminal states. Administrative correction of a terminal state requires a separately authorized workflow (not in V1).
  - Every transition is recorded in a `JobStatusHistory` table with `previous_status`, `new_status`, `reason` (required for CANCELLED and RESCHEDULE_REQUIRED), `changed_by_user_id`, and `changed_at`.
- **Rationale:** Prevents unauthorized state manipulation; provides a complete and auditable lifecycle trail.
- **Supersedes:** Open decision "Job lifecycle, scheduling, cancellation, late arrival, and rescheduling" (partially; appointment/rescheduling authority detail further resolved in D-016).

## D-016 — Rescheduling authority and history
- **Status:** Approved — 2026-10-24
- **Decision:** Rescheduling preserves the previous schedule details, new schedule details, reason, acting user ID, and timestamp in a `JobScheduleHistory` table. Cancellation is an OWNER-only action. Technicians may request a reschedule (transition to `RESCHEDULE_REQUIRED` with a mandatory reason); the owner then sets the new schedule and moves the job back to `SCHEDULED`. Cancellation after work has started (`IN_PROGRESS`) requires a non-empty reason string.
- **Rationale:** Separates the authority to cancel (which affects billing and SLA) from the field reality that technicians cannot always attend.

## D-017 — Inventory negative-stock prevention and correction audit (B4 supplement)
- **Status:** Approved — 2026-10-24
- **Decision:** Negative stock is not permitted. A `JobPartUsage` write that would reduce stock below zero is rejected with a domain error (`INSUFFICIENT_STOCK`). Manual stock corrections (replenishment, damage write-off, audit adjustment) are recorded as `InventoryAdjustment` entries with a mandatory `reason_code` (`PURCHASE_RECEIPT`, `PHYSICAL_AUDIT_CORRECTION`, `DAMAGED_SCRAP`, `CUSTOMER_RETURN`) and `adjusted_by_user_id`. Direct quantity overwrites are not allowed; all changes flow through adjustment records.
- **Rationale:** Preserves a continuous auditable stock trail; prevents silent discrepancies.
- **Supersedes:** Open decision "Inventory model and stock adjustments."

## D-018 — AMC visit allowance model
- **Status:** Approved — 2026-10-24
- **Decision:** An `AMCContract` records contract start date, end date, and a `total_visits_allowed` integer. A service job must be explicitly marked `amc_covered = true` by the owner before a visit is deducted. Marking a job AMC-covered decrements `visits_used` on the contract transactionally. The system prevents marking a job AMC-covered if the contract is expired or `visits_used >= total_visits_allowed`. More complex entitlement rules (breakdown visit vs. routine visit distinction, renewal, grace periods) are deferred and require a separate approval.
- **Rationale:** Captures the minimum required to track AMC status without inventing unapproved entitlement logic.
- **Supersedes:** Open decision "AMC rules" (partially; complex renewal and notification rules remain future TBD).

## D-019 — Billing scope for V1: service receipts, not GST invoices
- **Status:** Approved — 2026-10-24
- **Decision:** Version 1 generates service receipts (line items with description, quantity, unit rate in paise, and total). Tax is an optional flat-amount field stored in paise; the system does not calculate or validate GST splits, HSN/SAC codes, or GSTIN in V1. Invoice numbering uses a sequential per-business counter. The data schema must be designed to accommodate a future statutory GST implementation without a breaking migration (e.g., reserved nullable columns for GSTIN, HSN/SAC, tax type).
- **Rationale:** Avoids committing to statutory tax compliance without a jurisdiction-specific review; keeps V1 scope achievable.
- **Supersedes:** Open decision "Invoice and GST scope."
- **Constraint:** Do not claim legal GST compliance without an explicit separate validation and approval process.

## D-020 — Monetary storage (B5)
- **Status:** Approved — 2026-10-24
- **Decision:** All monetary amounts (line-item unit rates, totals, tax, payment amounts) are stored as integer paise (1 INR = 100 paise) in PostgreSQL `BIGINT` columns. Floating-point types (`FLOAT`, `DOUBLE`, `REAL`) are never used for monetary values. Application arithmetic uses integer operations only.
- **Rationale:** Eliminates IEEE-754 rounding errors and balance-reconciliation drift.
- **Supersedes:** Open decision "Payments, refunds, and corrections" (monetary precision aspect).

## D-021 — Payment tracking: partial payments and financial audit trail
- **Status:** Approved — 2026-10-24
- **Decision:** An invoice may have multiple `Payment` records. The invoice maintains a derived `paid_amount` (sum of linked non-voided payments) and a computed status (`UNPAID`, `PARTIALLY_PAID`, `PAID`). Payment method is stored as an enum: `CASH`, `UPI`, `BANK_TRANSFER`, `CHEQUE`. Payment records are immutable after creation. Corrections and refunds are recorded as new `Payment` entries with a negative amount and a mandatory `reference_payment_id` pointing to the original entry. Direct editing or deletion of payment records is not permitted.
- **Rationale:** Preserves a complete, tamper-evident financial ledger; supports reconciliation and future reporting.
- **Supersedes:** Open decision "Payments, refunds, and corrections."

## D-022 — Customer phone uniqueness and RO unit serial uniqueness (B4)
- **Status:** Approved — 2026-10-24
- **Decision:** `Customer.phone` is required and validated to a 10-digit Indian mobile format, but is not enforced as unique within a business. Indexed as `(business_id, phone)` for search performance. The API returns an informational warning if a duplicate phone exists within the business, but does not block creation. `ROUnit.serial_number` is optional. When provided it must be unique within the business: enforced via `@@unique([business_id, serial_number])` in the Prisma schema.
- **Rationale:** Reflects field reality where families share mobile numbers and assembled purifiers lack serial plates.
- **Supersedes:** Open decision about customer and RO unit uniqueness constraints.

## Open decisions (remaining after 2026-10-24 session)
- Full technician invitation and acceptance flow (Gate 4; partially addressed by D-014).
- AMC renewal, grace periods, and breakdown-vs-routine visit distinction (D-018 deferred).
- Administrative correction workflow for terminal job states (D-015 deferred).
- Data retention, export, and deletion policy.
- Production deployment and backup provider.
- Whether PostgreSQL Row-Level Security will be used as defense in depth.
- Future statutory GST invoicing requirements (D-019 deferred).
- Account recovery and password reset flow (not yet specified under D-013).
- Whether one user may actively belong to and switch between multiple businesses in V1 (D-014: data model supports it; API behavior is still restricted to primary business).

## Change rule
Do not overwrite a decision silently. Add a new entry explaining what changed and why, and update the relevant documents after user approval.
