# Sterling RO Management - Complete Frontend UI Inventory (M8)

**Total Screens Audited:** 29  
**Total Interactive Elements Numbered:** 170  

### S01 — Splash Screen (`/splash`)
*File:* `mobile/lib/features/auth/presentation/splash_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S01-E01** | Lifecycle Timer | Auth Check (1.2s delay) | Inspects auth token, routes to /dashboard or /login | None |

### S02 — Login Screen (`/login`)
*File:* `mobile/lib/features/auth/presentation/login_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S02-E01** | TextField | Email / Phone Input | Accepts user credentials | None |
| **S02-E02** | TextField | Password Input (obscureText toggle) | Accepts user password | None |
| **S02-E03** | IconButton | Password visibility toggle | Toggles obscureText | None |
| **S02-E04** | Button | Sign In Button | Submits credentials to /auth/login | None |
| **S02-E05** | LinkButton | Register Business Link | Navigates to /register | None |

### S03 — Register Screen (`/register`)
*File:* `mobile/lib/features/auth/presentation/register_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S03-E01** | TextField | Business Name | Enters business organization name | None |
| **S03-E02** | TextField | Owner Full Name | Enters full name | None |
| **S03-E03** | TextField | Mobile Number | Enters 10-digit phone | None |
| **S03-E04** | TextField | Email Address | Enters valid email | None |
| **S03-E05** | TextField | Password | Enters secure password | None |
| **S03-E06** | IconButton | Password visibility toggle | Toggles obscureText | None |
| **S03-E07** | Button | Register Business Button | Submits registration to /auth/register | None |
| **S03-E08** | LinkButton | Back to Login Link | Navigates to /login | None |

### S04 — App Shell (Bottom Navigation) (`IndexedStack (5 tabs)`)
*File:* `mobile/lib/features/shell/presentation/app_shell.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S04-E01** | BottomNavItem | Dashboard Tab | Switches to tab 0 | None |
| **S04-E02** | BottomNavItem | Jobs Tab | Switches to tab 1 | None |
| **S04-E03** | BottomNavItem | Customers Tab | Switches to tab 2 | None |
| **S04-E04** | BottomNavItem | Inventory Tab | Switches to tab 3 | None |
| **S04-E05** | BottomNavItem | More Menu Tab | Switches to tab 4 | None |

### S05 — Owner Dashboard Screen (`/dashboard`)
*File:* `mobile/lib/features/dashboard/presentation/owner_dashboard_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S05-E01** | PullToRefresh | Dashboard Pull to Refresh | Refreshes metrics & recent jobs | None |
| **S05-E02** | QuickActionCard | + New Job | Navigates to /jobs/create | None |
| **S05-E03** | QuickActionCard | + New Customer | Navigates to /customers/create | None |
| **S05-E04** | QuickActionCard | + Create Invoice | Navigates to /invoices/create | None |
| **S05-E05** | MetricCard | Total Customers | Navigates to /customers | None |
| **S05-E06** | MetricCard | Pending / Open Jobs | Navigates to /jobs | None |
| **S05-E07** | MetricCard | Active AMCs | Navigates to /amc | None |
| **S05-E08** | MetricCard | Low Stock Items | Navigates to /inventory | None |
| **S05-E09** | ListTile | Recent Job Cards | Taps to open /jobs/:id | None |

### S06 — Technician Dashboard Screen (`/dashboard`)
*File:* `mobile/lib/features/dashboard/presentation/technician_dashboard_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S06-E01** | PullToRefresh | Tech Dashboard Refresh | Refreshes technician assigned jobs | None |
| **S06-E02** | FilterChip | Today / Upcoming Jobs Filter | Filters job list | None |
| **S06-E03** | ListTile | Assigned Job Card | Taps to open /jobs/:id | None |
| **S06-E04** | Button | View All Jobs | Navigates to /jobs | None |
| **S06-E05** | Button | Inventory Check | Navigates to /inventory | None |

