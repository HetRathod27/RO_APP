# Conceptual Data Model

**Important:** This is a conceptual design, not a Prisma schema, SQL migration, or approval to create tables. Decisions marked **Approved** reflect confirmed choices from the decisions log. Remaining **TBD** items must not be invented by the coding agent.

## 1. Core entities

### Business
Represents one RO service business/tenant.
- `id`
- `name`
- `invoice_sequence` — per-business sequential counter for receipt numbering (D-019)
- `created_at`
- `updated_at`
- business settings such as preferred language, if approved

### User
Represents a person who can authenticate. **[D-013 Approved]**
- `id`
- `email` — unique, required; the login credential
- `password_hash` — bcrypt-hashed; never returned in API responses
- `name` — display name
- `phone` — optional operational contact number; not used for authentication
- `created_at`
- `updated_at`

### BusinessMembership
Connects a user to a business and describes their role. **[D-014 Approved]**
- `id`
- `business_id`
- `user_id`
- `role` — enum: `OWNER`, `TECHNICIAN`
- `status` — enum: `ACTIVE`, `INACTIVE` (deactivation; deletion behavior TBD)
- `created_at`

One user may belong to multiple businesses at the data-model level. In V1 the API resolves the active business from the single primary membership created at onboarding; active business switching is a future capability.

### Customer
A customer record owned by a business. **[D-022 Approved]**
- `id`
- `business_id`
- `name` — required
- `phone` — required; 10-digit Indian mobile format; indexed with `business_id`; not unique within business
- `address` — optional free text
- `notes` — optional
- `is_archived` — boolean, default false
- `created_at`, `updated_at`

### ROUnit
A purifier/unit associated with a customer. **[D-022 Approved]**
- `id`
- `business_id`
- `customer_id`
- `brand` — optional
- `model` — optional
- `serial_number` — optional; unique within business when present (`@@unique([business_id, serial_number])`)
- `installation_date` — optional date
- `notes` — optional
- `is_archived` — boolean, default false
- `created_at`, `updated_at`

### ServiceJob
A service visit or work item. **[D-015, D-016 Approved]**
- `id`
- `business_id`
- `customer_id`
- `ro_unit_id` — optional
- `service_type` — short label or free text describing the type of service
- `issue_description` — required free text describing the reported fault or request
- `scheduled_at` — nullable datetime; set when job is SCHEDULED
- `status` — enum: `SCHEDULED`, `ASSIGNED`, `IN_PROGRESS`, `COMPLETED`, `CANCELLED`, `RESCHEDULE_REQUIRED`
- `assigned_technician_id` — nullable; references `BusinessMembership`
- `amc_covered` — boolean, default false; set explicitly by OWNER to consume an AMC visit
- `amc_contract_id` — nullable; set when `amc_covered = true`
- `completion_notes` — optional
- `created_at`, `updated_at`

### JobStatusHistory
Immutable audit record for every service-job status transition. **[D-015 Approved]**
- `id`
- `service_job_id`
- `previous_status`
- `new_status`
- `reason` — required when `new_status` is `CANCELLED` or `RESCHEDULE_REQUIRED`
- `changed_by_user_id`
- `changed_at`

### JobScheduleHistory
Immutable audit record for every reschedule event. **[D-016 Approved]**
- `id`
- `service_job_id`
- `previous_scheduled_at`
- `new_scheduled_at`
- `reason` — required
- `changed_by_user_id`
- `changed_at`

### Technician
Represented by `User` + `BusinessMembership` with role `TECHNICIAN`. No separate table. **[D-014 Approved]**

### InventoryItem
A part or consumable stocked by a business. **[D-017 Approved]**
- `id`
- `business_id`
- `name` — required
- `sku` — optional short identifier
- `category` — optional
- `quantity_in_stock` — non-negative integer; never goes below zero
- `unit` — optional (e.g., "piece", "litre")
- `reorder_threshold` — optional integer; triggers a low-stock flag
- `created_at`, `updated_at`

### InventoryAdjustment
Immutable record of every stock quantity change. **[D-017 Approved]**
- `id`
- `business_id`
- `inventory_item_id`
- `delta` — signed integer; positive = stock added, negative = stock consumed/removed
- `reason_code` — enum: `PURCHASE_RECEIPT`, `PHYSICAL_AUDIT_CORRECTION`, `DAMAGED_SCRAP`, `CUSTOMER_RETURN`, `JOB_USAGE`
- `reference_job_id` — nullable; populated for `JOB_USAGE` entries
- `notes` — optional free text
- `adjusted_by_user_id`
- `adjusted_at`

