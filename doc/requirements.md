# Product Requirements and MVP Boundary

## Status labels
- **Baseline:** A product/architecture principle currently agreed.
- **Candidate:** A reasonable MVP feature that still needs a scope decision.
- **TBD:** A business rule is unresolved and must not be invented by the coding agent.

## 1. Baseline requirements
- The product serves independent RO servicing businesses in India.
- The primary client is an Android mobile app.
- The app communicates with one backend API.
- The backend uses PostgreSQL through Prisma.
- Multiple businesses share the application, but their data must be isolated.
- The development target is ₹0 spend.
- Future web clients should be able to reuse the same API.
- The system should be built as a modular monolith, not microservices.

## 2. Candidate MVP features

### 2.1 Business account and access
- Owner can create or access a business workspace.
- Every business-owned record is associated with a business/tenant.
- Authentication method and account verification policy are **TBD**.
- Password reset, account recovery, and account deletion rules are **TBD**.

### 2.2 Customer management
- Create, view, update, search, and archive customer records.
- Store the minimum contact information needed for service operations.
- Avoid collecting unnecessary personal information.
- Exact required fields and duplicate-customer rules are **TBD**.

### 2.3 RO unit management
- Link one or more RO units to a customer.
- Store useful identifying details such as brand/model, installation date, serial number, and notes where available.
- Exact required fields and uniqueness rules are **TBD**.

### 2.4 Service jobs
- Create a job linked to a customer and, where applicable, an RO unit.
- Record issue/request, service type, schedule, status, assigned technician, notes, and parts used as approved.
- Job lifecycle and transition permissions must be defined before implementation.
- Appointment time, late arrival, cancellation, rescheduling, and no-show policies are **TBD**.

### 2.5 Technician and staff management
- Owner may need to invite technicians later.
- Whether technicians are included in the MVP, and what they can see or change, are **TBD**.
- Staff must belong to a business and must not cross tenant boundaries.

### 2.6 Inventory
- Track parts and stock quantities if inventory is included in the MVP.
- Decide whether stock is business-wide or location-specific.
- Define how parts used on jobs affect stock and how corrections are audited.

### 2.7 AMC (Annual Maintenance Contract)
- Track AMC plans/coverage and expiry dates if included in the MVP.
- Define included visits, renewal, reminders, and what happens when an AMC expires.

### 2.8 Invoices and payments
- Record invoice totals and payment status if included in the MVP.
- Decide whether the first version creates simple receipts/invoices or tax-compliant GST invoices.
- GST treatment, invoice numbering, credit notes, refunds, and legal retention require confirmation before implementation.
- Do not claim legal or tax compliance without explicit requirements and validation.

### 2.9 Reminders and communication
- Initial operations can use manual calls/messages.
- Do not add paid SMS, WhatsApp Business API, email delivery, or notification services without approval.
- In-app/local reminders may be considered, but delivery behavior must be defined.

### 2.10 Search and reports
- Basic search/filtering should support day-to-day customer and job management.
- CSV export and richer reports are candidates, not confirmed requirements.
- If Android-only reporting is awkward, propose a minimal alternative rather than silently building a web dashboard.

## 3. MVP cut-line recommendation
To avoid over-engineering, implement one thin, end-to-end vertical slice first:
1. Owner access and business workspace.
2. Customer create/list/detail/edit.
3. RO unit linked to customer.
4. Service job create/list/detail/status update.
5. Tenant-isolation and automated tests for the above.
6. Basic operational error handling.

Only after that slice works should optional inventory, AMC, invoices, advanced reminders, and reports be added according to user-approved priority.

This sequence is a recommendation, not permission to implement.

## 4. Acceptance criteria for every feature
A feature is not complete merely because its screen exists. It should have:
- Defined user story and business rules.
- Loading, empty, success, and failure states.
- Input validation.
- Backend authorization and tenant scoping.
- Automated tests for important behavior.
- Clear handling of network failure.
- Documentation updated to reflect actual behavior.