### S07 — Job List Screen (`/jobs`)
*File:* `mobile/lib/features/jobs/presentation/job_list_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S07-E01** | TextField | Search Jobs | Filters jobs by customer, unit, or description | None |
| **S07-E02** | FilterBar | Status Filters (All, Scheduled, In Progress, Completed) | Filters jobs by status enum | None |
| **S07-E03** | IconButton | Schedule Calendar Button | Navigates to /jobs/calendar | None |
| **S07-E04** | FAB | Create Job Button | Navigates to /jobs/create | None |
| **S07-E05** | PullToRefresh | Job List Refresh | Refreshes job list | None |
| **S07-E06** | ListTile | Job Card Tap | Navigates to /jobs/:id | None |

### S08 — Create Job Screen (`/jobs/create`)
*File:* `mobile/lib/features/jobs/presentation/create_job_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S08-E01** | Dropdown | Select Customer | Selects customer from list | None |
| **S08-E02** | Dropdown | Select RO Unit | Selects RO unit belonging to customer | None |
| **S08-E03** | Dropdown | Job Type | Selects SERVICE, REPAIR, INSTALLATION, FILTER_REPLACEMENT | None |
| **S08-E04** | Dropdown | Priority | Selects LOW, MEDIUM, HIGH, URGENT | None |
| **S08-E05** | DatePicker | Schedule Date Picker | Picks appointment date | None |
| **S08-E06** | TimePicker | Schedule Time Picker | Picks appointment time | None |
| **S08-E07** | TextField | Description / Problem Notes | Enters job notes | None |
| **S08-E08** | Checkbox | AMC Covered Toggle | Marks whether job consumes AMC visit | None |
| **S08-E09** | Button | Submit Create Job | Calls POST /jobs | None |

### S09 — Job Detail Screen (`/jobs/:id`)
*File:* `mobile/lib/features/jobs/presentation/job_detail_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S09-E01** | IconButton | Back Button | Returns to previous screen | None |
| **S09-E02** | IconButton | Reschedule Action | Opens RescheduleDialog | None |
| **S09-E03** | IconButton | Cancel Job Action | Opens TransitionReasonDialog for cancellation | None |
| **S09-E04** | IconButton | Call Customer | Launches tel: intent | `tel` |
| **S09-E05** | IconButton | Open Map Navigation | Launches maps: intent | `maps` |
| **S09-E06** | Button | Assign Technician Button | Opens AssignTechnicianDialog | None |
| **S09-E07** | Button | Start Job (IN_PROGRESS) | Calls PATCH /jobs/:id/status | None |
| **S09-E08** | Button | Add Part Used Button | Opens AddJobPartDialog | None |
| **S09-E09** | Button | Complete Job (COMPLETED) | Calls PATCH /jobs/:id/status | None |
| **S09-E10** | Button | Create Invoice for Job | Navigates to /invoices/create?serviceJobId=:id | None |

### S10 — Schedule Calendar Screen (`/jobs/calendar`)
*File:* `mobile/lib/features/jobs/presentation/schedule_calendar_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S10-E01** | IconButton | Back Button | Returns to /jobs | None |
| **S10-E02** | CalendarView | Date Selector Day Grid | Selects active day | None |
| **S10-E03** | ListTile | Calendar Scheduled Job Card | Navigates to /jobs/:id | None |

