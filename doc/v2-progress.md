# V2 execution record

S0 · improvement/sterling-v2 from c3fe61c. Six pre-existing untracked files preserved.

|ID|Priority|Affected files or area|Verification|Status|Notes|
|---|---|---|---|---|---|
|R-PERM-1|P0|roles.guard.ts and jobs.service.ts|PostgreSQL workflow and inspection|Implemented|See S1 evidence, partial verification|
|R-PERM-2|P0|PERM|HTTP and PostgreSQL|Deferred|S0 baseline · Flutter hides what a role cannot use. Deactivating a technician i…|
|R-PERM-3|P1|roles.guard.ts and jobs.service.ts|PostgreSQL workflow and inspection|Implemented|See S1 evidence, partial verification|
|R-DATA-1|P0|DATA|HTTP and PostgreSQL|Deferred|S0 baseline · Every table carries `businessId` and every query filters by it.…|
|R-DATA-2|P0|prisma/migrations/202612200001_v2|PostgreSQL workflow and inspection|Implemented|See S1 evidence, partial verification|
|R-DATA-3|P0|customers, ro-units, Flutter forms|S3 tests|Implemented|Partial, see S3|
|R-DATA-4|P0|customers, ro-units, Flutter forms|S3 tests|Implemented|Partial, see S3|
|R-DATA-5|P0|DATA|HTTP and PostgreSQL|Deferred|S0 baseline · Legacy-friendly: photos, GPS, installation date, model, color and…|
|R-DATA-6|P0|prisma/migrations/202612200001_v2|PostgreSQL workflow and inspection|Implemented|See S1 evidence, partial verification|
|R-DATA-7|P0|DATA|HTTP and PostgreSQL|Deferred|S0 baseline · Migration tests: apply all migrations to an empty DB, and apply t…|
|R-DATA-8|P0|prisma/migrations/202612200001_v2|PostgreSQL workflow and inspection|Implemented|See S1 evidence, partial verification|
|R-BRAND-1|P0|BRAND|Widget and device|Deferred|S0 baseline · Rename to **STERLING WATER SOLUTIONS** in: Android label, web tit…|
|R-BRAND-2|P0|BRAND|Widget and device|Deferred|S0 baseline · Use the client's logo if one exists in the project. If not, creat…|
|R-DS-1|P0|DS|Widget and device|Deferred|S0 baseline · Create tokens (colors, spacing, radius, typography, elevation) an…|
|R-DS-2|P0|DS|Widget and device|Deferred|S0 baseline · Inventory every screen, dialog, sheet, dropdown and form (expecte…|
|R-DS-3|P0|DS|Widget and device|Deferred|S0 baseline · Fonts support English and Gujarati; bundle only the weights actua…|
|R-NAV-1|P0|app_shell.dart and app_router.dart|OWNER-gu-dashboard.png|Implemented|Indexed branches|
|R-NAV-2|P0|NAV|Widget and device|Deferred|S0 baseline · More (owner): Nearby Customers, Reports, Reminders, AMC, Technici…|
|R-NAV-3|P0|NAV|Widget and device|Deferred|S0 baseline · Technician navigation: Assigned Work, Permitted Customers, Servic…|
|R-NAV-4|P0|app_shell.dart|Flutter tests|Implemented|Physical back pending|
|R-DASH-1|P0|DASH|HTTP and PostgreSQL|Deferred|S0 baseline · Owner Home, in this priority: today's installations, today's serv…|
|R-DASH-2|P0|DASH|HTTP and PostgreSQL|Deferred|S0 baseline · Technician Home: today's and upcoming assigned visits with time, …|
|R-DASH-3|P0|DASH|HTTP and PostgreSQL|Deferred|S0 baseline · One summary endpoint per dashboard that returns counts and short …|
|R-CUST-1|P0|customers, ro-units, Flutter forms|S3 tests|Implemented|Partial, see S3|
|R-CUST-2|P0|customers, ro-units, Flutter forms|S3 tests|Implemented|Partial, see S3|
|R-CUST-3|P0|CUST|HTTP and PostgreSQL|Deferred|S0 baseline · Archive and unarchive customers; an archived filter; archived cus…|
|R-CUST-4|P0|CUST|HTTP and PostgreSQL|Deferred|S0 baseline · Profile overview, one screen with sections (not many nested scree…|
|R-CUST-5|P0|customers, ro-units, Flutter forms|S3 tests|Implemented|Partial, see S3|
|R-CUST-6|P0|CUST|HTTP and PostgreSQL|Deferred|S0 baseline · Legacy support: a customer can exist with no product, no photo, n…|
|R-ADDR-1|P0|ADDR|HTTP and PostgreSQL|Deferred|S0 baseline · Multiple addresses per customer (home, office, shop, other). Mult…|
|R-PROD-1|P0|customers, ro-units, Flutter forms|S3 tests|Implemented|Partial, see S3|
|R-PROD-2|P0|PROD|HTTP and PostgreSQL|Deferred|S0 baseline · Mark a product replaced, inactive or archived; old data stays vis…|
|R-MODEL-1|P0|MODEL|HTTP and PostgreSQL|Deferred|S0 baseline · Owner screen to add, edit, activate/deactivate RO models. Renamin…|
|R-PROD-3|P0|PROD|HTTP and PostgreSQL|Deferred|S0 baseline · In the product detail area, replace the old RO-specific location …|
|R-PHOTO-1|P0|PHOTO|HTTP and PostgreSQL|Deferred|S0 baseline · New installation requires at least one real photo before the job …|
|R-PHOTO-2|P0|PHOTO|HTTP and PostgreSQL|Deferred|S0 baseline · Multiple photos per product: camera, gallery, preview, choose pri…|
|R-PHOTO-3|P0|photos.controller.ts|PostgreSQL workflow and inspection|Implemented|See S1 evidence, partial verification|
|R-PHOTO-4|P0|PHOTO|HTTP and PostgreSQL|Deferred|S0 baseline · Lists use thumbnails only. Full images load on open. No bulk load…|
|R-PHOTO-5|P0|src/backup, test/restore.cjs, v2-recovery.md|PostgreSQL recovery drill|Tested|Partial coverage, see S7|
|R-PHOTO-6|P2|PHOTO|HTTP and PostgreSQL|Deferred|S0 baseline · Before/after service photos are a future extension. Do not add ma…|
|R-GPS-1|P0|GPS|HTTP and PostgreSQL|Deferred|S0 baseline · "Save Current Location" on an address: request foreground permiss…|
|R-GPS-2|P0|GPS|HTTP and PostgreSQL|Deferred|S0 baseline · Handle: GPS off (offer to open location settings), denied, perman…|
|R-GPS-3|P0|GPS|HTTP and PostgreSQL|Deferred|S0 baseline · Authorized users can update a wrong location; keep the previous v…|
|R-GPS-4|P0|GPS|HTTP and PostgreSQL|Deferred|S0 baseline · No background or continuous tracking. No background-location perm…|
|R-GPS-5|P0|GPS|HTTP and PostgreSQL|Deferred|S0 baseline · "Show Location" and "Directions" use D5 URLs; fall back to the br…|
|R-JOB-1|P0|JOB|HTTP and PostgreSQL|Deferred|S0 baseline · Three visit types share one job form engine with type-specific se…|
|R-JOB-2|P0|jobs.service.ts and work_sheet.dart|S4 tests|Implemented|See S4 limitations|
|R-JOB-3|P0|JOB|HTTP and PostgreSQL|Deferred|S0 baseline · All scheduling uses Asia/Kolkata for input and display.…|
|R-JOB-4|P0|jobs.service.ts and work_sheet.dart|S4 tests|Implemented|See S4 limitations|
|R-JOB-5|P0|JOB|HTTP and PostgreSQL|Deferred|S0 baseline · No automatic recurring reminders after jobs. Show "time since las…|
|R-ACT-1|P0|ACT|HTTP and PostgreSQL|Deferred|S0 baseline · Per product category, the owner can add, edit, reorder (drag or m…|
|R-ACT-2|P0|jobs.service.ts and work_sheet.dart|S4 tests|Implemented|See S4 limitations|
|R-COMP-1|P0|jobs.service.ts and work_sheet.dart|S4 tests|Implemented|See S4 limitations|
|R-COMP-2|P0|jobs.service.ts and work_sheet.dart|S4 tests|Implemented|See S4 limitations|
|R-BILL-1|P0|billing and settings|business_test.dart and postgres.cjs|Implemented|Partial, see S5|
|R-BILL-2|P0|billing and settings|business_test.dart and postgres.cjs|Implemented|Partial, see S5|
|R-BILL-3|P0|BILL|HTTP and PostgreSQL|Deferred|S0 baseline · Say "Receipt" or "Cash/Debit Memo" style wording only. No claim o…|
|R-BILL-4|P0|BILL|HTTP and PostgreSQL|Deferred|S0 baseline · Unique, sequential, per-business receipt numbers (D8). Duplicate …|
|R-BILL-5|P0|BILL|HTTP and PostgreSQL|Deferred|S0 baseline · Historical invoice amounts never change silently. Corrections are…|
|R-LEDGER-1|P0|billing.service.ts|PostgreSQL workflow and inspection|Implemented|See S1 evidence, partial verification|
|R-LEDGER-2|P0|billing.service.ts|PostgreSQL workflow and inspection|Implemented|See S1 evidence, partial verification|
|R-LEDGER-3|P0|LEDGER|HTTP and PostgreSQL|Deferred|S0 baseline · Audit trail: who, when, before/after for payments, refunds, disco…|
|R-QR-1|P0|billing and settings|business_test.dart and postgres.cjs|Implemented|Partial, see S5|
|R-QR-2|P0|billing and settings|business_test.dart and postgres.cjs|Implemented|Partial, see S5|
|R-QR-3|P0|billing and settings|business_test.dart and postgres.cjs|Implemented|Partial, see S5|
|R-QR-4|P0|QR|HTTP and PostgreSQL|Deferred|S0 baseline · Review QR opens the configured review URL, with a short request f…|
|R-WA-1|P0|WA|HTTP and PostgreSQL|Deferred|S0 baseline · Flow: create bill → preview PDF → "Share on WhatsApp" → system sh…|
|R-WA-2|P0|WA|HTTP and PostgreSQL|Deferred|S0 baseline · Use `share_plus` with the file. A text-only fallback may use `htt…|
|R-AMC-1|P1|AMC|HTTP and PostgreSQL|Deferred|S0 baseline · Keep: customer and product selection, contract value, start/end d…|
|R-AMC-2|P0|AMC|HTTP and PostgreSQL|Deferred|S0 baseline · A visit is consumed only when a covered job is successfully COMPL…|
|R-REM-1|P1|REM|HTTP and PostgreSQL|Deferred|S0 baseline · Manual reminders only: service, filter replacement, AMC renewal, …|
|R-NEAR-1|P1|reports.service.ts, field_reports.dart|postgres.cjs|Implemented|Partial verification, see S6|
|R-NEAR-2|P1|reports.service.ts, field_reports.dart|postgres.cjs|Implemented|Partial verification, see S6|
|R-NEAR-3|P1|reports.service.ts, field_reports.dart|postgres.cjs|Implemented|Partial verification, see S6|
|R-NEAR-4|P1|reports.service.ts, field_reports.dart|postgres.cjs|Implemented|Partial verification, see S6|
|R-NEAR-5|P1|reports.service.ts, field_reports.dart|postgres.cjs|Implemented|Partial verification, see S6|
|R-NEAR-6|P1|reports.service.ts, field_reports.dart|postgres.cjs|Implemented|Partial verification, see S6|
|R-NEAR-7|P1|reports.service.ts, field_reports.dart|postgres.cjs|Implemented|Partial verification, see S6|
|R-NEAR-8|P1|reports.service.ts, field_reports.dart|postgres.cjs|Implemented|Partial verification, see S6|
|R-REP-1|P0|reports.service.ts, field_reports.dart|postgres.cjs|Implemented|Partial verification, see S6|
|R-REP-2|P1|REP|HTTP and PostgreSQL|Deferred|S0 baseline · Product: RO installations, popular RO models (horizontal bars), p…|
|R-REP-3|P1|REP|HTTP and PostgreSQL|Deferred|S0 baseline · Service: scheduled, completed, pending, cancelled, repeat visits,…|
|R-REP-4|P1|REP|HTTP and PostgreSQL|Deferred|S0 baseline · Customers: new vs returning, acquisition sources, area-wise count…|
|R-REP-5|P1|REP|HTTP and PostgreSQL|Deferred|S0 baseline · Charts: line for trends, bars for monthly comparison, horizontal …|
|R-REP-6|P1|REP|HTTP and PostgreSQL|Deferred|S0 baseline · Tests: seeded dataset with known totals; every report number is a…|
|R-BAK-1|P0|src/backup, test/restore.cjs, v2-recovery.md|PostgreSQL recovery drill|Implemented|Partial coverage, see S7|
|R-BAK-2|P0|src/backup, test/restore.cjs, v2-recovery.md|PostgreSQL recovery drill|Implemented|Partial coverage, see S7|
|R-BAK-3|P0|src/backup, test/restore.cjs, v2-recovery.md|PostgreSQL recovery drill|Tested|Partial coverage, see S7|
|R-BAK-4|P0|src/backup, test/restore.cjs, v2-recovery.md|PostgreSQL recovery drill|Implemented|Partial coverage, see S7|
|R-BAK-5|P0|src/backup, test/restore.cjs, v2-recovery.md|PostgreSQL recovery drill|Implemented|Partial coverage, see S7|
|R-BAK-6|P1|BAK|HTTP and PostgreSQL|Deferred|S0 baseline · Google Drive upload for a personal Google account: OAuth with min…|
|R-BAK-7|P0|src/backup, test/restore.cjs, v2-recovery.md|PostgreSQL recovery drill|Implemented|Partial coverage, see S7|
|R-BAK-8|P0|src/backup, test/restore.cjs, v2-recovery.md|PostgreSQL recovery drill|Implemented|Partial coverage, see S7|
|R-L10N-1|P0|L10N|Widget and device|Deferred|S0 baseline · Everything user-facing is localized: titles, navigation, buttons,…|
|R-L10N-2|P0|L10N|Widget and device|Deferred|S0 baseline · Natural Gujarati for local business users; keep familiar technica…|
|R-L10N-3|P0|L10N|Widget and device|Deferred|S0 baseline · Runtime language switching without restart; choice persists; corr…|
|R-L10N-4|P0|L10N|Widget and device|Deferred|S0 baseline · A test fails the build if a key exists in English but not in Guja…|
|R-L10N-5|P0|L10N|Widget and device|Deferred|S0 baseline · Gujarati verified in PDF (see D7).…|
|R-PERF-1|P0|test/postgres.cjs|100 calls per endpoint|Tested|API portion only|
|R-PERF-2|P0|api_client.dart|isolated_api_test.dart|Tested|Identical pending GET and fresh subsequent request|
|R-PERF-3|P0|PERF|Benchmark|Deferred|S0 baseline · Backend: query review with `EXPLAIN ANALYZE` on the hot paths, N+…|
|R-SIZE-1|P1|SIZE|Benchmark|Deferred|S0 baseline · Measure the real baseline for: universal release APK, arm64 relea…|
|R-SIZE-2|P1|SIZE|Benchmark|Deferred|S0 baseline · Apply: remove unused packages, assets and code (including invento…|

## UI baseline

|File|Action callbacks|Status|
|---|---|---|
|confirmation_dialog.dart|2|Deferred|
|amc_detail_screen.dart|2|Deferred|
|amc_list_screen.dart|3|Deferred|
|create_amc_screen.dart|6|Deferred|
|login_screen.dart|8|Deferred|
|register_screen.dart|3|Deferred|
|splash_screen.dart|0|Deferred|
|create_invoice_screen.dart|4|Deferred|
|invoice_detail_screen.dart|3|Deferred|
|invoice_list_screen.dart|3|Deferred|
|record_payment_dialog.dart|6|Deferred|
|add_edit_customer_screen.dart|1|Deferred|
|customer_detail_screen.dart|13|Deferred|
|customer_list_screen.dart|7|Deferred|
|dashboard_screen.dart|0|Deferred|
|owner_dashboard_screen.dart|11|Deferred|
|technician_dashboard_screen.dart|5|Deferred|
|add_item_screen.dart|1|Deferred|
|inventory_list_screen.dart|7|Deferred|
|adjust_stock_dialog.dart|5|Deferred|
|create_job_screen.dart|7|Deferred|
|job_detail_screen.dart|16|Deferred|
|job_list_screen.dart|5|Deferred|
|schedule_calendar_screen.dart|1|Deferred|
|add_job_part_dialog.dart|5|Deferred|
|assign_technician_dialog.dart|3|Deferred|
|reschedule_dialog.dart|4|Deferred|
|transition_reason_dialog.dart|2|Deferred|
|create_reminder_screen.dart|4|Deferred|
|reminders_list_screen.dart|6|Deferred|
|add_edit_ro_unit_screen.dart|3|Deferred|
|ro_unit_detail_screen.dart|3|Deferred|
|settings_screen.dart|4|Deferred|
|app_shell.dart|2|Deferred|
|more_menu_screen.dart|7|Deferred|
|add_technician_screen.dart|1|Deferred|
|technician_list_screen.dart|4|Deferred|

Routes in app_router.dart · /splash, /login, /register, /dashboard, /jobs, /customers, /inventory, /more, /jobs/create, /jobs/calendar, /jobs/:id, /customers/create, /customers/:id, /customers/:id/edit, /inventory/create, /ro-units/create, /ro-units/:id, /ro-units/:id/edit, /technicians, /technicians/create, /amc, /amc/create, /amc/:id, /invoices, /invoices/create, /invoices/:id, /reminders, /reminders/new, /reminders/create, /settings

## API baseline
- amc Post  · owner
- amc Get  · owner
- amc Get ':id' · owner
- amc Patch ':id' · owner
- auth Post 'register' · public
- auth Post 'login' · public
- auth Post 'refresh' · public
- auth Post 'logout' · public
- auth Get 'me' · member
- auth Patch 'me' · member
- billing Post  · owner
- billing Get  · owner
- billing Get ':id' · owner
- billing Post ':id/payments' · owner
- billing Get ':id/payments' · owner
- customers Post  · owner
- customers Get  · owner
- customers Get ':id' · owner
- customers Patch ':id' · owner
- customers Delete ':id' · owner
- health Get  · public
- inventory Post  · owner
- inventory Get  · member
- inventory Get ':id' · owner
- inventory Patch ':id' · owner
- inventory Post ':id/adjust' · owner
- inventory Post 'jobs/:jobId/use' · member
- jobs Post  · owner
- jobs Get  · member
- jobs Get ':id' · member
- jobs Patch ':id/status' · member
- jobs Patch ':id/reschedule' · owner
- jobs Patch ':id/assign' · owner
- reminders Post  · owner
- reminders Get  · owner
- reminders Get ':id' · owner
- reminders Patch ':id' · owner
- reports Get 'summary' · owner
- ro-units Post  · owner
- ro-units Get  · owner
- ro-units Get ':id' · owner
- ro-units Patch ':id' · owner
- ro-units Delete ':id' · owner
- technicians Post  · owner
- technicians Get  · owner
- technicians Get ':id' · owner
- technicians Patch ':id' · owner
- tenancy Get 'current' · member
- tenancy Patch 'current' · member

Inventory references under review · backend/README.md, backend/prisma/migration.sql, backend/prisma/migrations/20261027143917_init_v1/migration.sql, backend/prisma/migrations/202612180001_business_integrity/migration.sql, backend/prisma/schema.prisma, backend/seed_test_tenants.js, backend/src/app.module.ts, backend/src/inventory/dto/adjust-stock.dto.ts, backend/src/inventory/dto/create-item.dto.ts, backend/src/inventory/dto/inventory-query.dto.ts, backend/src/inventory/dto/update-item.dto.ts, backend/src/inventory/dto/use-part.dto.ts, backend/src/inventory/inventory.controller.ts, backend/src/inventory/inventory.module.ts, backend/src/inventory/inventory.service.spec.ts, backend/src/inventory/inventory.service.ts, backend/src/jobs/jobs.service.ts, backend/src/main.ts, backend/src/reports/reports.controller.ts, backend/src/reports/reports.service.ts, backend/test/app.e2e-spec.ts, backend/test/postgres.cjs, mobile/lib/app/localization/en_strings.dart, mobile/lib/app/localization/gu_strings.dart, mobile/lib/app/router/app_router.dart, mobile/lib/core/constants/api_endpoints.dart, mobile/lib/features/dashboard/models/dashboard_summary_model.dart, mobile/lib/features/dashboard/presentation/owner_dashboard_screen.dart, mobile/lib/features/inventory/data/inventory_repository.dart, mobile/lib/features/inventory/models/inventory_item_model.dart, mobile/lib/features/inventory/presentation/add_item_screen.dart, mobile/lib/features/inventory/presentation/inventory_list_screen.dart, mobile/lib/features/inventory/presentation/widgets/adjust_stock_dialog.dart, mobile/lib/features/inventory/providers/inventory_provider.dart, mobile/lib/features/jobs/data/jobs_repository.dart, mobile/lib/features/jobs/models/job_model.dart, mobile/lib/features/jobs/presentation/job_detail_screen.dart, mobile/lib/features/jobs/presentation/widgets/add_job_part_dialog.dart, mobile/lib/features/shell/presentation/app_shell.dart, mobile/test/business_test.dart

## S0 baseline c3fe61c

Isolated PostgreSQL 16 on loopback port 55483. npm ci, four migrations, Prisma validate, tsc, lint, prettier, 37 unit, 6 HTTP suite tests, Nest build and PostgreSQL workflow passed. Sequential localhost HTTP, generated 1001 customers / 2503 jobs, 100 calls each, p50/p95 ms (nearest rank) from temporary instrumentation of test/postgres.cjs. Phone search 5.50/7.45, customer GET 4.54/6.05, reports/summary 11.54/16.62. No nearby baseline.
Flutter offline pub get, analyze, 22 named-suite tests passed. Format dry run reported 33 of 93 lib files. Excluded uncontrolled localhost test. QA debug 168,925,412 bytes and web build succeeded. Signing properties absent for release builds and size analysis. ADB list empty, startup and frames unavailable. D7 direct pdf 3.13.1 text failed Gujarati shaping, see build/v2pdf/test.png. No deletions. Review unused inventory files above and legacy seed scripts before retirement.

## S1 database and billing

202612200001_v2 applied on PostgreSQL 16 emptyv2 and seeded postgres. Checked 2002 sites, 4/4 product links and 6/6 payment customer links. Reused ro_units and invoiceSequence. Prisma validate, typecheck, ESLint, Prettier, unit 37, HTTP 6, build passed. test/postgres.cjs passed including new service income, retry, technician denial, cross-business rejection, full allocation, discount, repeat invoice and refund checks. The first denial test used an already revoked token and returned 401. Moved it before deactivation to exercise 403 independently.

## S1 permissions and storage

Prisma validation, TypeScript, lint and Prettier passed after formatting the HTTP spec. 37 unit tests, 6 HTTP tests, Nest build and isolated PostgreSQL passed, including thumbnail content type after fixing StreamableFile serialization, repeated upload, tenant isolation, deletion and inventory 404. Further photo client work and broader denial coverage remain.

## S2 shell

22 Flutter tests passed with CAPTURE=true. Inspected OWNER-gu-dashboard.png. Initial analyzer found five unresolved references in pre-existing untracked live test. Kept V1 model and client isolated from runtime to preserve it. More dashboard and technician navigation work pending.

## S3 customer and product changes

37 backend units, 6 HTTP tests and PostgreSQL workflow passed, including Gujarati site search, duplicate phone retry, GPS authorization and replacement history. Flutter 22 passed. Corrected three analyzer suggestions, rerun pending. Device capture and photo queue outstanding.

## S4 job work

PostgreSQL exposed scheduled owner start rejected by legacy transition rules. Fixed, rebuilt and verified owner start, repeated completion, activity snapshot after rename, technician denial, foreign catalogue and component history. Flutter analyze clean, 22 tests passed. Activity management UI, default catalogue, installation photo client and repair-specific fields outstanding.

## S5 receipt and income

Backend checks passed (37 + 6 and PostgreSQL workflow). 22 Flutter tests passed including receipt generation and outstanding URI assertions. Inspected generated Gujarati PDF, corrected synthetic line items and advance in the fixture. Analyzer suggested a brace correction in income dialog, applied. Physical UPI scan and external sharing pending.

## S6 field and finance reports

Backend quality checks and PostgreSQL passed. Scoped endpoint tests include 0.111195 km ±0.0001, 110/120 m radius edges, cross-business and technician denials, collection invariance on allocation. Flutter 22 passed and analyzer clean after fixes. Device GPS and camera not verified. Windows plugin registration requested symlink support.

## S7 local recovery

Backend checks passed, 37 unit and 6 HTTP tests. PostgreSQL recovery test used distinct empty migrated DB. Both photo files, table counts, owner download, wrong key, truncated export, overwrite refusal and authorization tested. 22 Flutter tests passed. No cloud drill, manual device exercise or simulation of a missed schedule.

## S8 performance and packaging

100 sequential HTTP calls per endpoint on 5000 generated customers, run node test/postgres.cjs --benchmark with the guarded loopback database. p50/p95 ms search 23.20/27.36, profile 16.18/22.94, dashboard 22.31/30.77, nearby 179.68/282.93, finance 25.01/48.95. EXPLAIN ANALYZE probes used phone and coordinate indexes. Web build passed. Flutter analyze and isolated_api_test.dart passed with request deduplication checks.

## S9 integration and physical QA

Final fixture 5000 customers, 8000 jobs, 10000 payments across three product categories, two tenants and three technicians. Repeated 100 calls per endpoint (p50/p95 ms) search 42.09/65.36, profile 24.65/37.93, dashboard 37.20/50.77, nearby 128.06/164.79, finance 52.57/62.77. Isolated Flutter API test and analyzer passed. Verified .qa side-by-side on Moto G62. First cold debug 5668 ms. Inspected login, owner tabs and profile and checked report entry points. Partial A-G coverage, see final audit.
