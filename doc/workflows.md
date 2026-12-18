# Core Workflows and Lifecycle Rules

**Important:** This document defines the intended flow at a high level. Exact status names, permissions, and exception rules remain open until approved.

## 1. Customer and RO unit
1. Owner opens Customers.
2. Owner creates a customer with approved fields.
3. Owner optionally adds one or more RO units.
4. Customer detail shows related RO units and service history.
5. Owner can update or archive records according to retention rules.

## 2. Service job
1. Owner creates a job for a customer and optionally a specific RO unit.
2. Owner records the service request/issue and any approved schedule details.
3. If technician assignment is in scope, owner assigns a technician.
4. Job progresses through approved states.
5. Technician/owner records work performed, parts used, and completion notes as permitted.
6. If billing is in scope, an invoice/payment record can be linked.
7. Job history remains available according to the retention policy.

## 3. Service-job status model — Approved [D-015, D-016]

```
 SCHEDULED ──────────────────────────────────────────────────────┐
     │                                                           │
  assign technician                                              │
     ▼                                                           │
 ASSIGNED ───────────────────────────────────────────────────────┤  CANCELLED
     │                                                           │  (terminal)
  start work                                                     │
     ▼                                                     ──────┘
 IN_PROGRESS ─────────────────────────┐
     │                                │
  complete                     reschedule request
     ▼                                │
 COMPLETED ◄─────────────────┐        ▼
 (terminal)                  │  RESCHEDULE_REQUIRED
                             │        │
                             │   owner sets new schedule
                             │        ▼
                             └── SCHEDULED
```

**Valid transitions:**
- `SCHEDULED` → `ASSIGNED` (owner assigns technician)
- `ASSIGNED` → `IN_PROGRESS` (technician or owner starts work)
- `IN_PROGRESS` → `COMPLETED` (work finished; completion notes recommended)
- `SCHEDULED`, `ASSIGNED`, or `IN_PROGRESS` → `CANCELLED` (OWNER only; reason required when cancelling from `IN_PROGRESS`)
- `SCHEDULED`, `ASSIGNED`, or `IN_PROGRESS` → `RESCHEDULE_REQUIRED` (technician may request this; owner must set new schedule; reason required)
- `RESCHEDULE_REQUIRED` → `SCHEDULED` (owner sets new `scheduled_at`)

**Terminal states:** `COMPLETED` and `CANCELLED` permit no further status changes in V1. An administrative correction workflow for terminal states is not in scope and requires separate authorization.

**Audit:** Every transition writes an immutable `JobStatusHistory` record with `previous_status`, `new_status`, `reason`, `changed_by_user_id`, and `changed_at`.

**Schedule history:** Every reschedule writes an immutable `JobScheduleHistory` record with `previous_scheduled_at`, `new_scheduled_at`, `reason`, `changed_by_user_id`, and `changed_at`.

## 4. Appointment rules — partially resolved, partially unresolved

**Resolved:**
- Cancellation is an OWNER-only action.
- Technicians may not cancel; they may request rescheduling (`RESCHEDULE_REQUIRED`) with a mandatory reason.
- Cancellation after work starts (`IN_PROGRESS`) requires a non-empty cancellation reason.
- Rescheduling history is preserved in full (see D-016).

**Still unresolved — require a decision before scheduling features are built:**
- Is an appointment a fixed datetime, a time window, or a queue/order?
- Who can see the appointment list: owner only, or assigned technician too?
- Automatic no-show/late detection: not in V1 scope.

## 5. Inventory usage — Approved [D-017]
1. Owner or technician selects a part and quantity used for a job.
2. Backend verifies: (a) item belongs to the same business; (b) `quantity_used` does not exceed `quantity_in_stock`.
3. If stock is insufficient, the request is rejected with `INSUFFICIENT_STOCK`. Work cannot be closed with those parts until stock is replenished.
4. A successful part usage creates one `JobPartUsage` record **and** one `InventoryAdjustment` record (`reason_code: JOB_USAGE`, negative delta) in a single database transaction. Neither is written without the other.
5. Manual stock corrections (purchase receipt, damage write-off, audit) are recorded as `InventoryAdjustment` entries with a mandatory `reason_code`. Direct quantity overwrites are not permitted.
6. All adjustments are append-only; history is never deleted.

## 6. AMC — Approved [D-018]
1. Owner creates a contract linked to a customer and optionally an RO unit. Required fields: `start_date`, `end_date`, `total_visits_allowed`.
2. The system checks contract status (`ACTIVE`, `EXPIRED`, `CANCELLED`) on any read or action involving the contract.
3. When the owner explicitly marks a service job `amc_covered = true`, the backend verifies: (a) contract is `ACTIVE`; (b) `visits_used < total_visits_allowed`. If either check fails, the request is rejected.
4. If both checks pass, `visits_used` is incremented and `amc_contract_id` is set on the job in a single transaction.
5. More complex rules (grace periods, renewal, breakdown vs. routine visit distinction, automated notifications) are **deferred** and require explicit approval before implementation.

## 7. Invoices (service receipts) and payments — Approved [D-019, D-020, D-021]
1. Owner creates a service receipt from a completed job or independently.
2. The receipt contains line items (description, quantity, unit rate in paise, line total in paise) and an optional flat tax amount in paise. The backend calculates all totals from line items; the client does not supply pre-calculated totals.
3. All monetary amounts are stored as integer paise (BIGINT). No floating-point math.
4. A sequential receipt number is generated from `Business.invoice_sequence` at creation and is immutable thereafter.
5. One receipt may have multiple `Payment` records (partial payments). The receipt `status` is automatically computed: `UNPAID` / `PARTIALLY_PAID` / `PAID`.
6. Payment records are immutable after creation. Corrections and refunds are entered as new negative-amount `Payment` records that must reference the original `Payment.id`.
7. **V1 billing is service receipts only — not statutory GST invoices.** The schema is designed to be extensible for GST without a breaking migration. Do not claim GST or legal tax compliance.

## 8. Auditability — Approved rules
- **Job status transitions:** Every transition is logged in `JobStatusHistory` with reason, actor, and timestamp. **[D-015]**
- **Job reschedules:** Every reschedule is logged in `JobScheduleHistory` with before/after schedule, reason, actor, and timestamp. **[D-016]**
- **Inventory adjustments:** Every stock change is recorded as an `InventoryAdjustment` entry with reason code and actor. Direct overwrites are never permitted. **[D-017]**
- **Financial records:** Payment records are immutable. Corrections require a new negative-amount entry referencing the original. **[D-021]**
- **General actor tracking:** Any action that changes a sensitive record should record the acting `user_id`. Timestamps use UTC.
- **Still unresolved:** Which additional fields (previous value, change diff) to capture for customer/RO unit updates; how long audit records are retained.
