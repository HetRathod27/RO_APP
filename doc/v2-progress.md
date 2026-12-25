# V2 execution record

## 25 December 2026 — Backup and personal Drive trial preparation

- **Implemented** R-BAK-6 in `19e2f38`. Rejected authorization previously left the account marked connected. Clear only the rejected credential and mark pending uploads failed with RECONNECT. Validate the callback, document server variables and isolate the QA API from inherited OAuth credentials.
- **Tested** R-BAK-1–5, R-BAK-8 and R-PHOTO-5. Fresh PostgreSQL 16 loopback cluster with generated records and two separate migrated recovery targets. `node test/postgres.cjs` with RECOVERY_DB and DRILL_DB passed manual and scheduled creation, retention, disk bytes, owner and business isolation, tamper and wrong-key rejection, missing photo failure, recovery-key restore, overwrite refusal and master-key restore from local protocol fixture bytes. Restored counts and photo bytes including thumbnails matched.
- **Tested** R-BAK-6 locally. Missing configuration and consent, revoked grant, quota, 503 retry and exhaustion, partial upload resumption, checksum mismatch and tagged retention checks passed. Prisma validation, type check, ESLint, Prettier, production build, 38 unit and 6 HTTP tests passed. No schema changes.
- **Tested** R-BAK-5/6. Only `node tool/web_qa.cjs --backup` ran in Chrome at 390×844. Setup, Back up now twice, local history, storage, retention save, refresh and encrypted download passed. Checked run ID, size and absence of the generated email in plaintext. Failure-only browser fixtures showed Not connected, Reconnect Drive, retry and final transfer failure without remote success. No remaining failures in this run. Inspected mobile/build/browser-qa/backup-now.png. Debug web build, backup screen formatting and analysis, 15 Flutter unit/widget tests passed.
- **Implemented** R-BAK-7 in [the recovery guide](v2-recovery.md#personal-drive-trial-with-sample-data-only). **Waiting for external setup** R-BAK-6 needs a trial HTTPS server, web OAuth credentials, personal consent, real manual and scheduled uploads, downloads and isolated restores. **Deferred** Physical Android and live UPI until the sample-data trial. Device performance not measured.

## 25 December 2026 — Sterling UI and Chrome review

- **Tested** R-BRAND-1, R-NAV-1/2/3/4, R-DASH-1/2 and R-L10N-1/4 for the reviewed screens. Chrome owner and technician layouts in English and Gujarati at 360×800 and 1280×900. Flutter tested 360×740 at 1.0× and 1.3× text and the change from desktop navigation to phone tabs.
- **Tested** R-CUST-4, R-JOB-1, R-REP-1 and F5–F10 presentation fixes. Reviewed the multi-line installation address, last service date, status badges, bilingual labels, report cards, single photo and receipt share actions and debug settings. The email-only technician guard from F8 was already present. See [saved screenshots](qa/sterling-ui) and v2-handoff.md.
- **Tested** 62 Flutter tests, focused analysis and formatting, debug web build, Prisma validation, backend production build, type check, lint, formatting, 38 unit and 6 HTTP tests and the generated PostgreSQL workflow. No migration.
- **Deferred** Physical Android touch and gallery checks, native Gujarati proofreading and device performance measurements.

## 25 December 2026 — Model references, activity labels and Visit Details

- **Tested** R-MODEL-1 and R-ACT-1. Optional separate model thumbnails, both mandatory names and inline errors. Verified tenant and role boundaries, migration on populated and empty databases, local backup and byte-identical preview restore.
- **Tested** R-JOB-1, R-JOB-2, R-ACT-2 and R-COMP-1/2 in the affected flows. Chrome owner and technician runs covered next actions, activity selection, rescheduling, completion, draft retention and Gujarati TDS input. PostgreSQL verified all eight values on a subsequent visit and the installation photo gate. 42 focused Flutter tests, analysis, formatting and debug web build passed. Backend build, type check, lint, formatting, Prisma validation, 38 unit tests and 6 HTTP tests passed.
- **Deferred** Android gallery and camera checks require a QA phone. Device performance not measured.

## 24 December 2026 — Receipt settings and branding

- **Tested** R-NAV-2, R-QR-1 and R-PERM-1. Chrome saved and reloaded all eight owner fields. Isolated PostgreSQL checked partial and concurrent edits, intentional clearing, role and tenant boundaries, and preserved snapshots.
- **Tested** R-BRAND-1 receipt scope, R-BILL-1, R-BILL-2 and R-BILL-5. Inspected both PDF languages and the repeated table header on the second Gujarati page. See v2-handoff.md for sample paths and the Courier warning. 32 Flutter tests, 38 backend unit tests, 6 HTTP tests, formatting, analysis, Prisma validation, types, ESLint and builds passed. No migration. Performance and size not measured.
- **Deferred** Physical printing and Android checks. This session used Chrome, widget tests and rendered PDF pages.

## 24 December 2026 — Customer forms and F4

- **Implemented** R-CUST-2, R-CUST-6, R-ADDR-1 and R-GPS-4. One owner Add Customer action, grouped forms, optional legacy fields, Gujarati text and digits, inline validation and foreground address suggestions. GPS storage remains separate.
- **Tested** R-PERM-3 and F4. Customer detail does not repeat denied requests. The browser QA baseline was 11 reads over 38,977 ms. See the handoff for Chrome measurements. The server still denies unrelated technician and cross-business links.
- **Tested** Prisma validation, backend build, types, lint, formatting, 38 unit tests, 6 HTTP tests, generated PostgreSQL `--customer-forms`, focused Flutter format and analysis, 43 Flutter tests and the debug web build. No migration. Device performance and build size were not measured.
- **Deferred** Physical GPS and live third-party lookup. Chrome uses a simulated position and intercepted lookup responses.

## 24 December 2026 — Installation registration

- **Tested** R-PERM-1, R-JOB-1, R-PROD-2, R-DATA-4 and R-PHOTO-1. The isolated PostgreSQL `--installation` test covered scope denials, concurrent registration, photo enforcement and second-site replacement history. Both migration paths, Prisma validation, backend build, types, lint, formatting, 38 unit and 6 HTTP tests passed.
- **Tested** Focused Flutter format and analysis plus 23 business_test.dart cases, including owner scheduling, replacement address preselection and technician registration. The existing PDF test emitted a Courier Unicode warning. Device performance and build size were not measured.
- **Deferred** Physical Android camera and visit repeat. This session used generated fixtures and Flutter widget screenshots.

S0 · improvement/sterling-v2 from c3fe61c. Six pre-existing untracked files preserved.

|ID|Priority|Affected files or area|Verification|Status|Notes|
|---|---|---|---|---|---|
|R-PERM-1|P0|roles.guard.ts, roles.decorator.ts, customers.controller.ts, ro-units.controller.ts, controllers|postgres.cjs and app.e2e-spec.ts|Tested|PostgreSQL denied owner actions and cross-tenant reads. Assigned installation registration checks the visit, technician, business, customer and selected site.|
|R-PERM-2|P0|app_shell.dart, app_router.dart, technician_dashboard_screen.dart, customer/ro-unit/job screens|postgres.cjs, business_test.dart and web_qa.cjs|Tested|Role redirects, expiry, membership deactivation and technician UI checks.|
|R-PERM-3|P1|jobs.service.ts, customers.service.ts, ro-units.service.ts, photos.controller.ts|postgres.cjs and web_qa.cjs|Tested|Assignment filters and restricted customer projections. Phone showed Test Site only.|
|R-DATA-1|P0|All backend services and Prisma queries|postgres.cjs|Implemented|Domain queries use tenant scope. Global identities and refresh sessions are exceptions to literal per-table wording. No exhaustive query proof.|
|R-DATA-2|P0|prisma/migrations/202612200001_v2|Task 12 SQL replay and Prisma deploy|Tested|Upgrade preserved legacy site, distinct unit address and linked job.|
|R-DATA-3|P0|customers.service.ts, customer forms|postgres.cjs and isolated_api_test.dart|Tested|Shared phone warning and subsequent save.|
|R-DATA-4|P0|ro-units.service.ts, schema.prisma|postgres.cjs|Tested|Replacement keeps the predecessor, photos and service history. The new product defaults to the same site.|
|R-DATA-5|P0|schema.prisma, customer and unit screens|postgres.cjs and business_test.dart|Tested|Nullable legacy records and required installation fields.|
|R-DATA-6|P0|prisma/migrations/202612200001_v2|S8 EXPLAIN ANALYZE|Implemented|Search and spatial indexes plus unit lookup. Plans sampled, full index coverage not certified.|
|R-DATA-7|P0|backend/prisma/migrations|Task 12 SQL replay and Prisma deploy|Tested|Eleven migrations from empty and V1 SQL replay with linked fixture.|
|R-DATA-8|P0|schema.prisma, reports.service.ts|postgres.cjs|Tested|Inventory tables retained. Endpoint 404 and history checks.|
|R-BRAND-1|P0|AndroidManifest.xml, web/, sterling_mark.dart, strings, PDF|flutter analyze, web build and web_qa.cjs|Implemented|New display label and mark. Legacy names remain in development metadata and internal identifiers.|
|R-BRAND-2|P0|sterling_mark.dart, splash_screen.dart, login_screen.dart, owner_dashboard_screen.dart|web_qa.cjs --after|Implemented|Provisional mark. Owner artwork still needed.|
|R-DS-1|P0|app_colors.dart, app_theme.dart, app.dart, core/widgets|business_test.dart and web_qa.cjs --after|Implemented|Shared components exist. Inline dimensions and text styles remain in visit details.|
|R-DS-2|P0|business-audit.md and business_test.dart|business_test.dart and web_qa.cjs --after|Implemented|Route and control coverage below. No exhaustive measurement of every control.|
|R-DS-3|P0|pubspec.yaml, assets/fonts/NotoSansGujarati.ttf|business_test.dart|Tested|Gujarati shaping and English rendering. Font weight minimization not audited.|
|R-NAV-1|P0|app_shell.dart and app_router.dart|business_test.dart|Tested|5 owner tabs (Home, Customers, Services, Billing, More); no Inventory tab|
|R-NAV-2|P0|more_menu_screen.dart|web_qa.cjs|Tested|Model and service activity editors, reports, backup and settings opened in Chrome. Logout under Settings|
|R-NAV-3|P0|app_shell.dart, app_router.dart, technician_dashboard_screen.dart|business_test.dart and web_qa.cjs|Tested|Technician sees Home, Services, Permitted Customers, and Settings only; owner routes redirect to /dashboard|
|R-NAV-4|P0|app_shell.dart, app_router.dart, list screens|business_test.dart and web_qa.cjs|Tested|IndexedStack + PageStorageKey preserve tabs/search/filters/scroll; optionURLReflectsImperativeAPIs + branch switching support Chrome back; logout clears filters/caches; session expiry redirects to /login; physical Android back blocked (no device)|
|R-DASH-1|P0|owner_dashboard_screen.dart, record_income_dialog.dart, list screens, reports.service.ts|postgres.cjs, business_test.dart and web_qa.cjs|Tested|All 8 metrics open exact filtered lists (/jobs/calendar?filter=..., /jobs Pending, /invoices Outstanding, /reminders Due, /amc Expiring, /jobs/:id), 5 quick actions (Add Customer, Schedule Job, Nearby, New receipt, Record Income), 36h backup banner, instant cached render on refresh|
|R-DASH-2|P0|technician_dashboard_screen.dart, job_detail_screen.dart, customer_list_screen.dart, jobs.service.ts|postgres.cjs, business_test.dart and web_qa.cjs|Implemented|Assigned work, call and directions. Start, completion and rescheduling are on visit detail.|
|R-DASH-3|P0|reports.service.ts|postgres.cjs and benchmark|Implemented|Owner aggregates and scoped open-job list for technician. Different endpoints.|
|R-CUST-1|P0|customers.service.ts, customer_list_screen.dart|postgres.cjs, isolated_api_test.dart and web_qa.cjs|Tested|Debounced paginated server search across EN/GU name, phone and site/area/city|
|R-CUST-2|P0|phone_validator.dart, customers.service.ts, add_edit_customer_screen.dart|unit_test.dart, postgres.cjs and web_qa.cjs|Tested|Indian 10-digit normalization and shared-phone duplicate warning surfaced on save|
|R-CUST-3|P0|customers_repository.dart and customer_detail_screen.dart|isolated_api_test.dart|Tested|Archive, archived directory, restore and unchanged invoice balance|
|R-CUST-4|P0|customers.service.ts, customer_detail_screen.dart|business_test.dart, customer_detail_test.dart and web_qa.cjs|Implemented|Profile, product cards and history. Legacy completion prompt not established.|
|R-CUST-5|P0|customers DTOs, add_edit_customer_screen.dart|postgres.cjs, business_test.dart and web_qa.cjs|Tested|Reference source selector, referrer name, and notes supported and tested|
|R-CUST-6|P0|schema.prisma, 202612220001_customer_external_reference|postgres.cjs and Moto|Tested|No-product customer and nullable external reference. Round trip verified.|
|R-ADDR-1|P0|customer_detail_screen.dart, add_edit_ro_unit_screen.dart, update-ro-unit.dto.ts|postgres.cjs and web_qa.cjs|Tested|Multiple independent sites (e.g. Shop) created/edited with GPS and linked on product create/edit|
|R-PROD-1|P0|ro-units.service.ts, update-ro-unit.dto.ts, add_edit_ro_unit_screen.dart|postgres.cjs and web_qa.cjs|Tested|Fixed Sterling brand, RO model & color chips, Solar 150-500 L capacities, Electric/Gas geyser, category-checked PATCH edits|
|R-PROD-2|P0|ro-units.service.ts, ro_unit_detail_screen.dart, customer_detail_screen.dart|postgres.cjs, business_test.dart and web_qa.cjs|Tested|Replacement marks old machine REPLACED, separates Active vs Previous machines, links View replacement & independent history|
|R-MODEL-1|P0|catalogue.controller.ts, catalogue_screen.dart, add_edit_ro_unit_screen.dart|postgres.cjs and web_qa.cjs|Tested|Owner RO model CRUD, fallback text entry when empty, and immutable modelNameSnapshot on units|
|R-PROD-3|P0|customer_detail_screen.dart, ro_unit_detail_screen.dart, product_photos.dart|business_test.dart and web_qa.cjs|Tested|Authenticated primary-photo thumbnails on customer/detail cards, status badge (Active/Inactive/Replaced), direct Photos action|
|R-PHOTO-1|P0|jobs.service.ts|postgres.cjs|Tested|Installation completion requires a ready photo, including products registered during the visit.|
|R-PHOTO-2|P0|photos.controller.ts, product_photos.dart|postgres.cjs and web_qa.cjs|Tested|Chrome picker and retry, API primary and deletion checks. Phone opened photo screen only.|
|R-PHOTO-3|P0|photos.controller.ts, storage.service.ts|postgres.cjs|Tested|Content checks, resizing, interrupted uploads and retry fixtures. Cleanup timer inspected. Private no-store response.|
|R-PHOTO-4|P0|product_photos.dart, pending_io.dart, pending_web.dart|pending_upload_test.dart and web_qa.cjs|Tested|Thumbnail views and persistent retry storage. One pending upload per user, tenant and product.|
|R-PHOTO-5|P0|src/backup/archive.ts, test/restore.cjs|postgres.cjs|Tested|Restored original and thumbnail bytes.|
|R-PHOTO-6|P2|Service photos|None|Deferred|Optional before and after visit photos are future scope.|
|R-GPS-1|P0|field_reports.dart, customer_detail_screen.dart, job_detail_screen.dart|web_qa.cjs|Tested|Browser fixture captured coordinates. No physical fix.|
|R-GPS-2|P0|field_reports.dart|business_test.dart and Moto|Tested|GPS off on Moto and transient Settings action regression. Permission branches still need device coverage.|
|R-GPS-3|P0|customers.service.ts|postgres.cjs|Tested|Updated location and audit history fixtures.|
|R-GPS-4|P0|AndroidManifest.xml|Inspection|Tested|Manifest check and single foreground request.|
|R-GPS-5|P0|field_reports.dart, customer_detail_screen.dart, technician_dashboard_screen.dart|business_test.dart and web_qa.cjs|Implemented|External actions present. Missing-coordinate behavior and Maps fallback need a device drill.|
|R-JOB-1|P0|jobs.service.ts, job screens|postgres.cjs and isolated_api_test.dart|Tested|Installation, service, repair types and valid FSM transitions. Owners can schedule installation by site before product registration.|
|R-JOB-2|P0|jobs.service.ts|postgres.cjs|Tested|Owner can start and complete unassigned jobs|
|R-JOB-3|P0|date_formatter.dart, jobs.service.ts, schedule_calendar_screen.dart, job_detail_screen.dart|isolated_api_test.dart and business_test.dart|Tested|UTC storage with Asia/Kolkata business-day calendar and explicit Unscheduled handling when hasSchedule is false|
|R-JOB-4|P0|jobs.service.ts|postgres.cjs|Tested|Idempotent job completion|
|R-JOB-5|P0|customer_detail_screen.dart, field_reports.dart|Inspection|Implemented|Manual reminders and service dates. Relative age on every surface not established.|
|R-ACT-1|P0|catalogue_screen.dart and catalogue.controller.ts|postgres.cjs|Tested|Owner defaults, editing, activation and category-scoped transactional ordering. Chrome ordering verification tracked separately|
|R-ACT-2|P0|jobs.service.ts, work_sheet.dart|postgres.cjs|Tested|Activity nameSnapshot immutable after catalogue rename|
|R-COMP-1|P0|work_sheet.dart, jobs.service.ts|postgres.cjs|Tested|Separate RO values and flags. Technician entered TDS 110.|
|R-COMP-2|P0|jobs.service.ts, ro_units|postgres.cjs|Tested|Component replacement history linked to product|
|R-BILL-1|P0|pdf_receipt_generator.dart, invoice_detail_screen.dart, billing.service.ts|business_test.dart, billing_workflow_test.dart and web_qa.cjs|Tested|Header, memo table, product/components, discount, tax %, advance, signature, QRs, terms|
|R-BILL-2|P0|pdf_receipt_generator.dart|billing_workflow_test.dart and pymupdf inspection|Tested|EN and 2-page long-name/address Gujarati PDFs inspected as PNGs; repeated table header verified; physical printing blocked|
|R-BILL-3|P0|create_invoice_screen.dart, pdf_receipt_generator.dart, billing.service.ts|billing_workflow_test.dart and web_qa.cjs|Tested|Cash/Debit Memo & Service/Sales Receipt wording, no GST claim, optional integer-bps tax %|
|R-BILL-4|P0|billing.service.ts|postgres.cjs|Tested|Atomic Business.invoiceSequence + requestId idempotency (409)|
|R-BILL-5|P0|billing.service.ts, invoice_model.dart|postgres.cjs|Tested|Immutable receiptSnapshot (product, components, settings, ref) and payment/refund/correction ledger|
|R-LEDGER-1|P0|billing.service.ts, record_payment_dialog.dart|postgres.cjs, isolated_api_test.dart, billing_workflow_test.dart and web_qa.cjs|Tested|Independent income allocated once. Concurrent payments, advances, refunds and reversals.|
|R-LEDGER-2|P0|billing.controller.ts, roles.guard.ts|postgres.cjs|Tested|Owner-only money actions and technician denials.|
|R-LEDGER-3|P0|billing.service.ts, schema.prisma, billing_workflow_test.dart|postgres.cjs and billing_workflow_test.dart|Implemented|Payment actors, snapshots and correction history. Full before and after coverage for every discount unproven.|
|R-QR-1|P0|settings_screen.dart, update-business.dto.ts|postgres.cjs and web_qa.cjs|Tested|UPI/payee/review URL/signature configured in Settings & omitted when absent|
|R-QR-2|P0|invoice_model.dart, invoice_detail_screen.dart, pdf_receipt_generator.dart|business_test.dart, billing_workflow_test.dart and web_qa.cjs|Tested|Integer-paise URI and paid suppression. No scanner interoperability claim.|
|R-QR-3|P0|invoice_detail_screen.dart, pdf_receipt_generator.dart|billing_workflow_test.dart and web_qa.cjs|Tested|Local QR in PDF & on-screen receipt preview paired with UPI ID & balance line|
|R-QR-4|P0|pdf_receipt_generator.dart, invoice_detail_screen.dart, update-business.dto.ts|postgres.cjs, billing_workflow_test.dart and web_qa.cjs|Tested|Review URL validated and rendered as QR in both UI preview and PDF|
|R-WA-1|P0|pdf_receipt_generator.dart, invoice_detail_screen.dart|business_test.dart, billing_workflow_test.dart and web_qa.cjs|Tested|Generated PDF and Android chooser. Recipient handoff and delivery untested.|
|R-WA-2|P0|pdf_receipt_generator.dart|flutter build web and flutter analyze|Implemented|File sharing and text fallback. Missing-app path untested on Moto.|
|R-AMC-1|P1|amc.service.ts, amc screens|postgres.cjs|Tested|AMC creation, expiry, and customer/product linking|
|R-AMC-2|P0|jobs.service.ts, amc.service.ts|postgres.cjs|Tested|Concurrent completion, invalid product, expiry and exhausted allowances.|
|R-REM-1|P1|reminders.service.ts and Flutter reminder screens|postgres.cjs, service_management_test.dart and web_qa.cjs|Tested|Manual categories, consistent linked records, edit, reschedule, complete, dismiss and India-day filters|
|R-NEAR-1|P1|reports.service.ts, field_reports.dart|postgres.cjs|Tested|Fixture location and selected address modes.|
|R-NEAR-2|P1|field_reports.dart, queries.ts|postgres.cjs|Tested|Decimal radius and presets.|
|R-NEAR-3|P1|reports.service.ts|postgres.cjs|Tested|Scoped bounding box, distance order and paging.|
|R-NEAR-4|P1|reports.service.ts, field_reports.dart|Task 07 Chrome and PostgreSQL|Tested|Result details and action controls. External intents excluded.|
|R-NEAR-5|P1|reports.service.ts, field_reports.dart|postgres.cjs|Tested|Service gap, pending and AMC filters.|
|R-NEAR-6|P1|field_reports.dart|Task 07 Chrome|Tested|Straight-line labels and missing-coordinate handling.|
|R-NEAR-7|P1|more_menu_screen.dart, reports.controller.ts|postgres.cjs|Tested|Owner access and technician denial.|
|R-NEAR-8|P1|backend/test/postgres.cjs|postgres.cjs|Tested|Known-distance, boundary and isolation cases.|
|R-REP-1|P0|reports.service.ts, field_reports.dart|postgres.cjs|Tested|Finance summary matching ledger definitions|
|R-REP-2|P1|analytics.ts, breakdowns.dart|PostgreSQL and browser QA|Tested|Grouped product, job and customer reports with labelled charts|
|R-REP-3|P1|analytics.ts, breakdowns.dart|PostgreSQL and browser QA|Tested|Grouped product, job and customer reports with labelled charts|
|R-REP-4|P1|analytics.ts, breakdowns.dart|PostgreSQL and browser QA|Tested|Grouped product, job and customer reports with labelled charts|
|R-REP-5|P1|analytics.ts, breakdowns.dart|PostgreSQL and browser QA|Tested|Grouped product, job and customer reports with labelled charts|
|R-REP-6|P1|backend/test/postgres.cjs|postgres.cjs|Tested|Summary and finance totals asserted on seeded fixture|
|R-BAK-1|P0|src/backup/archive.ts, backup.controller.ts|postgres.cjs|Tested|Encrypted tenant export and scheduler tick.|
|R-BAK-2|P0|src/backup/archive.ts, backup.controller.ts|postgres.cjs|Tested|Verification, tampering and wrong-key rejection.|
|R-BAK-3|P0|src/backup/archive.ts, test/restore.cjs|postgres.cjs|Tested|Two separate empty targets and overwrite refusal.|
|R-BAK-4|P0|backup.controller.ts|postgres.cjs|Tested|Retention and storage fixtures.|
|R-BAK-5|P0|backup_screen.dart|web_qa.cjs --backup and postgres.cjs|Tested|Chrome owner backup controls, settings and history.|
|R-BAK-6|P1|Google Drive backup|backup.cjs local protocol fixtures|Waiting for external setup|Drive adapter and local protocol fixtures only. Real authorization and remote recovery required.|
|R-BAK-7|P0|doc/v2-recovery.md|Inspection|Implemented|Operator recovery guide present.|
|R-BAK-8|P0|backend/test/postgres.cjs|postgres.cjs|Tested|Isolated recovery with count, customer reference and file comparisons.|
|R-L10N-1|P0|en_strings.dart, gu_strings.dart, all feature screens & dialogs|business_test.dart and web_qa.cjs|Implemented|Bilingual keys and tested routes. Exhaustive dynamic message coverage unproven.|
|R-L10N-2|P0|gu_strings.dart, en_strings.dart, V2 widgets|Inspection and web_qa.cjs --after|Implemented|Native Gujarati terminology review still needed.|
|R-L10N-3|P0|locale_provider.dart, settings_screen.dart, more_menu_screen.dart|business_test.dart and web_qa.cjs --after|Tested|Language persisted across restarts & full Chrome page reload (unit test, Chrome reload QA, S9 Moto G62)|
|R-L10N-4|P0|en_strings.dart, gu_strings.dart, business_test.dart|business_test.dart|Tested|EN/GU key parity asserted + 360×740 EN/GU route tests pass at both 1.0× and 1.3× text scale without overflow/errors|
|R-L10N-5|P0|pdf_receipt_generator.dart|business_test.dart and billing_workflow_test.dart|Tested|Gujarati PDF generation and Android print preview. Owner proofreading pending.|
|R-PERF-1|P0|test/postgres.cjs, S9 Moto G62, Chrome QA|Task 12 audit benchmarks|Tested|API, Chrome, launch and memory samples below. Profile frame timings absent.|
|R-PERF-2|P0|api_client.dart, secure_storage_service.dart, auth_provider.dart, customers_provider.dart, feature screens|Task 12 audit benchmarks|Tested|Coalescing, stale search cancellation, session reset and invalidation tests. Full disposal audit incomplete.|
|R-PERF-3|P0|reports.service.ts, customers.service.ts, schema.prisma|Task 12 audit benchmarks|Tested|Benchmark and sampled SQL plans. Connection pool and sustained concurrency need sizing.|
|R-SIZE-1|P1|mobile/android/app/build.gradle.kts, pubspec.yaml|STERLING_QA=true APK/split/AAB builds|Tested|Comparable QA formats below. Original V1 release baseline incomplete.|
|R-SIZE-2|P1|pubspec.yaml, build.gradle.kts, inventory cleanup|flutter build apk --release --analyze-size & web|Tested|Icon tree shaking, splits, bundle and retained Gujarati assets. Optimized runtime unverified.|

## UI baseline

|File|Action callbacks|Status|
|---|---|---|
|confirmation_dialog.dart|2|Tested|
|amc_detail_screen.dart|2|Tested|
|amc_list_screen.dart|3|Tested|
|create_amc_screen.dart|6|Tested|
|login_screen.dart|8|Tested|
|register_screen.dart|3|Tested|
|splash_screen.dart|0|Tested|
|create_invoice_screen.dart|4|Tested|
|invoice_detail_screen.dart|4|Tested|
|invoice_list_screen.dart|3|Tested|
|record_payment_dialog.dart|6|Implemented|
|add_edit_customer_screen.dart|1|Tested|
|customer_detail_screen.dart|13|Tested|
|customer_list_screen.dart|7|Tested|
|dashboard_screen.dart|0|Tested|
|owner_dashboard_screen.dart|11|Tested|
|technician_dashboard_screen.dart|5|Tested|
|add_item_screen.dart|Removed (S2)|Retired|
|inventory_list_screen.dart|Removed (S2)|Retired|
|adjust_stock_dialog.dart|Removed (S2)|Retired|
|create_job_screen.dart|7|Tested|
|job_detail_screen.dart|16|Tested|
|job_list_screen.dart|5|Tested|
|schedule_calendar_screen.dart|1|Tested|
|add_job_part_dialog.dart|Removed (S4)|Retired|
|work_sheet.dart|—|Implemented|
|assign_technician_dialog.dart|3|Implemented|
|reschedule_dialog.dart|4|Implemented|
|transition_reason_dialog.dart|2|Implemented|
|create_reminder_screen.dart|4|Tested|
|reminders_list_screen.dart|6|Tested|
|add_edit_ro_unit_screen.dart|3|Tested|
|ro_unit_detail_screen.dart|3|Tested|
|product_photos.dart|—|Implemented|
|field_reports.dart|—|Implemented|
|backup_screen.dart|—|Implemented|
|settings_screen.dart|4|Tested|
|app_shell.dart|2|Tested|
|more_menu_screen.dart|7|Tested|
|add_technician_screen.dart|1|Tested|
|technician_list_screen.dart|4|Tested|

Routes in app_router.dart · /splash, /login, /register, /dashboard, /jobs, /customers, /more, /jobs/create, /jobs/calendar, /jobs/:id, /customers/create, /customers/:id, /customers/:id/edit, /ro-units/create, /ro-units/:id, /ro-units/:id/edit, /technicians, /technicians/create, /amc, /amc/create, /amc/:id, /invoices, /invoices/create, /invoices/:id, /reminders, /reminders/new, /reminders/create, /settings (plus pushed screens: BackupScreen, FieldReport, ProductPhotos, ReceiptSettings). Inventory routes removed in S2.

## S0 baseline c3fe61c

Isolated PostgreSQL 16 on loopback port 55483. npm ci, four migrations, Prisma validate, tsc, lint, prettier, 37 unit, 6 HTTP suite tests, Nest build and PostgreSQL workflow passed. Sequential localhost HTTP, generated 1001 customers / 2503 jobs, 100 calls each, p50/p95 ms (nearest rank) from temporary instrumentation of test/postgres.cjs. Phone search 5.50/7.45, customer GET 4.54/6.05, reports/summary 11.54/16.62. No nearby baseline.
Flutter offline pub get, analyze, 22 named-suite tests passed. Format dry run reported 33 of 93 lib files. Excluded uncontrolled localhost test. QA debug 168,925,412 bytes and web build succeeded. Signing properties absent for release builds and size analysis. ADB list empty, startup and frames unavailable. D7 direct pdf 3.13.1 text failed Gujarati shaping, see build/v2pdf/test.png. No deletions.

## S1–S9 summary

See commit history `7b73a28..b5ed319`:
- S1 (`a7eaa3d`, `3a5a005`): V2 schema migrations, capability map, ledger allocations, photo storage service, detached InventoryModule.
- S2 (`6f9ad18`): Sterling Water Solutions branding, Billing bottom-nav tab, Inventory tab/screens removed, dashboards updated.
- S3 (`ae74645`): Paginated customer search, multi-address + GPS history, product categories & replacement chain, photo client.
- S4 (`1db36b4`): Owner-start jobs, activity name snapshots, technical component fields & history.
- S5 (`a93f62d`): Receipt snapshots, discount/advance/balance math, UPI/review QRs, Gujarati rasterized PDF receipts.
- S6 (`bb09168`): Finance & Nearby customer reports with Haversine SQL & foreground GPS.
- S7 (`fea0d42`): Encrypted local `.swb` backup, verification, isolated restore drill & `doc/v2-recovery.md`.
- S8–S9 (`16aa442`, `b5ed319`): 5,000-customer / 8,000-job / 10,000-payment benchmark & physical Moto G62 `.qa` check (cold debug 5,668 ms).

## S10 finalization & review

- `1607c7d`: Formatted and committed photo interrupted-upload retry (`PENDING` overwrite), `POST /products/:productId/photos/:id/primary`, post-delete checksum release, and `postgres.cjs` regression assertions.
- `a5af57c`: Wired primary photo selection (`ProductPhotos`) and WhatsApp PDF + bilingual message sharing (`share_plus` `XFile.fromData` + `wa.me` fallback) in `PdfReceiptGenerator` and `InvoiceDetailScreen`.
- `ee31a3c`: Added `GoRouter` auth-state `refreshListenable` + `redirect` in `app_router.dart` so expired/cleared sessions return to `/login`, plus regression tests for session redirect, WhatsApp share text (EN/GU), and 263-key localization parity (`business_test.dart`).
- Verified: Backend `prisma validate`, `tsc --noEmit`, `eslint` (0 warnings), `prettier --check`, 37 unit tests, 6 E2E tests, `nest build`, and `node test/postgres.cjs` (`Last customer page, phone search, summary in ms: 53`, `PostgreSQL workflow passed`). Flutter `flutter analyze` (0 issues), 23 unit/widget tests, `isolated_api_test.dart` against `postgres.cjs --serve` (all passed), `flutter build web`, and `STERLING_QA=true flutter build apk --debug` (202,324,702 bytes). `assembleRelease` blocked as expected on absent `android/key.properties`. No physical Android phone connected during S10 (`ZD2229X3YQ` disconnected).

## Continuation from the Antigravity audit

- R-PHOTO-4 Implemented — one durable pending photo per business, account and product on Android and Web. Tested — file queue recreation, isolation and deletion. Browser persistence and Android camera interruption still need checks.
- R-DASH-1 Implemented — warning links to backup history if no verified backup within 36 hours. Tested — PostgreSQL integration checks before and after a backup and from a second tenant.
- Tested — Nest build, Prisma validation, type checking, lint, formatting, 37 unit and 6 E2E tests, generated PostgreSQL workflow, 25 Flutter tests including API. Browser owner login, ₹250 outstanding amount and five tabs passed. No physical phone in this pass. No new migrations.

## Browser continuation checks

- R-BAK-4 and R-BAK-5 Implemented — settings and share/download for verified encrypted files. Tested — all seven migrations on an empty database and an upgrade retaining eight generated settings records with defaults 7, 4 and 6. POST retention rejects invalid count, technician and unconfigured tenant. Export endpoint returns verified bytes. Share-sheet completion was not tested.
- R-CUST-3 Tested — archived profile and list, restore, then original balance through Flutter against the isolated API.
- R-DASH-1 and R-DASH-2 Implemented — separate counts, links and recent activity. Schedule requests open visits in date order and shows the installation site, product, work and most recent completed service notes. Unscheduled jobs are excluded from daily counts. Tested — PostgreSQL open work, assignment and tenant tests. Browser technician screenshot shows the installation address instead of the different customer address.
- R-L10N-1 Implemented — local Roboto and Gujarati fonts, title and button fallback. Legacy strings remain. R-NAV-4 Tested — Chrome found default hero conflicts across tabs and async callbacks returning Futures from setState. Removed the conflicting tags and used synchronous callbacks.
- R-PERF measurements — last customer page, phone search and summary combined took 1926 ms in the final PostgreSQL workflow during web compilation. This is a loaded run, not an isolated benchmark. Android performance and size not measured on this pass.
- Waiting for external setup — signing material, production HTTPS, Drive OAuth setup, business-specific settings and hardware workflows. Drive implementation remains incomplete. No remote upload, deployment, live payment or external sharing performed.

## Task 01 — Recovery, Stabilization & Spec Reconciliation

- Audited `HEAD` (`f668ba5`), uncommitted dashboard/jobs/schedule/docs batch, and `$env:TEMP/sterling-qa-current-benchmark.log` (`PostgreSQL workflow passed`; `Last customer page, phone search, summary in ms: 774`; `search p50 26.46 / p95 36.59`, `profile p50 10.47 / p95 14.22`, `dashboard p50 26.10 / p95 32.49`, `nearby p50 30.40 / p95 42.89`, `finance p50 4046.52 / p95 5427.22 ms`).
- Hardened uncommitted mobile files: null-safe recent-visit text in `owner_dashboard_screen.dart`; scheduled-before-unscheduled sort, `roUnitId != null` thumbnail guard, sanitized `tel:` dial URI, and `LaunchMode.externalApplication` in `technician_dashboard_screen.dart`; explicit `Unscheduled` / `સમય નક્કી નથી` label when `!job.hasSchedule` in `job_detail_screen.dart`.
- Verified cleanly on isolated loopback environment (`127.0.0.1:55483` PostgreSQL 16 + `127.0.0.1:35483` API + `127.0.0.1:35484` Chrome QA):
  - Backend: `prisma validate`, `tsc --noEmit`, `eslint --max-warnings 0`, `prettier --check`, 37/37 unit tests, 6/6 E2E tests, `nest build`, and `node test/postgres.cjs` (`Last customer page, phone search, summary in ms: 67`, `PostgreSQL workflow passed`).
  - Flutter: `dart format` across all 10 modified Dart files (`0 changed`), `flutter analyze --no-pub` (0 issues), 25/25 tests (`unit_test.dart`, `widget_test.dart`, `customer_detail_test.dart`, `business_test.dart`, `pending_upload_test.dart`), `isolated_api_test.dart` (`All tests passed!`), `flutter build web --debug --no-pub --no-web-resources-cdn`, and `node tool/web_qa.cjs` (`Technician Chrome QA passed` + `Chrome QA passed`).
- Committed verified backend (`be0a114`) and mobile (`9420d2c`) batches separately while preserving all 6 original untracked files and `doc/v2-task-rules.md`.

## Task 02 — Technician Workflows & Access Permissions

- **Backend (`19fa6aa`):**
  - Added `customers.view` and `products.view` capabilities for `OWNER` + `TECHNICIAN`, while keeping `customers.manage`, `products.manage`, `jobs.create/assign/reschedule/cancel`, `billing.create`, `finance.record`, `reports.view`, `location.nearby`, `backup.manage`, `amc.manage`, `reminders.manage`, `photos.delete`, and `settings.manage` owner-only.
  - Scoped `CustomersService.findAll/findOne` and `ROUnitsService.findAll/findOne` for technicians to active records tied to their assigned jobs, stripping financial/AMC/referrer/unauthorized active job fields; unrelated customers/units/jobs return `404`.
  - Updated `JobsService.findAll/findOne` to include `site.id`, primary photo thumbnail ID, unit category/color/capacity/geyserType/serialNumber, and recent completed `serviceJobs` on the unit.
  - Updated `TechniciansService.update` to revoke active refresh tokens when setting a membership `INACTIVE`, alongside `JwtAuthGuard` live active-membership & role verification (`401`).
- **Mobile (`6ac4d65`):**
  - Updated `AppShell` technician navigation to 3 tabs (`Home`, `Services`, `Customers`) and enforced role route guards in `app_router.dart` redirecting technician access to owner routes back to `/dashboard`.
  - Scoped `CustomerListScreen`, `CustomerDetailScreen`, `ROUnitDetailScreen`, and `JobDetailScreen` so all owner-only billing/AMC/nearby/edit/archive/create/cancel/assign controls are hidden from technicians.
  - Enhanced `JobDetailScreen` & `ROUnitDetailScreen` with installation-site `Directions`, authorized `Save GPS` capture (`PATCH /customers/:id/addresses/:siteId/location`), product specs & components display, `Photos` (`ProductPhotos`) shortcut, previous service history, recorded activities/completion notes, `JobListScreen` unscheduled date label, and `WorkSheet` numeric keyboard for TDS.
- **Verified (isolated loopback `127.0.0.1:55483` PostgreSQL 16, `127.0.0.1:35483` API, `127.0.0.1:35484` Chrome):**
  - Backend: `prisma validate`, `tsc --noEmit`, `eslint --max-warnings 0`, `prettier --check`, 37/37 unit tests, 6/6 E2E tests, `nest build`, `node test/postgres.cjs` (separate owner, tech1, tech2, second-business fixtures, 403/404/200 boundaries, GPS & photo upload, WorkSheet completion, reschedule request, deactivation 401 on API/refresh/login, role change 401 — `PostgreSQL workflow passed`).
  - Flutter & Chrome: `dart format` (`0 changed`), `flutter analyze --no-pub` (0 issues), 26/26 unit/widget tests (`unit_test.dart`, `widget_test.dart`, `customer_detail_test.dart`, `business_test.dart`, `pending_upload_test.dart`), `isolated_api_test.dart` (`All tests passed!`), debug web build, and expanded `node tool/web_qa.cjs` (`Technician Chrome QA passed` & `Chrome QA passed` covering technician Home/Customers/Services/Job execution/Complete/Request Reschedule/blocked `#/invoices` redirect).

## Task 03 — Owner Dashboard & Navigation Experience

- **Owner Home (`dae6053`):**
  - Added [record_income_dialog.dart](mobile/lib/features/billing/presentation/widgets/record_income_dialog.dart) for the direct **Record Income** quick action (`POST /invoices/income` with idempotent `requestId`, invalidating `dashboardSummaryProvider`, `invoiceListProvider`, `jobsListProvider`).
  - Rendered all 5 Quick Actions on `OwnerDashboardScreen` (`Add Customer`, `Schedule Job`, `Nearby Customers`, `New receipt`, `Record Income`) with `IntrinsicHeight` symmetry verified visually at `390x844` in Chrome (`home.png`, `record-income.png`).
  - Connected all 8 metrics to exact filtered lists: `Installations today`, `Service visits today`, `Overdue visits` (`/jobs/calendar?filter=...`), `Pending services` (`/jobs` `OPEN` filter), `Outstanding` (`/invoices` `OUTSTANDING` filter via `context.go('/invoices')`), `Reminders due` (`/reminders` `DUE` IST-today filter), `AMC ending in 30 days` (`/amc` `EXPIRING` 30-day filter), and `Recent visit activity` (`/jobs/:id`).
  - Enabled `GoRouter.optionURLReflectsImperativeAPIs = true` for Chrome back/URL synchronization, added `PageStorageKey` scroll persistence across tabs/lists, used granular `select` watches on auth state, preserved cached data during quiet refreshes, reset all filter/search notifiers on logout/session expiry, and removed unused inventory localization keys from `en_strings.dart` and `gu_strings.dart` (preserving key parity and historical `features/inventory` test compatibility).
- **Verified (isolated loopback `127.0.0.1:55483` PostgreSQL 16, `127.0.0.1:35483` API, `127.0.0.1:35484` Chrome):**
  - `dart format` (`0 changed`), `flutter analyze --no-pub` (0 issues), 27/27 Flutter unit/widget tests (`business_test.dart` verifying 5 tabs, 5 quick actions, exact filtered targets, 1-shot `/reports/summary` count across tab switches, search preservation, and logout cleanup), `isolated_api_test.dart` (`All tests passed!`), debug web build, and `node tool/web_qa.cjs` (`Technician Chrome QA passed` & `Chrome QA passed` including Owner Home metrics/quick actions/Pending services/Outstanding/tab search preservation/Record Income submission).

## Task 04 — Customer, Address, Product, Photo & GPS Management

- **Backend & Test Fixtures (`7585442`):**
  - Included `roUnits.site` (`id, label, lines, area, city, pincode, latitude, longitude`) and recent `serviceJobs` on owner `CustomersService.findOne`.
  - Expanded `UpdateRoUnitDto` and `RoUnitsService.update` to validate and update `addressId`, `roModelId`, `color`, `geyserType`, `capacityLitres` (`150/200/250/300/500`), and `ACTIVE`/`INACTIVE` status transitions (guarding `REPLACED` machines and rejecting mismatched category attributes with `400`).
  - Added `PATCH /ro-units/:id` integration assertions in `backend/test/postgres.cjs`.
- **Flutter & Chrome E2E (`e506d98`):**
  - Enhanced `CustomerDetailScreen` with `Last service` age, owner `Outstanding` + `Active AMC` summary, direct `Call`/`WhatsApp`/`Show location`/`Create bill` chips, subtle legacy `"Complete missing details"` nudge, multi-line site details + GPS/accuracy + `captureAddressGps`, and split Active vs `Previous machines (N)` lists with authenticated unit thumbnails.
  - Added owner unit `Edit` button, replacement link (`View replacement`), `"Replace machine"` shortcut (`replacesId`), RO color `ChoiceChip`s (`Black`/`White`/`Blue`/`Grey`), empty-catalogue manual model fallback, `Pending photo ready to retry` preview card in `ProductPhotos`, `/ro-units/:id/photos` route, and shared `captureAddressGps` helper (`> 50 m` low-accuracy confirmation and structured permission/timeout errors).
- **Verified (isolated loopback `127.0.0.1:55483` PostgreSQL 16, `127.0.0.1:35483` API, `127.0.0.1:35484` Chrome `390x844`):**
  - Backend: `prisma validate`, `tsc --noEmit`, `eslint --max-warnings 0`, `prettier --check`, 37/37 unit tests, 6/6 E2E tests, `nest build`, `node test/postgres.cjs` (`Last customer page, phone search, summary in ms: 85`, `PostgreSQL workflow passed`).
  - Flutter & Chrome: `dart format` (`0 changed`), `flutter analyze --no-pub` (0 issues), 28/28 unit/widget tests (`unit_test.dart`, `widget_test.dart`, `customer_detail_test.dart`, `business_test.dart`, `pending_upload_test.dart`), `isolated_api_test.dart` (`All tests passed!`), debug web build, and `node tool/web_qa.cjs` (`Technician Chrome QA passed` & `Chrome QA passed` — Gujarati customer `શ્રી કૃષ્ણ`, shared-phone warning `+91 98765-43201`, address search `સૌરાષ્ટ્ર`, `Shop` site + simulated geolocation `22.3039, 70.8022`, RO `QA Model` + `Black` + replacement with Solar `250 L`, aborted gallery upload persisted across `page.reload()` via Cache Storage and uploaded on `Retry`; visually inspected `customer-profile-v2.png` & `product-photos-retry.png`). Physical device GPS/camera/maps handoffs remain `Blocked` (no device).

## Remaining Requirements Checklist (Tasks 02–12)

|Task|Scope & Requirement IDs|Status / Work Remaining|
|---|---|---|
|Task 02|Technician shell, permitted customers, job workflows & RBAC (`R-PERM-1..3`, `R-NAV-3`, `R-DASH-2`)|**Tested** (commits `19fa6aa`, `6ac4d65`)|
|Task 03 (Owner Dashboard & Nav)|Owner 8 metrics -> filtered lists, 5 quick actions incl. Record Income, 5-tab nav, state preservation, zero redundant GETs (`R-DASH-1`, `R-NAV-1`, `R-NAV-4`, `R-PERF-2`)|**Tested** (commit `dae6053`). Remaining Localization, Design System migration & 1.3× accessibility (`R-DS-1`, `R-L10N-1/2/4`, `R-BRAND-2`) move to next UI pass|
|Task 03|Localization, Design System & Accessibility (`R-DS-1`, `R-DS-2`, `R-L10N-1`, `R-L10N-2`, `R-L10N-4`, `R-BRAND-1`, `R-BRAND-2`)|Translate remaining legacy strings, validation messages, dialogs and enum labels; migrate legacy dialogs/subviews to shared DS tokens; verify EN/GU at 1.3× font scale & `360x640`; `R-BRAND-2` awaits owner logo asset|
|Task 04|Customer, Address, Product, Photos & GPS (`R-CUST-1..6`, `R-ADDR-1`, `R-PROD-1..3`, `R-MODEL-1`, `R-PHOTO-1..5`, `R-GPS-1..5`)|**Tested** in isolated PostgreSQL + Chrome w/ simulated geolocation (commits `7585442`, `e506d98`); physical device camera/GPS/Maps handoffs remain `Blocked` (no device). Multi-page PDF edge cases (`R-BILL-2/3`, `R-LEDGER-3`) covered under Task 08|
|Task 05|Finance Analytics Query Optimization & Benchmark (`R-PERF-1`, `R-PERF-3`)|Optimize `analytics.ts` finance CTE (eliminate `4046.52 / 5427.22 ms` p50/p95 regression under 8,000 jobs), add justified indexes if needed, re-run `EXPLAIN ANALYZE` and `postgres.cjs --benchmark`|
|Task 06|Backup Retention Storage Calculation & Google Drive Prep (`R-BAK-4`, `R-BAK-5`, `R-BAK-6`, `R-BAK-7`)|Compute storage usage across all retained verified archives on disk (not only displayed subset); implement Google Drive OAuth + resumable upload + remote retention adapter behind config (`Waiting for external setup` until OAuth creds & remote restore drill)|
|Task 07|Chrome Workflows: Catalogues, Work Sheets, AMC & Reminders (`R-ACT-1..2`, `R-COMP-1..2`, `R-AMC-1..2`, `R-REM-1`)|Add browser E2E checks for service activity CRUD & snapshots, component history, AMC visit consumption/expiry, manual reminders|
|Task 08|Chrome Workflows: Billing, PDF Edge Cases, Ledger, QRs, Reports & Nearby (`R-BILL-1..5`, `R-LEDGER-1..3`, `R-QR-1..4`, `R-WA-1..2`, `R-NEAR-1..8`, `R-REP-1..6`)|Verify end-to-end UI workflows A–D in Chrome against isolated PostgreSQL: discount/advance/invoice math, multi-page EN/GU PDF receipts with long names/addresses, unbilled income allocation, refund cap, QR presence/omission, Nearby address mode & filters, Reports DB accuracy|
|Task 09|Resilience, Failure Modes, Concurrency & Repeat-Use Leak Check (`R-PERF-2`, `R-JOB-4`, §19.2 Workflow G, §19.3)|Verify UI offline/500/timeout/retry states, forced logout on expired/revoked refresh token, cache wipe on logout/switch, double-tap idempotency guards, repeated navigation memory/request stability|
|Task 10|Security Audit, Unused Code Cleanup & Clean Rebuilds (`R-PERM-1..3`, §16, §18)|Audit UI-vs-server RBAC parity, rate limiting, secret/log hygiene; remove verified dead files/deps/temp scripts; verify clean `npm ci` + `flutter clean && flutter pub get` builds|
|Task 11|Android Emulator / Side-by-Side `.qa` Checks (`R-NAV-4`, `R-PHOTO-2`, `R-GPS-1..5`, `R-WA-1`, `R-PERF-1`)|Verify Android system back, camera/gallery/upload interruption, GPS off/denied/poor-accuracy flows, share sheet launch, cold start (`am start -W`) & profile frames on emulator (`ZD2229X3YQ` physical device marked `Blocked: no device` unless reconnected)|
|Task 12|External Credentials, Release Signing, APK Size & Final Audit (`R-SIZE-1`, `R-SIZE-2`, `R-BRAND-2`, `R-BAK-6`, §20–21)|Integrate compatible `android/key.properties`, production HTTPS URL, owner logo/UPI/review/address & Drive OAuth; measure release/split/arm64/AAB sizes; complete physical-device sign-off and finalize `doc/sterling-v2-final-audit.md`|

## Task 05 — service management and AMC, 21 December 2026

- Implemented R-JOB-1…4, R-COMP-1…2, R-ACT-1…2. Optional appointments, India time, repair diagnosis and work, owner scheduling, actor attribution, activity order, retained component identifiers and flags. R-JOB-5 manual reminders only.
- Tested R-AMC-1…2 on PostgreSQL. Confirmed correct machine association, contract amount and history, assignment boundary, installation blocked before photo, owner installation with all eight component fields, repair replacing only the pump, retained old row, reschedule and cancellation history, no visits used on cancellation, duplicate completion and distinct concurrent completions, exhausted/expired rejection, cancellation while in progress and no automatic reminders.
- Tested R-REM-1 on PostgreSQL. Checked customer, site and product linkage, cross-business read/write protection, reminder editing and rescheduling, completion and dismissal. All eight migrations applied to empty QA. Upgrade retained the 28 existing reminders as General.
- Tested backend Prisma validation, TypeScript, ESLint, formatting, Nest build, 37 unit tests, 6 E2E tests and node test/postgres.cjs. Test environment used the temporary sterlingv2qa cluster and generated fixtures.
- Deferred physical Android verification by request. Android timings and sizes not measured. The earlier finance benchmark task is outside this assignment.

- Tested Flutter analysis, format check on 17 changed Dart files and 33 selected tests including the isolated API, date boundaries, nullable history, contract parsing, English/Gujarati screens and dashboard links. The original dashboard test caught a reminder title regression. The category now has its own line and the original assertion passed.
- Tested debug Flutter Web in headless Chrome at 390 × 844 using generated fixtures. Owner browser timezone America/Los_Angeles. Verified photo-backed installation, prefilled pump and cover on the next visit, repair diagnosis and work, one covered completion, creating a ₹1,200.25 contract, undated job creation, daily calendar exclusion, setting the first appointment, assignment and cancellation with persisted reasons. Checked direct-link saves return to the corresponding list. Reminder checks covered creation, editing, rescheduling, due-day groups, dismissal and completion. Technician Chrome verified assigned-only views, service checklist, TDS, successful completion, reschedule request and forbidden billing route. Screenshots under mobile/build/browser-qa are local generated artifacts.
- Tested Chrome activity ordering by moving the first RO activity down and checking its new position through the API. Server ordering verified independently for RO, solar and geyser. Implementation commits 16df214 and 10fd8df. Browser checks 4b21cc3. Task 05 stops here.

## Task 06 — Billing and Financial Workflows, 21 December 2026

- **Backend (`3c6a00d`):**
  - Added `GET /api/v1/invoices/income` (`BillingController` & `BillingService.listUnallocatedIncome`) scoped by `businessId` + optional `customerId`/`jobId` and guarded by `finance.record` (`403` for technicians) to surface unallocated pre-recorded income/advance prior to billing.
  - Extended `CreateInvoiceDto` (`taxPercentBps`) and `BillingService.createInvoice` to compute exact integer basis-point tax when supplied, snapshot `product` details (`brand`, `category`, `model`, `color`, `capacityLitres`, `geyserType`, `serialNumber`), `serviceType`, and `site.area` into `receiptSnapshot`, and validate total >= pre-recorded unallocated income (`400` if below).
  - Extended `RecordPaymentDto` (`type`) and `BillingService.recordPayment` to record explicit `CORRECTION` vs `REFUND` negative entries with original-payment & balance caps; added `signature` setting in `UpdateBusinessDto` / `TenancyService` (`receiptSettings`).
- **Mobile & PDF (`5ed0dae`):**
  - Updated `CreateInvoiceScreen` to use `customerPickerProvider`, load customer service visits + unallocated income (`₹500.00` banner showing automatic linking without double-counting), support integer-bps `Optional tax (%)`, and localized labels (including missing `'unit_price'` -> `Rate` / `ભાવ` in `en_strings.dart` & `gu_strings.dart`).
  - Updated `InvoiceDetailScreen` to show `receiptSnapshot` reference, product & component blocks, Subtotal/Discount/Tax/Advance/Paid/Balance, on-screen `Barcode.qrCode` UPI Payment QR (omitted when paid, regenerated when correction re-opens balance) & Google Review QR, bilingual EN/GU share toggle, and `ADVANCE`/`INCOME`/`REFUND`/`CORRECTION` badges.
  - Localized `RecordPaymentDialog` (`Payment`/`Refund`/`Correction`, all 6 `PaymentMethod` enums, refundable remaining check) and added `Authorized signatory` to `SettingsScreen`.
  - Updated `PdfReceiptGenerator` to include Cash/Debit Memo header, customer reference, product line, 2-column technical component grid (`[x]`/`[ ]`), repeated table headers across multi-page receipts, optional tax %, signatory, payment QR + UPI ID line, and review QR.
- **Verified (isolated PostgreSQL `127.0.0.1:55483`, API `35483`, Chrome `35484`):**
  - Backend: `prisma validate`, `tsc --noEmit`, `eslint --max-warnings 0`, `prettier --check`, 37/37 unit tests, 6/6 E2E tests, `nest build`, and `node test/postgres.cjs` passed (`Last customer page, phone search, summary in ms: 159`, `PostgreSQL workflow passed`).
  - Flutter & Chrome: `dart format` (`0 changed`), `flutter analyze --no-pub` (`0 issues`), 35/35 unit/widget tests (`unit_test.dart`, `widget_test.dart`, `customer_detail_test.dart`, `business_test.dart`, `pending_upload_test.dart`, `service_management_test.dart`, plus new `billing_workflow_test.dart`), `isolated_api_test.dart` (`All tests passed!`), debug web build, and `node tool/web_qa.cjs` (`Technician Chrome QA passed` & `Chrome QA passed` — Settings UPI/Review/Signatory save, linked ₹100.00 unbilled income on receipt creation, multi-item + discount + 10% tax = ₹825.00, QR visibility, partial -> paid QR omission -> ₹50.00 `CORRECTION` regenerating QR & EN/GU chip).
  - Visually inspected `en_memo.pdf_1.png`, 2-page `gu_multipage.pdf_1.png`/`2.png`, `paid_zero.pdf_1.png` (rendered at 150 DPI via `pymupdf`), plus `billing-create.png`, `billing-detail.png`, `billing-correction.png`. Physical PDF printing and WhatsApp share-sheet handoffs remain `Blocked` (no physical device).

## Task 07 · 21 December 2026

- **Tested** R-NEAR-1 through R-NEAR-8. Generated PostgreSQL data covered multiple addresses and products, nearest first, 0.999/1/1.001 km edges, page boundary, missing GPS, all filters, tenant separation and technician 403. Chrome at 390×844 covered simulated GPS and saved address, 0.48 vs 0.5 km, selected product scheduling, pending and AMC labels, and captured outgoing URLs locally.
- **Tested** R-REP-1 through R-REP-6. The isolated API matched every expected group and finance value across India day boundaries and an empty month. In paise, billed 15,001 equals product 10,001 plus service 5,000. Net collections 9,234 include 1,234 unbilled and subtract 1,000 refunded. Outstanding 7,001 and discounts 500. Chrome covered report presets, custom dates (5–9 January), monthly chart, distribution and RO rankings. Flutter covered month selection and chart reopening at 320 dp with 1.3× English and Gujarati text.
- **Tested** R-PERF-3. The repeated visit lookup discarded 12,795,128 join pairs. A window minimum replaced it. On the same 8,000-job fixture EXPLAIN ANALYZE for the breakdown query took 5,917.546 ms before and 118.952 ms after (single local runs). Separate loopback API benchmark with 5,000 customers, 8,000 jobs and 10,000 payments, 100 requests each, p50/p95 in ms for Nearby 283.30/337.13 and finance 272.85/348.72.
- **Tested** Prisma validation, typecheck, ESLint, Prettier, Nest build, Jest 37 unit and 6 end-to-end, isolated PostgreSQL, Dart formatting, Flutter analysis, 38 Flutter tests, debug web build and Chrome. No migration.
- **Waiting for external setup** physical GPS and app handoffs require an Android phone. Device performance not measured.

## Task 08 · Backup and recovery · 21 December 2026

- **Implemented** R-BAK-1 through R-BAK-8. The previous per-tenant AES-256-GCM archive now checks photo membership and restored bytes. Added manual request deduplication, scheduler and retry state, owner Drive controls, browser-bound OAuth, encrypted refresh storage, quota checks, resumable uploads, independent size and SHA-256 readback, downloads, retention, full local storage usage and paged history. See `doc/v2-recovery.md`.
- **Tested** R-BAK-1/2/3/4/5/8 against generated PostgreSQL 16 data. Migration applied to empty databases and to an existing isolated cluster with 49,270 customer fixtures before and after. Explicit concurrent scheduler ticks produced one verified daily run. Verified wrong-key rejection, wrong business rejection, truncated and altered ciphertext, missing photo volume, failed export preserving a good archive, same-day cleanup, history past 30 records and nonempty destination refusal. Compared original and thumbnail bytes after recovery-key restore. A second isolated restore used the server master key and a local protocol fixture download. Compared tenant counts including ledger records and photos. No production restore.
- **Tested** R-BAK-6 local protocol only. Covered technician denial and cross-tenant access, invalid and replayed OAuth state, encrypted credentials, drive.file scope, quota, retry, partial HTTP 308 upload, download equality, metadata mismatch, wrong-owner deletion refusal, remote retention and disconnect. No Google account or real offsite transfer was used.
- **Tested** Prisma validation, typecheck, ESLint, Prettier, Nest build, Jest 37 unit and 6 e2e, guarded PostgreSQL workflow, Dart format, Flutter analysis (no issues), 38 Flutter tests including isolated API, Flutter web debug build and Chrome 390×844. Chrome exercised enablement, key acknowledgement without recording the key, Back up now, history, storage, retention, refresh and .swb browser download.
- **Waiting for external setup** R-BAK-6. Provision the Google project, HTTPS redirect and client credentials, publish consent and connect the owner's account. Observe an unattended scheduled upload, download the real file and restore it into another empty isolated database before relying on offsite recovery. Android handoffs require a phone. Device performance not measured.

## Task 09 · Visual Redesign and Localization · 21 December 2026

- **Design System & Branding (`bce13c6`):**
  - Added [sterling_mark.dart](mobile/lib/core/widgets/sterling_mark.dart) water-drop brand mark on Splash, Login, and Owner Home AppBar (`34–72 px`).
  - Refined [app_colors.dart](mobile/lib/core/constants/app_colors.dart) & [app_theme.dart](mobile/lib/app/theme/app_theme.dart) for sunlight-readable contrast (Ocean `0xFF083C60`, Deep Teal `0xFF006675`, Aqua `0xFF48E1D1`, Anti-glare Mist canvas `0xFFEFF6FA`, WCAG AAA Navy text `0xFF092E49`, unified `48 dp` minimum targets, 14 px rounded cards/dialogs/inputs).
  - Updated [app.dart](mobile/lib/app/app.dart) desktop clamp (`AppLayout.desktopWidth = 840 px`), [locale_provider.dart](mobile/lib/app/localization/locale_provider.dart) safe async mount guard (`_changed` + `ref.mounted`), [app_localization.dart](mobile/lib/app/localization/app_localization.dart) (`displayDate`, `displayDateTime`, `calendarDate`, `productName`), and [date_formatter.dart](mobile/lib/core/utils/date_formatter.dart) India DD/MM/YYYY Gujarati formatting.
- **Complete Screen Migration & EN/GU Localization (`f8a5ebd`):**
  - Expanded `en_strings.dart` & `gu_strings.dart` (+180 aligned keys) and migrated all feature screens, forms, empty/loading/error views, status badges, confirmation/transition/reschedule/assignment/payment dialogs, and grouped `MoreMenuScreen` (with inline quick language toggle) off hardcoded English and raw exception strings.
  - Redesigned `OwnerDashboardScreen` with Ocean hero bar (`Installations today` / `Service visits today`), removed redundant AppBar icons/subtitles, and preserved all 8 metric links & 5 quick actions.
- **Verified (isolated loopback `127.0.0.1:55483` PostgreSQL 16, `35483` API, `35484` Chrome):**
  - Flutter: `dart format --output=none --set-exit-if-changed` across all 50 changed Dart files (`0 changed`), `flutter analyze --no-pub` (`0 issues`), `42/42` unit/widget/isolated-API tests passing (`isolated_api_test.dart`, `unit_test.dart`, `widget_test.dart`, `customer_detail_test.dart`, `business_test.dart`, `pending_upload_test.dart`, `service_management_test.dart`, `billing_workflow_test.dart`, `report_groups_test.dart` — verifying EN/GU routes at both `1.0×` and `1.3×` text scale with zero exceptions/overflows).
  - Chrome QA: `node tool/web_qa.cjs --after` passed across `360×800`, `390×844`, `412×915` mobile and `1280×900` desktop viewports plus Gujarati browser `page.reload()` persistence check; visually compared `build/browser-qa/before/` vs `build/browser-qa/after/` (`home-360`, `home-412`, `home-1280`, `gu-home-360`, `gu-reloaded`, `login`, `customers-1280`, `gu-customer`, `gu-job-360`, `gu-more`, `billing`). Full `node tool/web_qa.cjs` passed (`Technician Chrome QA passed` & `Chrome QA passed`) after updating dialog & hero metric locators.
- **Remaining / Blocked:** Physical Android verification (`1.3×` hardware font scaling, system back, camera/GPS/share handoffs) remains `Blocked` (no physical device connected); release keystore (`R-SIZE-1`) and Google Drive OAuth (`R-BAK-6`) remain `Waiting for external setup`.

## Task 10 · Performance, Size & Cleanup · 21 December 2026

Original run. Picker limits, dependency removal, shrink flags and size claims are superseded by the verification below.

- **Backend Optimizations & Cleanup:**
  - Removed detached dead inventory REST wiring (`backend/src/inventory/inventory.controller.ts`, `inventory.module.ts`, `'inventory.manage'` in `roles.decorator.ts`), while preserving `InventoryService` + `inventory.service.spec.ts` and V1 inventory schema/backup tables per `doc/v2-decisions.md`.
  - Added forward-only additive migration `202612210003_service_job_unit_index` (`service_jobs(business_id, ro_unit_id)` index) verified on both an empty PostgreSQL database (all 10 migrations applied cleanly) and the existing populated QA cluster (`127.0.0.1:55483`).
  - Scoped `reports.service.ts` (`nearby`) `history` and `coverage` CTEs to bounding-box matched units/customers (`sites` -> `matched` materialized first); optimized `customers.service.ts` `findAll` to use exact 10-digit B-tree index predicates and skip duplicate `count(*)` queries when page 1 holds all matches.
  - Fixed `backup.controller.ts` (`awaitRequest`) concurrent `requestId` backup polling and `backend/test/backup.cjs` Drive expiration polling race (`driveStatus === 'EXPIRED'`).
  - Verified cleanly via fresh `npm ci`, `prisma validate`, `tsc --noEmit`, `eslint --max-warnings 0`, `prettier --check`, 37/37 unit tests, 6/6 E2E tests, `nest build`, `node test/postgres.cjs`, and uncontended `node test/postgres.cjs --benchmark` (5,000 customers / 8,000 jobs / 10,000 payments, 100 iterations/endpoint):
    - `customers?search=8000000311`: p50 `65.43 -> 50.76 ms` (-22%), p95 `96.16 -> 58.48 ms` (-39%) (`EXPLAIN ANALYZE` 1.174 ms)
    - `customers/:id` profile: p50 `12.23 -> 10.09 ms`, p95 `20.61 -> 12.63 ms`
    - `reports/summary`: p50 `25.30 -> 18.76 ms`, p95 `67.77 -> 23.11 ms`
    - `reports/nearby`: p50 `174.25 -> 30.14 ms` (-83%, 5.8×), p95 `219.83 -> 34.74 ms` (-84%, 6.3×)
    - `reports/finance`: p50 `95.43 -> 82.24 ms`, p95 `111.32 -> 90.62 ms`
- **Mobile Optimizations, Size & Cleanup:**
  - Removed unused `cupertino_icons: ^1.0.8` from `pubspec.yaml` (dropping `CupertinoIcons.ttf` completely, -897 B compressed asset; MaterialIcons icon tree-shaking 99.0%: 1,645,184 -> 17,148 B).
  - Enabled explicit `isMinifyEnabled = true` and `isShrinkResources = true` on Android `release` builds in `mobile/android/app/build.gradle.kts` (while preserving `STERLING_QA=true` `.qa` debug-key gating and the `android/key.properties` production gate).
  - Added Dio `CancelToken` cancellation on superseded `customersListProvider` searches (`api_client.dart`, `customers_repository.dart`, `customers_provider.dart` + regression test in `business_test.dart`), bounded `customerPickerProvider` to page 1 (100 rows max instead of unbounded multi-page fetches), added in-memory caching for `StorageService` access token & language with parallel `restoreSession()` (`auth_provider.dart`), added `authProvider.select` business/auth scoping to `roUnits*` and `techniciansListProvider`, replaced whole-`AuthState` watches with `.select(...)` across 9 screens, invalidated `customerDetailProvider` & `jobDetailProvider` on income/receipt mutations, and added `cacheWidth: 600` to photo thumbnails.
  - Verified cleanly via `flutter clean`, `flutter pub get`, `dart format --output=none --set-exit-if-changed`, `flutter analyze --no-pub` (0 issues), 42/42 unit/widget tests, `isolated_api_test.dart` (passed), debug web build (`--dart-define=API_BASE_URL=... --no-web-resources-cdn`), full Chrome QA (`node tool/web_qa.cjs`, `--analytics`, `--backup`), and 100-iteration headless Chrome benchmark (login -> home `1322.9 -> 1217.3 ms`; 100 tab switches -> only 3 initial GETs, 0 auth calls, 0 errors; 100 rapid searches -> debounced to 1 API call, 0 errors).
  - Android `.qa` build sizes (`STERLING_QA=true`, debug-signed; arm64 `--analyze-size` JSON compared before vs after: largest contributors remain `lib/arm64-v8a` 21 MB [`libflutter.so` 11.58 MB, `libapp.so` ~10 MB], `assets/flutter_assets` 668 KB [`NotoSansGujarati.ttf` 367 KB, `roboto` 181 KB], `classes.dex` 538 KB, `resources.arsc` 209 KB):
    - Debug APK: `202,513,508 -> 170,841,508 bytes` (-31.67 MB clean)
    - Universal Release APK (Task 10 baseline `.qa`): `65,687,608 bytes` vs Split `arm64-v8a` `23,718,086 bytes` (different format, no reduction inferred), `armeabi-v7a` `21,818,842 bytes`, `x86_64` `25,175,906 bytes`, `arm64` `--analyze-size` `23,956,750 bytes`, `.qa` AAB `64,238,603 bytes`
- **Remaining / Blocked:** Production-signed release APKs/AAB require owner `android/key.properties` (`R-SIZE-1`), Google Drive live transfer requires OAuth credentials (`R-BAK-6`), and physical Android device startup/frame/meminfo profiling remains `Blocked` (no device attached: `adb devices` empty).

## Task 10 verification · 21 December 2026

- **Implemented** R-PERF-2 and §18 in e79570c, c361f63, 9a897c2 and 23a47cc. Reviewed the local changes from 28793e0, c07668b and 4c1a636. Replaced five capped dropdowns with a shared recent list, paged search and lookup by selected ID. Cancel older searches and page reads. After a write, refresh affected profiles and jobs and stop sharing reads begun during the write. Protect token reads across logout. Adapted the pre-existing duplicate local cancellation test into distinct picker coverage with the original assertions.
- **Tested** Flutter clean, offline pub get with enforced lockfile, debug web build, format check on changed Dart files, analyzer without issues, 47 tests across nine controlled Flutter files including the isolated API. Windows desktop symlink creation required Developer Mode. The successful dependency run disabled Windows and Linux desktop generation for that process only. No platform files or signing configuration removed.
- **Tested** R-PERF-1/3. Reviewed the query changes and reran `node test/postgres.cjs --benchmark` on isolated PostgreSQL, including local protocol fixtures, generated data and EXPLAIN ANALYZE. At 5,000 customers, 8,000 jobs and 10,000 payments, 100 calls each yielded the following p50 / p95 milliseconds under concurrent build load. Search 97.26 / 128.40, profile 14.20 / 20.93, dashboard 25.32 / 38.03, nearby 52.33 / 63.59 and finance 133.02 / 168.60. No speedup inferred across different loads. Backend unchanged in this review.
- **Tested** R-SIZE-1/2. Release QA builds of d97b4d2 and the corrected application with the same toolchain, STERLING_QA=true, debug signing, matching plugin registration and API_BASE_URL=https://example.invalid/api/v1. Discarded initial baseline lacking GeneratedPluginRegistrant. Both corrected universal APKs have 550,560 compressed classes.dex bytes. Most of the change is native Dart AOT code. Material Icons shrank to 17,452 bytes and Cupertino to 848 before ZIP compression. Retained Gujarati. arm64 libflutter.so is 11,581,856 bytes, libapp.so 10,290,064 bytes. The earlier debug build comparison does not establish a release improvement.

| QA release artifact | Before, bytes | After, bytes | Change, bytes |
|---|---:|---:|---:|
| Universal | 67,235,422 | 67,464,934 | +229,512 |
| arm64 --analyze-size | 23,892,388 | 23,958,060 | +65,672 |
| Split arm64-v8a | 23,653,724 | 23,719,396 | +65,672 |
| Split armeabi-v7a | 21,803,636 | 21,836,536 | +32,900 |
| Split x86_64 | 25,111,548 | 25,242,752 | +131,204 |
| App Bundle | 64,220,404 | 64,305,665 | +85,261 |

- **Waiting for external setup** R-SIZE-1 production signing requires private owner configuration. **Blocked** R-PERF-1 Android runtime, cold/warm start, frames and process memory were not measured during this review because no phone was connected.

- **Tested** R-PERF-1/2 Chrome debug at 390 × 844. Owner and technician journeys passed. Reviewed job and search screenshots. Final `--performance` without Gradle builds, 107 generated customers, 100 warmed tab switches measured by Playwright click through field visibility p50/p95 245/282 ms, zero GETs and zero auth calls. 100 distinct settled phone queries through response body including debounce measured 495/546 ms, 100 GETs and zero auth calls. Verified preselection and switching to another record beyond 100. CDP JS heap bytes after collection before the loop, at 50/100 switches, then 50/100 searches were 37,485,704 / 42,643,176 / 43,122,488 / 44,213,040 / 44,899,196. Growth slowed but memory stability over longer sessions is unproven. Browser heap excludes native Android memory. Stopped loopback API and web servers, leaving the pre-existing isolated PostgreSQL service unchanged.

## Task 12 independent engineering review - 22 December 2026

- **Implemented** bd39a48 request limits (section 16), 3c76eca customer external reference (R-CUST-6), 650b22f GPS notice expiry and historical parts visibility (R-GPS-2, R-DATA-8), 35b906e formatting. The [final audit](sterling-v2-final-audit.md) supersedes older status notes for all 103 IDs and contains screenshots, run commands, artifacts and measurements.
- **Tested** Clean npm ci, Prisma generate and validate, Nest build, typecheck, lint, formatting, 38 unit and 6 HTTP tests. All 11 migrations on fresh recovery databases and linked V1 fixture SQL replay. PostgreSQL workflow and two local restores passed including external reference and photo bytes. No live Drive restore.
- **Tested** Flutter clean and locked offline resolution, 108 Dart files formatted, analysis clean, 48 tracked tests including isolated API. Windows desktop plugin symlinks unavailable. Debug Android and web, QA release APK, splits, bundle, arm64 analysis and release web built. Chrome owner, technician, service-owner, analytics, backup and performance passed.
- **Tested** ADB on Moto g62 QA. Both role logins, customer, paid and partially paid receipts, Gujarati print preview, chooser cancellation, assigned execution, TDS, owner completion, AMC 0/3 to 1/3, reminder, GPS off and Back. Two fixture payments 105025 paise, one allocation 50000 and 13000 outstanding. Debug cold/warm/hot 4070/2172/80 ms. PSS 432298 to 447575 KB across 30 taps. Profile frames not measured.
- **Deferred** R-PERM-1 installation registration exception, remaining design and localization review and full physical field matrix. **Waiting for external setup** compatible signing, production HTTPS, real business values and remote restore. Classification 2, Ready for internal testing.

## 24 December 2026 — browser QA
- **Tested** R-PERM, R-AMC, R-REM, R-NEAR, R-BAK and navigation checks in isolated Chrome. [Browser QA](v2-browser-qa.md) records 21 passing checks, 7 failures, 2 blockers, the 38.98 s denied-link wait and findings F1–F10. Local encrypted download restored into a fresh QA database.
- **Blocked** R-BAK-6 Drive credentials and physical Android handoffs. **Deferred** live UPI scan. No application changes.

## 24 December 2026 — R-LEDGER-1, F3 amount
- **Implemented** Refund and Correction use the remaining amount on the selected payment after prior reversals. Payment retains the outstanding balance.
- **Tested** 6 billing widget/workflow tests, focused Flutter analysis and format, 6 billing service tests and isolated PostgreSQL `--refund-limits` passed. Both flows accepted ₹60 and rejected ₹60.01 without altering earlier entries. See [handoff](v2-handoff.md).

## 24 December 2026 — R-NAV-2/3, R-DASH-2 and R-PERM-2/3
- **Implemented** Shared sign-in guidance, Assigned Work landing label, one Add Technician action, temporary password toggle and owner-only technician profiles with paginated assigned and completed visits.
- **Tested** Focused Flutter analysis and format, 10 widget cases and Chrome using isolated owner and technician sessions. Confirmed role landings, profile access restrictions, business isolation, activation and deactivation. See [handoff](v2-handoff.md).