### S11 — Customer List Screen (`/customers`)
*File:* `mobile/lib/features/customers/presentation/customer_list_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S11-E01** | TextField | Search Customers | Filters customers by name or 10-digit mobile | None |
| **S11-E02** | IconButton | Clear Search | Clears search query | None |
| **S11-E03** | IconButton | Refresh Customers | Refreshes customer list | None |
| **S11-E04** | FAB | Add Customer Button | Navigates to /customers/create | None |
| **S11-E05** | ListTile | Customer Card Tap | Navigates to /customers/:id | None |
| **S11-E06** | IconButton | Call Customer Quick Button | Launches tel: intent | `tel` |

### S12 — Add/Edit Customer Screen (`/customers/create, /customers/:id/edit`)
*File:* `mobile/lib/features/customers/presentation/add_edit_customer_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S12-E01** | IconButton | Back Button | Returns to customers list | None |
| **S12-E02** | TextField | Customer Name | Enters customer name | None |
| **S12-E03** | TextField | 10-Digit Mobile | Enters phone number | None |
| **S12-E04** | TextField | Street Address | Enters address | None |
| **S12-E05** | TextField | Notes | Enters service preferences | None |
| **S12-E06** | Button | Save Customer Button | Calls POST or PATCH /customers | None |

### S13 — Customer Detail Screen (`/customers/:id`)
*File:* `mobile/lib/features/customers/presentation/customer_detail_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S13-E01** | IconButton | Back Button | Returns to /customers | None |
| **S13-E02** | IconButton | Edit Customer Button | Navigates to /customers/:id/edit | None |
| **S13-E03** | IconButton | Archive Customer Button | Opens ConfirmationDialog, calls DELETE /customers/:id | None |
| **S13-E04** | Button | Call Customer | Launches tel: intent | `tel` |
| **S13-E05** | Button | + Schedule Job | Navigates to /jobs/create?customerId=:id | None |
| **S13-E06** | Button | + Add RO Unit | Navigates to /ro-units/create?customerId=:id | None |
| **S13-E07** | ListTile | Installed RO Unit Card | Navigates to /ro-units/:id | None |

### S14 — RO Unit Detail Screen (`/ro-units/:id`)
*File:* `mobile/lib/features/ro_units/presentation/ro_unit_detail_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S14-E01** | IconButton | Back Button | Returns to customer/unit list | None |
| **S14-E02** | IconButton | Edit RO Unit | Navigates to /ro-units/:id/edit | None |
| **S14-E03** | IconButton | Archive Unit | Opens ConfirmationDialog, calls DELETE /ro-units/:id | None |
| **S14-E04** | Button | + Schedule Job for Unit | Navigates to /jobs/create?roUnitId=:id | None |
| **S14-E05** | Button | + New AMC for Unit | Navigates to /amc/create?roUnitId=:id | None |
| **S14-E06** | ListTile | Service History Item | Taps to view past job | None |

### S15 — Add/Edit RO Unit Screen (`/ro-units/create, /ro-units/:id/edit`)
*File:* `mobile/lib/features/ro_units/presentation/add_edit_ro_unit_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S15-E01** | IconButton | Back Button | Returns to RO unit detail | None |
| **S15-E02** | TextField | Brand Name | Enters RO brand | None |
| **S15-E03** | TextField | Model Name | Enters RO model | None |
| **S15-E04** | TextField | Serial Number | Enters unique serial | None |
| **S15-E05** | DatePicker | Installation Date | Picks installation date | None |
| **S15-E06** | TextField | Unit Location Notes | Enters location notes | None |
| **S15-E07** | Button | Save RO Unit | Calls POST or PATCH /ro-units | None |

### S16 — Inventory List Screen (`/inventory`)
*File:* `mobile/lib/features/inventory/presentation/inventory_list_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S16-E01** | TextField | Search Inventory | Filters items by name or SKU | None |
| **S16-E02** | IconButton | Refresh Inventory | Refreshes inventory list | None |
| **S16-E03** | FAB | Add Inventory Item | Navigates to /inventory/create | None |
| **S16-E04** | ListTile | Inventory Item Card | Expands item or shows stock | None |
| **S16-E05** | Button | Adjust Stock Button | Opens AdjustStockDialog (calls POST /inventory/:id/adjust) | None |

