# Frontend API Mapping — Sterling RO Management
## Verified Backend Contract & Runtime Mapping

This document records the exact mapping between Flutter screens/repositories and backend NestJS REST endpoints, audited and verified against the live NestJS backend and PostgreSQL database.

| Screen / Feature | Backend Route | Method | Request DTO / Payload (Exact Verified Fields) | Response Data (Key Fields) | Auth Required | Role | Runtime Audit Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Health Check** | `/health` | `GET` | None | `{ status: "ok", info: { database: { status: "up" } } }` | No | Any | **PASSED (200)** |
| **Owner Register** | `/auth/register` | `POST` | `RegisterDto` `{ name, email, password, businessName }` | `TokenResponse` `{ accessToken, refreshToken, expiresIn, user }` | No | Any | **PASSED (201)** |
| **Login** | `/auth/login` | `POST` | `LoginDto` `{ email, password }` | `TokenResponse` `{ accessToken, refreshToken, user }` | No | Any | **PASSED (200)** |
| **Token Refresh** | `/auth/refresh` | `POST` | `RefreshTokenDto` `{ refreshToken }` | `TokenResponse` `{ accessToken, refreshToken }` | No | Any | **PASSED (200)** |
| **Logout** | `/auth/logout` | `POST` | `RefreshTokenDto` `{ refreshToken }` | `{ message: "Logged out successfully" }` | No | Any | **PASSED (200)** |
| **Current Profile** | `/auth/me` | `GET` | None | `UserProfile` `{ id, email, name, role, businessId }` | Bearer | Any | **PASSED (200)** |
| **Update Profile** | `/auth/me` | `PATCH` | `UpdateProfileDto` `{ name?, currentPassword?, newPassword? }` | `UserProfile` | Bearer | Any | **PASSED (200)** |
| **Current Business** | `/businesses/current` | `GET` | None | `BusinessDetails` `{ id, name, currency, timezone }` | Bearer | Any | **PASSED (200)** |
| **Update Business** | `/businesses/current` | `PATCH` | `UpdateBusinessDto` `{ name?, phone? }` | `Business` | Bearer | `OWNER` | **PASSED (200)** |
| **List Technicians** | `/technicians` | `GET` | None | `List<Technician>` | Bearer | `OWNER` | **PASSED (200)** |
| **Onboard Tech** | `/technicians` | `POST` | `CreateTechnicianDto` `{ name, email, password, phone? }` | `BusinessMembership` `{ id, role: "TECHNICIAN", status: "ACTIVE" }` | Bearer | `OWNER` | **PASSED (201)** |
| **Technician Detail** | `/technicians/:id` | `GET` | None | `TechnicianDetail` with assigned jobs | Bearer | `OWNER` | **PASSED (200)** |
| **Update Tech Status** | `/technicians/:id` | `PATCH` | `UpdateTechnicianDto` `{ status: "ACTIVE" \| "INACTIVE" }` | `BusinessMembership` | Bearer | `OWNER` | **PASSED (200)** |
| **List Customers** | `/customers` | `GET` | `?search=&isArchived=false&page=&limit=` | `Paginated<Customer>` | Bearer | Any | **PASSED (200)** |
| **Create Customer** | `/customers` | `POST` | `CreateCustomerDto` `{ name, phone, address?, notes? }` *(email/city/pincode forbidden by DTO)* | `Customer` `{ id, name, phone, address, notes, duplicatePhoneWarning }` | Bearer | Any | **PASSED (201)** |
| **Customer Detail** | `/customers/:id` | `GET` | None | `CustomerDetail` with units & service jobs | Bearer | Any | **PASSED (200)** |
| **Update Customer** | `/customers/:id` | `PATCH` | `UpdateCustomerDto` `{ name?, phone?, address?, notes? }` | `Customer` | Bearer | Any | **PASSED (200)** |
| **Archive Customer** | `/customers/:id` | `DELETE`| None | `Customer` `{ isArchived: true }` | Bearer | Any | **PASSED (200)** |
| **List RO Units** | `/ro-units` | `GET` | `?customerId=&isArchived=` | `List<ROUnit>` | Bearer | Any | **PASSED (200)** |
| **Create RO Unit** | `/ro-units` | `POST` | `CreateROUnitDto` `{ customerId, brand, model?, serialNumber?, installationDate?, notes? }` | `ROUnit` `{ id, customerId, brand, serialNumber, ... }` | Bearer | Any | **PASSED (201)** |
| **RO Unit Detail** | `/ro-units/:id` | `GET` | None | `ROUnitDetail` with customer & job history | Bearer | Any | **PASSED (200)** |
| **Update RO Unit** | `/ro-units/:id` | `PATCH` | `UpdateROUnitDto` `{ brand?, model?, serialNumber?, notes? }` | `ROUnit` | Bearer | Any | **PASSED (200)** |
| **Archive RO Unit** | `/ro-units/:id` | `DELETE`| None | `ROUnit` `{ isArchived: true }` | Bearer | Any | **PASSED (200)** |
| **List Jobs** | `/jobs` | `GET` | `?status=&customerId=&technicianId=&page=&limit=` | `Paginated<ServiceJob>` | Bearer | Any | **PASSED (200)** |
| **Create Job** | `/jobs` | `POST` | `CreateJobDto` `{ customerId, roUnitId?, serviceType?, issueDescription, scheduledAt?, assignedTechnicianId?, amcCovered? }` | `ServiceJob` `{ id, status: "SCHEDULED", ... }` | Bearer | Any | **PASSED (201)** |
| **Job Details** | `/jobs/:id` | `GET` | None | `JobDetail` with status history, schedule history & parts used | Bearer | Any | **PASSED (200)** |
| **Update Job Status** | `/jobs/:id/status` | `PATCH` | `UpdateJobStatusDto` `{ status, reason?, completionNotes? }` | `ServiceJob` *(FSM enforced: SCHEDULED -> ASSIGNED -> IN_PROGRESS -> COMPLETED)* | Bearer | Any* | **PASSED (200)** |
| **Reschedule Job** | `/jobs/:id/reschedule` | `PATCH`| `RescheduleJobDto` `{ newScheduledAt, reason }` *(reason mandatory, D-016)* | `ServiceJob` | Bearer | `OWNER` | **PASSED (200)** |
| **Assign Technician** | `/jobs/:id/assign` | `PATCH` | `AssignTechnicianDto` `{ technicianMembershipId }` | `ServiceJob` `{ status: "ASSIGNED", assignedTechnicianId }` | Bearer | `OWNER` | **PASSED (200)** |
| **List Inventory** | `/inventory` | `GET` | `?search=&lowStockOnly=&page=&limit=` | `Paginated<InventoryItem>` | Bearer | Any | **PASSED (200)** |
| **Create Item** | `/inventory` | `POST` | `CreateInventoryItemDto` `{ name, sku?, category?, unit?, reorderThreshold?, initialStock? }` | `InventoryItem` `{ id, name, sku, quantityInStock, ... }` | Bearer | Any | **PASSED (201)** |
| **Item Detail** | `/inventory/:id` | `GET` | None | `InventoryItemDetail` with adjustments and part usages | Bearer | Any | **PASSED (200)** |
| **Update Item** | `/inventory/:id` | `PATCH` | `UpdateInventoryItemDto` `{ name?, sku?, category?, reorderThreshold? }` | `InventoryItem` | Bearer | Any | **PASSED (200)** |
| **Adjust Stock** | `/inventory/:id/adjust`| `POST`| `AdjustStockDto` `{ delta, reasonCode, notes? }` *(reason mandatory, D-017)* | `InventoryAdjustment` | Bearer | Any | **PASSED (201)** |
| **Job Part Usage**| `/inventory/jobs/:jobId/use` | `POST` | `UseJobPartDto` `{ inventoryItemId, quantityUsed }` *(active job required)* | `JobPartUsage` | Bearer | Any | **PASSED (201)** |
| **List AMC Contracts**| `/amc` | `GET` | `?customerId=&status=&page=&limit=` | `Paginated<AMCContract>` | Bearer | Any | **PASSED (200)** |
| **Create AMC** | `/amc` | `POST` | `CreateAMCContractDto` `{ customerId, roUnitId?, startDate, endDate, totalVisitsAllowed, notes? }` | `AMCContract` `{ id, status: "ACTIVE", visitsUsed: 0, ... }` | Bearer | Any | **PASSED (201)** |
| **AMC Detail** | `/amc/:id` | `GET` | None | `AMCContractDetail` with service job history | Bearer | Any | **PASSED (200)** |
| **Update AMC** | `/amc/:id` | `PATCH` | `UpdateAMCContractDto` `{ status?, notes? }` | `AMCContract` | Bearer | Any | **PASSED (200)** |
| **List Invoices** | `/invoices` | `GET` | `?status=&customerId=&page=&limit=` | `Paginated<Invoice>` | Bearer | Any | **PASSED (200)** |
| **Create Invoice** | `/invoices` | `POST` | `CreateInvoiceDto` `{ customerId, serviceJobId?, taxAmountPaise?, lineItems: [{ description, quantity, unitRatePaise }] }` | `Invoice` `{ id, receiptNumber: "REC-XXXX-00001", totalPaise, status: "UNPAID" }` | Bearer | Any | **PASSED (201)** |
| **Invoice Detail** | `/invoices/:id` | `GET` | None | `InvoiceDetail` with lineItems and payments | Bearer | Any | **PASSED (200)** |
| **Record Payment** | `/invoices/:id/payments`| `POST`| `RecordPaymentDto` `{ amountPaise, method, referenceNumber?, notes? }` | `{ payment, invoice: { id, receiptNumber, totalPaise, paidAmountPaise, status } }` | Bearer | Any | **PASSED (201)** |
| **List Payments** | `/invoices/:id/payments`| `GET` | None | `List<Payment>` | Bearer | Any | **PASSED (200)** |
| **Reports Summary** | `/reports/summary` | `GET` | None | `BusinessSummary` `{ overview, jobs, financial, inventory, amc }` | Bearer | Any | **PASSED (200)** |
| **List Reminders** | `/reminders` | `GET` | `?status=` | `List<Reminder>` | Bearer | Any | **PASSED (200)** |
| **Create Reminder** | `/reminders` | `POST` | `CreateReminderDto` `{ customerId?, serviceJobId?, title, description?, dueDate }` | `Reminder` `{ id, title, dueDate, status: "PENDING" }` | Bearer | Any | **PASSED (201)** |
| **Reminder Detail** | `/reminders/:id` | `GET` | None | `Reminder` | Bearer | Any | **PASSED (200)** |
| **Update Reminder** | `/reminders/:id` | `PATCH` | `UpdateReminderDto` `{ status: "COMPLETED" \| "DISMISSED", description? }` | `Reminder` | Bearer | Any | **PASSED (200)** |