### JobPartUsage
Records parts consumed by a service job; creates a corresponding `InventoryAdjustment` in the same transaction. **[D-017 Approved]**
- `id`
- `business_id`
- `service_job_id`
- `inventory_item_id`
- `quantity_used` — positive integer
- `recorded_by_user_id`
- `created_at`

### AMCContract
Represents a maintenance contract. **[D-018 Approved]**
- `id`
- `business_id`
- `customer_id`
- `ro_unit_id` — optional
- `start_date` — required date
- `end_date` — required date
- `total_visits_allowed` — required positive integer
- `visits_used` — non-negative integer; incremented transactionally when a job is marked `amc_covered`
- `status` — enum: `ACTIVE`, `EXPIRED`, `CANCELLED`
- `notes` — optional
- `created_at`, `updated_at`

### Invoice
A service receipt record. **[D-019, D-020, D-021 Approved]**
- `id`
- `business_id`
- `customer_id`
- `service_job_id` — optional
- `receipt_number` — string; generated from `Business.invoice_sequence` at creation; unique within business
- `issue_date` — required date
- `subtotal_paise` — BIGINT; sum of all line item totals
- `tax_amount_paise` — BIGINT; optional flat tax amount
- `total_paise` — BIGINT; `subtotal_paise + tax_amount_paise`
- `paid_amount_paise` — BIGINT; derived sum of non-void linked payments; maintained on payment writes
- `status` — enum: `UNPAID`, `PARTIALLY_PAID`, `PAID`
- `gstin` — nullable; reserved for future GST implementation
- `created_at`, `updated_at`

### InvoiceLineItem
One line on a service receipt. **[D-019, D-020 Approved]**
- `id`
- `invoice_id`
- `description` — required
- `quantity` — positive integer or decimal as appropriate
- `unit_rate_paise` — BIGINT
- `line_total_paise` — BIGINT (`quantity × unit_rate_paise`)
- `hsn_sac_code` — nullable; reserved for future GST implementation

### Payment
An immutable payment record linked to an invoice. **[D-020, D-021 Approved]**
- `id`
- `business_id`
- `invoice_id`
- `amount_paise` — BIGINT; positive for payment received, negative for refund/correction
- `method` — enum: `CASH`, `UPI`, `BANK_TRANSFER`, `CHEQUE`
- `reference_number` — optional string (UPI transaction ID, cheque number, etc.)
- `reference_payment_id` — nullable; required when `amount_paise < 0` (correction or refund); references the original `Payment.id`
- `notes` — optional
- `paid_at` — required datetime
- `recorded_by_user_id`
- `created_at`

Payment records are **immutable after creation**. Edits and deletes are not permitted. Corrections use a new negative-amount entry.

### Reminder
A reminder/follow-up record.
- `id`
- `business_id`
- related entity reference where appropriate
- due date/time
- status
- channel (manual/in-app/other only if approved)
- timestamps

## 2. Data rules
- Every tenant-owned entity must be scoped to `business_id`. **[Approved]**
- A child record's parent must belong to the same business; verify at the application layer before every write. **[Approved]**
- Foreign keys are used for all parent-child relationships.
- Add indexes on `(business_id, ...)` for common filters including customer, status, and relevant dates.
- Avoid hard deletes for financial and audit records. Archiving uses soft-delete flags.
- Use UTC for all stored timestamps. The client is responsible for display timezone conversion.
- **All monetary values are stored as integer paise (BIGINT).** No floating-point types for money. **[D-020 Approved]**
- Status-history and schedule-history tables are append-only; no updates or deletes. **[D-015, D-016 Approved]**
- Payment records are append-only; corrections require a new negative entry. **[D-021 Approved]**
- Inventory quantity changes always flow through `InventoryAdjustment` records; no direct overwrites. **[D-017 Approved]**

## 3. Remaining unresolved design decisions
- **Account recovery and password reset:** Flow, token expiry, and rate-limiting behavior not yet specified. (D-013 deferred)
- **Technician invitation flow:** How a business owner invites a technician, and the acceptance mechanism. (D-014 deferred to Gate 4)
- **AMC renewal, grace periods, and visit type distinction:** Breakdown vs. routine visit quotas and what happens after expiry. (D-018 deferred)
- **Terminal job state administrative correction:** Process for correcting erroneously completed or cancelled jobs. (D-015 deferred)
- **Required customer fields beyond name and phone:** Address, alternative contact, customer type. (TBD)
- **Data retention, export, and deletion policy:** How long records are kept; GDPR/Indian privacy law considerations; deletion workflow.
- **Future statutory GST invoicing:** GSTIN, HSN/SAC codes, CGST/SGST/IGST splits, credit notes. (D-019 deferred)
- **Active business switching in V1:** Whether multi-business users may switch context within V1 API. (D-014 deferred)