### S17 — Add Inventory Item Screen (`/inventory/create`)
*File:* `mobile/lib/features/inventory/presentation/add_item_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S17-E01** | IconButton | Back Button | Returns to inventory list | None |
| **S17-E02** | TextField | Item Name | Enters inventory item name | None |
| **S17-E03** | TextField | SKU / Part Number | Enters SKU | None |
| **S17-E04** | TextField | Category | Enters category | None |
| **S17-E05** | TextField | Unit (e.g. piece, meter) | Enters unit | None |
| **S17-E06** | TextField | Initial Stock | Enters integer stock quantity | None |
| **S17-E07** | TextField | Reorder Threshold | Enters low-stock alert threshold | None |
| **S17-E08** | Button | Save Inventory Item | Calls POST /inventory | None |

### S18 — More Menu Screen (`/more`)
*File:* `mobile/lib/features/shell/presentation/more_menu_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S18-E01** | ListTile | AMC Contracts | Navigates to /amc | None |
| **S18-E02** | ListTile | Invoices & Billing | Navigates to /invoices | None |
| **S18-E03** | ListTile | Reminders & Follow-ups | Navigates to /reminders | None |
| **S18-E04** | ListTile | Technicians Management | Navigates to /technicians (Owner only) | None |
| **S18-E05** | ListTile | Job Schedule Calendar | Navigates to /jobs/calendar | None |
| **S18-E06** | ListTile | Settings & System Config | Navigates to /settings | None |
| **S18-E07** | Button | Logout Button | Clears tokens and navigates to /login | None |

### S19 — Technician List Screen (`/technicians`)
*File:* `mobile/lib/features/technicians/presentation/technician_list_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S19-E01** | IconButton | Back Button | Returns to More menu | None |
| **S19-E02** | FAB | Add Technician Button | Navigates to /technicians/create | None |
| **S19-E03** | ListTile | Technician Card | Shows technician phone & status | None |
| **S19-E04** | IconButton | Call Technician | Launches tel: intent | `tel` |

### S20 — Add Technician Screen (`/technicians/create`)
*File:* `mobile/lib/features/technicians/presentation/add_technician_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S20-E01** | IconButton | Back Button | Returns to technicians list | None |
| **S20-E02** | TextField | Technician Full Name | Enters tech name | None |
| **S20-E03** | TextField | 10-Digit Mobile | Enters tech phone | None |
| **S20-E04** | TextField | Email Address | Enters tech login email | None |
| **S20-E05** | TextField | Password | Enters tech initial password | None |
| **S20-E06** | Button | Create Technician Button | Calls POST /technicians | None |

### S21 — AMC List Screen (`/amc`)
*File:* `mobile/lib/features/amc/presentation/amc_list_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S21-E01** | IconButton | Back Button | Returns to More menu | None |
| **S21-E02** | FilterBar | AMC Status Filters (All, Active, Expiring, Expired) | Filters contracts | None |
| **S21-E03** | FAB | Create AMC Button | Navigates to /amc/create | None |
| **S21-E04** | ListTile | AMC Contract Card | Navigates to /amc/:id | None |

### S22 — Create AMC Screen (`/amc/create`)
*File:* `mobile/lib/features/amc/presentation/create_amc_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S22-E01** | IconButton | Back Button | Returns to AMC list | None |
| **S22-E02** | Dropdown | Select Customer | Selects customer | None |
| **S22-E03** | Dropdown | Select RO Unit | Selects RO unit | None |
| **S22-E04** | DatePicker | Start Date | Picks contract start | None |
| **S22-E05** | DatePicker | End Date | Picks contract end | None |
| **S22-E06** | TextField | Max Service Visits | Enters integer visit allowance | None |
| **S22-E07** | TextField | Contract Price (INR) | Enters amount | None |
| **S22-E08** | Button | Create AMC Contract | Calls POST /amc | None |

### S23 — AMC Detail Screen (`/amc/:id`)
*File:* `mobile/lib/features/amc/presentation/amc_detail_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S23-E01** | IconButton | Back Button | Returns to AMC list | None |
| **S23-E02** | Button | + Schedule Visit for AMC | Navigates to /jobs/create?amcContractId=:id | None |
| **S23-E03** | ListTile | Visit History Log | Displays consumed visits | None |

### S24 — Invoice List Screen (`/invoices`)
*File:* `mobile/lib/features/billing/presentation/invoice_list_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S24-E01** | IconButton | Back Button | Returns to More menu | None |
| **S24-E02** | FilterBar | Invoice Status Filters (All, Paid, Partial, Unpaid) | Filters invoices | None |
| **S24-E03** | FAB | Create Invoice Button | Navigates to /invoices/create | None |
| **S24-E04** | ListTile | Invoice Card | Navigates to /invoices/:id | None |

### S25 — Create Invoice Screen (`/invoices/create`)
*File:* `mobile/lib/features/billing/presentation/create_invoice_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S25-E01** | IconButton | Back Button | Returns to invoices list | None |
| **S25-E02** | Dropdown | Select Customer | Selects customer | None |
| **S25-E03** | Dropdown | Link to Service Job | Optionally links to completed job | None |
| **S25-E04** | Button | + Add Line Item | Adds dynamic item line | None |
| **S25-E05** | TextField | Item Description | Enters part/service line item | None |
| **S25-E06** | TextField | Quantity | Enters integer quantity | None |
| **S25-E07** | TextField | Unit Price (Paise/INR) | Enters price | None |
| **S25-E08** | TextField | Discount / Tax Percentage | Calculates net amount | None |
| **S25-E09** | Button | Create Invoice Button | Calls POST /billing/invoices | None |

### S26 — Invoice Detail Screen (`/invoices/:id`)
*File:* `mobile/lib/features/billing/presentation/invoice_detail_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S26-E01** | IconButton | Back Button | Returns to invoices list | None |
| **S26-E02** | Button | Record Payment Button | Opens Record Payment Dialog (calls POST /billing/invoices/:id/payments) | None |
| **S26-E03** | Button | Generate & View PDF | Calls printing/pdf viewer | `pdf` |
| **S26-E04** | Button | Share PDF Receipt | Launches native share sheet | `share` |

### S27 — Reminders List Screen (`/reminders`)
*File:* `mobile/lib/features/reminders/presentation/reminders_list_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S27-E01** | IconButton | Back Button | Returns to More menu | None |
| **S27-E02** | FilterBar | Reminder Status Filters (All, Overdue, Today, Upcoming) | Filters reminders | None |
| **S27-E03** | FAB | Create Reminder Button | Navigates to /reminders/create | None |
| **S27-E04** | ListTile | Reminder Card | Taps to view or mark status | None |
| **S27-E05** | IconButton | Mark Complete | Updates reminder status | None |

### S28 — Create Reminder Screen (`/reminders/new, /reminders/create`)
*File:* `mobile/lib/features/reminders/presentation/create_reminder_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S28-E01** | IconButton | Back Button | Returns to reminders list | None |
| **S28-E02** | Dropdown | Select Customer | Selects customer for reminder | None |
| **S28-E03** | DatePicker | Due Date Picker | Picks reminder date | None |
| **S28-E04** | TextField | Reminder Notes | Enters reminder message | None |
| **S28-E05** | Button | Save Reminder Button | Calls POST /reminders | None |

### S29 — Settings Screen (`/settings`)
*File:* `mobile/lib/features/settings/presentation/settings_screen.dart`

| Element ID | Type | Label / Control | Triggered Action | Outbound Intent |
| :--- | :--- | :--- | :--- | :--- |
| **S29-E01** | IconButton | Back Button | Returns to More menu | None |
| **S29-E02** | Dropdown/Radio | Language Switcher (English / Gujarati) | Switches locale | None |
| **S29-E03** | TextField | Backend API Base URL | Updates and persists custom API URL | None |
| **S29-E04** | Button | Test Connection Button | Pings /health endpoint | None |
| **S29-E05** | Button | Logout | Clears session storage and logs out | None |

