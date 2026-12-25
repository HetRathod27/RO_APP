# Sterling UI and Chrome review — 25 December 2026

Branch `improvement/sterling-v2`. Reviewed the device findings in sterling-v2-final-audit.md, prior handoff and v2-browser-qa.md. No separate manual findings file was present. Local changes only.

- **Implemented** `995cfa9` updates app_theme.dart, app_colors.dart, responsive_panels.dart, app_shell.dart, login, registration, staff and settings. The same indexed branches move to a rail at 960 px. The debug server form is collapsed.
- **Implemented** `38bd9ce` adds only the existing status to recent visits in reports.service.ts and checks the summary in postgres.cjs. Older API responses still open the visit. No migration, permission change or new request. `da43c3f` updates owner and technician dashboards, service list, Visit Details and machine_thumbnail.dart. Installed photos come from authorized thumbnails only. Without a photo, show the product text.
- **Implemented** `e18ab85` updates invoice list and details, gu_strings.dart and field_reports.dart. Filters wrap, receipt sharing has one entry point, finance totals and Nearby results are grouped and calculation notes expand on demand.
- **Implemented** `a83c5f6` updates customer model, list, profile and picker, AMC screens, visit and reminder forms and RO unit screens. Site selectors wrap long addresses. Coverage displays the expiry and remaining visits. One GPS point has a direct map action, multiple points have site-specific actions. Recent visits show status and service dates follow India days. Last service comes from the profile's ten supplied visits. Earlier service outside that window may be absent.
- **Tested** `8f1f297` adds regressions in mobile/test/business_test.dart and mobile/tool/web_qa.cjs. Chrome on generated loopback data at 360×800 and 1280×900 in English and Gujarati. Run `node tool/web_qa.cjs --ui-after` from mobile for the owner and add `--tech` for the technician. Both passed, including the long address. The owner profile showed Today after completing yesterday's visit. The separate `--service-owner` and `--service-tech` journeys passed at 390×844. The photo upload check uses a generated image. No private machine photographs were used.
- **Tested** 62 Flutter tests in business, unit, service management, customer detail, customer forms, billing workflow, report groups, widget and pending upload suites. Covered compact routes at 1.0× and 1.3× text, resizing both roles and single share/photo actions. Formatting and analysis passed on 29 Dart files. Debug web build passed. Prisma validation, backend type check, ESLint, Prettier, production build, 38 unit tests, 6 HTTP tests and isolated `node test/postgres.cjs` passed.
- **Deferred** Next start on a side-by-side QA Android build. Check the gallery, camera, OS text scaling, keyboard and long Gujarati addresses with the owner. No physical phone or device performance measurements this session.

### Saved Chrome evidence

The [16 selected screenshots](qa/sterling-ui) include [Home before](qa/sterling-ui/before-owner-en-360-home.png) and [after](qa/sterling-ui/after-owner-en-360-home.png), [Customers](qa/sterling-ui/after-owner-en-360-customers.png), [long address](qa/sterling-ui/after-owner-gu-360-schedule.png), [Visit Details](qa/sterling-ui/after-owner-en-1280-visit.png), [Billing](qa/sterling-ui/after-owner-gu-360-billing.png), [Reports before](qa/sterling-ui/before-owner-en-360-reports.png) and [after](qa/sterling-ui/after-owner-en-360-reports.png), [technician phone](qa/sterling-ui/after-tech-en-360-home.png) and [technician desktop](qa/sterling-ui/after-tech-gu-1280-home.png). Full local captures are in mobile/build/browser-qa/ui-after under owner and tech.

# Model images, activity names and Visit Details — 25 December 2026

- **Implemented** Apply migration `202612250001_ro_model_reference` before the API, then update Flutter. Existing models have no image. In More → RO models, select, replace or remove a reference image. Only a 192 px maximum JPEG is retained. The database stores a tenant file key. The owner and assigned installer see thumbnails in the picker. Missing files leave the name usable. Installed photos, registration snapshots and the installation photo requirement stay separate.
- **Implemented** More → Service activities marks English name, Gujarati name and display order as required. Both names remain mandatory. Visit Details places assignment, start, registration, photo, completion, rescheduling or receipt creation near the top according to visit state and role. Contact, location, product, financial and history actions remain available where authorized.
- **Tested** Complete Service already had Pump No., Membrane No., Alk. B12 No., SMPS No., External filter No., Cover, Opener and TDS. Added inline validation for changed TDS readings and Gujarati digit normalization. Invalid input keeps the draft open. The isolated installation test saved all eight values and checked the next visit, including an explicit false checkbox.
- **Tested** Backend production build, types, ESLint, Prettier, 38 unit tests and 6 HTTP tests passed. Prisma validation and migrations on populated and empty isolated PostgreSQL databases. `node test/postgres.cjs --installation` covered owner image changes, invalid files, tenant and role denials, assigned installation, required product photo and replacement history. With RECOVERY_DB set to an empty migrated local recovery database, restored the backup and compared the preview bytes.
- **Tested** 42 Flutter tests across business, service management, unit and pending upload suites, focused formatting and analysis, debug web build. Chrome at 390×844 passed `node tool/web_qa.cjs --model-visits`, `--service-tech` and `--service-owner`. Inspected the picker, required labels, owner and technician next actions, TDS error and completed visit screenshots under mobile/build/browser-qa. All evidence uses generated fixtures only.
- **Deferred** Physical Android gallery, camera and outdoor checks. No device performance measurements.

# Receipt and payment settings — 24 December 2026

- **Implemented** Owners open More → Business Settings → Receipt & Payment Settings. The form groups header, payment and review, and footer fields. Save stays visible while scrolling. Changes apply to new receipts. The business name also refreshes in the current session and stored profile.
- **Implemented** The form submits only changed values. The backend locks the business row and merges them with saved settings. Clearing a field explicitly removes its printed value. Owner capability checks cover reading and writing settings. Ship the backend before this client because older servers expect a full form. No migration.
- **Tested** Chrome at 390×844 using `node tool/web_qa.cjs --receipt-settings` on generated loopback data. Saved, refreshed and reopened the form. Verified business name, address, phone numbers, UPI ID, payee, Google review link, signature and terms in both the API and the form. Inspected screenshots in mobile/build/browser-qa.
- **Tested** Visually inspected the generated one-page English `mobile/build/qa-pdfs/en_memo.pdf` and both pages of `mobile/build/qa-pdfs/gu_multipage.pdf` with PyMuPDF. Legacy names printed as Sterling Water Solutions in both the header and signature. Gujarati text, repeated column headings, contact details, totals, QR blocks and footer were visible. The existing Courier Unicode warning remains. Recreate with `flutter test --no-pub --dart-define=CAPTURE_BILL_PDF=true test/billing_workflow_test.dart` in mobile.
- **Tested** 32 Flutter tests including 360×740 settings at 1.3× text in both languages, other account names and historic snapshots. Focused Dart formatting, analysis and debug web build passed. Backend Prisma validation, build, types, ESLint, formatting, 38 unit tests, 6 HTTP tests and `node test/postgres.cjs --receipt-settings` passed. Generated PostgreSQL tests covered concurrent partial edits, explicit clearing, unchanged issued receipts, foreign businesses and technician denial.
- **Deferred** Physical printing and phone checks. No payment or review was submitted.

# Customer forms and denied links — 24 December 2026

- **Implemented** Customers retains the single owner Add Customer button in both populated and empty lists. Enter a name and mobile for quick creation. Address and referral fields remain optional. Add address on the profile opens Add another address and requires only a street line. Client and server validate lengths, mobile, email and PIN. Gujarati names and digits work. An address retry carries the same request ID after an uncertain network result.
- **Implemented** Fetch Current Address uses foreground GPS and [Photon](https://github.com/komoot/photon#demo-server) with a separate unauthenticated network client. Coordinates are shared only on request. Suggestions fill empty fields including city and PIN when available. Review them before saving. Manual input stays available. Use Save GPS location separately to store coordinates.
- **Tested** Backend `69f6b83` with `node test/postgres.cjs --customer-forms` on the isolated loopback PostgreSQL cluster. Gujarati digits, blank optional fields, malformed creates and edits, site validation, duplicate site requests and technician restrictions passed. Prisma validation, build, types, ESLint, format, 38 unit and 6 HTTP tests passed. No database migration.
- **Tested** Flutter debug web build, focused analysis and format, and 43 tests across customer_forms_test.dart, customer_detail_test.dart, unit_test.dart and business_test.dart. The PDF test printed its existing Courier Unicode warning. Customer detail stops on 401, 403 and 404. Transient errors retain retry handling.
- **Tested** F4 with `node tool/web_qa.cjs --customer-forms`, Chrome at 390×844, web 35484 and API 35483. One 404 each from navigation to the visible unavailable state, 242 ms for an unassigned technician and 273 ms for a foreign-business owner. The previous owner trace recorded 11 reads and 38,977 ms. Both lists showed one Add Customer action. Checked required fields, client and server email errors, PIN feedback, editable Gujarati prefill on both forms, persisted values, and manual save after an empty lookup. Screenshots inspected under mobile/build/browser-qa.
- **Deferred** Physical Android GPS and live Photon availability. The Chrome test intercepts external requests with generated address data. No customer data was sent to Photon.

# Installation registration and replacement — 24 December 2026

- **Implemented** Apply migration `202612240001_installation_site` before the updated API. In Schedule Service Job choose Installation, leave Register during installation selected, choose the customer's site and assign the visit. Existing product scheduling still works.
- **Implemented** Open the assigned visit and select Register product. The customer and site are fixed. Add the product photo through Photos before completion. General registration and replacement remain owner-only. Replace machine defaults to the original site and retains previous photos and visits.
- **Tested** Backend `ffb3dac` and `node test/postgres.cjs --installation` on generated loopback PostgreSQL data. POST `/ro-units/installation/:jobId` rejects another business, another technician's visit, repair, wrong customer or site, replacement and closed visits. Concurrent requests returned 201 and 409 with one product. Completion returned 400 before photo upload and 200 afterward. The second-site replacement kept the original visit and photo on the old machine.
- **Tested** Migration on populated and empty databases, Prisma validation, Nest build, types, ESLint, formatting, 38 unit and 6 HTTP tests. Focused Flutter analysis and format passed. All 23 business_test.dart cases passed including second-site scheduling, replacement and technician registration. Inspected both widget screenshots at 360×740.
- **Deferred** Physical phone repeat with the QA app and generated data, including camera capture. This session used widget rendering and a generated JPEG upload.

# Shared sign-in and technician profiles — 24 December 2026

- **Implemented** One sign-in screen in English and Gujarati with “Register a business” and a hint to use owner-issued technician credentials. Existing role routing keeps owners on Home and labels the technician landing screen and tab Assigned Work.
- **Implemented** More → Technicians has a single Add Technician action in empty and populated lists. The temporary password starts hidden and can be shown or hidden. Tap a card for the owner-only profile at `/technicians/:id`. The menu still activates or deactivates the technician.
- **Implemented** The profile reads the existing owner-only membership endpoint and filters jobs by membership ID. Assigned jobs follow the same open schedule as Assigned Work. Completed services are completed jobs assigned to that membership. Each section pages independently in groups of five. Selecting a row opens visit details. No backend, schema or authentication protocol changes.
- **Tested** Focused Dart format and Flutter analysis passed on 12 files. All 10 selected `business_test.dart` cases passed, covering both roles at 360×740, English and Gujarati, 1.0× and 1.3× text, temporary password visibility, profile content, owner Home and technician route restrictions.
- **Tested** Chrome debug web on loopback 35484/35483 with generated accounts in sterlingv2qa. Separate sessions confirmed Home and Assigned Work, technician creation, both password toggle states, single Add action, profile isolation, opening completed work, page two of assigned work and activation changes. A technician profile link redirected to Assigned Work. API checks returned 403 for technician access, 404 for another business and 401 for the deactivated session.

# F3 refund and correction amounts — 24 December 2026

- **Implemented** F3 amount fix from 9d68af3. In `record_payment_dialog.dart`, Refund and Correction now prefill and validate the selected payment's remaining paise after all linked refunds and corrections, capped at invoice net paid. Exhausted payments are excluded. Changing the reference recalculates the amount. Payment still uses outstanding. No payment-method, schema, server behavior or historical data changes.
- **Tested** `flutter test --no-pub test/billing_workflow_test.dart -r expanded` passed 6/6, including three new widget cases. On a ₹250 invoice, ₹100 less ₹30 refunded and ₹10 corrected leaves ₹60 refundable and ₹190 outstanding. Both modes rejected ₹60.01 and returned −6000 paise for ₹60. Also checked fully paid initialization, exhausted references and switching to ₹20.01. Format check and focused Flutter analysis passed on both changed Dart files. The existing PDF test printed Courier Unicode warnings.
- **Tested** `npm.cmd test -- --runInBand billing.service.spec.ts` passed 6/6. `node --check test/postgres.cjs` and `node test/postgres.cjs --refund-limits` passed in backend against verified loopback sterlingv2qa on 55483 using generated records. For each mode the API rejected 6001 paise (HTTP 400), even with another payment on the invoice, accepted 6000 and rejected one further paise. Earlier ledger rows remained identical. Existing server invoice lock, original-payment and net-paid checks retained.

# Task 12 engineering review - 22 December 2026

Branch improvement/sterling-v2 from c3fe61c. Read [the consolidated audit](sterling-v2-final-audit.md) first. Classification 2, Ready for internal testing.

- **Implemented** bd39a48 auth and photo controllers, request-limit.guard.ts and spec. 3c76eca schema.prisma, 202612220001_customer_external_reference and test/postgres.cjs. 650b22f field_reports.dart, job_detail_screen.dart and business_test.dart. 35b906e formatter-only changes in 12 tracked Dart files. Documentation updates include the audit, progress, decisions, handoff and doc/qa/task12.
- **Tested** Prisma, Nest build, types, lint, format, 38 unit and 6 HTTP tests, SQL upgrade and 11-migration fresh targets, postgres.cjs --benchmark and both isolated restores. Flutter format, analysis, 48 tests, Chrome both roles, service, analytics, backup and repeat use. Physical Moto scripted owner and technician flows, GPS-off fix, ledger, AMC and reminder. All APKs are QA. Release formats and web-qa-release use example.invalid. Use the debug APK for connected testing.
- **Waiting for external setup** signing, HTTPS, real business configuration and live Drive recovery. **Deferred** manual field checks and profile performance. No real messages, payments or deployment. Seven unrelated untracked inputs preserved.
- The section 2 registration exception is covered in the 24 December installation entry above. Repeat the physical checklist from the audit.
- At handoff the isolated API and Chrome server were left on loopback 35483 and 35484 with adb reverse for 35483, QA owner dashboard visible. Check listeners and the sterlingv2qa path first. Stop the QA API before regenerating Prisma on Windows. Session keys are temporary. Do not use the live_backend_integration_test.dart script.

# Task 10 verification handoff — 21 December 2026

Branch `improvement/sterling-v2`. Stop after Task 10. This verification supersedes the earlier Task 10 claims about the first-page cap, dependency removal, shrink settings and size savings.

- **Implemented** e79570c updates api_client.dart, auth_interceptor.dart, secure_storage_service.dart, invoice_detail_screen.dart and job_detail_screen.dart to handle late reads and refresh financial details.
- **Implemented** c361f63 restores the adaptive back-button font in pubspec.yaml and its lockfile, plus the prior Android release defaults in android/app/build.gradle.kts. No new signing setup.
- **Implemented** 9a897c2 adds customer_picker.dart, updates customers_provider.dart, customer_list_screen.dart, service job, AMC, invoice, income and reminder forms, and extends business_test.dart. Reused the duplicate local cancellation case for a pending picker request. The seven unrelated untracked files remain local.
- **Tested** 23a47cc adds `node tool/web_qa.cjs --performance` against the guarded loopback API and debug Flutter web build. Chrome owner and technician QA passed. Verified selection beyond 100 customers from 107 fixtures. Screenshots in the ignored mobile/build/browser-qa directory. Flutter clean, locked dependency resolution, format, analysis, 47 tests including isolated API and generated PostgreSQL workflow/benchmark passed. No uncontrolled live test. This review made no server code changes.
- **Tested** matching QA release APKs, arm64 size analysis, per-ABI splits and App Bundle. The universal APK grew 0.34%. Chrome JS heap increased from 37.5 to 44.9 MB during the repeat-use run. Longer-term stability remains unverified. Exact sizes, Chrome and API results are in doc/v2-progress.md. These APKs use an intentionally invalid API host for measurement.
- **Blocked** physical Android startup, frame timing, memory and runtime verification need a connected QA device. **Waiting for external setup** production signing needs the owner's private signing configuration. Existing Google setup is unchanged.
- Resume only on a new assignment. Read AGENTS.md and doc/v2-task-rules.md, check status and local log, then follow the next user-specified task. For device verification, build side-by-side QA against an isolated reachable API and retain the original installation. No release, push or deployment performed.

# Task 10 handoff — 21 December 2026

Branch `improvement/sterling-v2`. Completed Task 10 (Performance optimization, build size analysis/shrinking, and dead-code/dependency cleanup).

- **Commits added in Task 10:**
  - Backend: removed dead `InventoryModule`/`InventoryController`/`inventory.manage` while retaining `InventoryService` & tests; added additive index `service_jobs(business_id, ro_unit_id)` (`202612210003_service_job_unit_index`); scoped `reports.service.ts` `nearby` CTEs (`174.25 -> 30.14 ms` p50); optimized 10-digit customer search + page-1 count skip (`65.43 -> 50.76 ms` p50); fixed `BackupController` concurrent `requestId` wait and `test/backup.cjs` Drive expiry polling race.
  - Mobile: removed unused `cupertino_icons` (`CupertinoIcons.ttf` omitted), added `isMinifyEnabled = true` & `isShrinkResources = true` in `android/app/build.gradle.kts`, added Dio `CancelToken` cancellation on superseded searches + regression test, bounded `customerPickerProvider` (`page: 1, limit: 100`), added in-memory token/locale caching + parallel `restoreSession()`, added granular `authProvider.select(...)` & financial cache invalidations, and set thumbnail `cacheWidth: 600`.
- **Verified checks (isolated PostgreSQL `127.0.0.1:55483`, Chrome `35483`/`35484`, `.qa` Android):**
  - Backend: empty-DB & seeded migrations (all 10 applied cleanly), `npm ci`, `prisma validate`, `tsc --noEmit`, `eslint --max-warnings 0`, `prettier --check`, 37/37 unit, 6/6 E2E, `nest build`, `node test/postgres.cjs --benchmark` (5,000 customers / 8,000 jobs / 10,000 payments: search `50.76/58.48`, profile `10.09/12.63`, dashboard `18.76/23.11`, nearby `30.14/34.74`, finance `82.24/90.62` ms p50/p95).
  - Flutter & Chrome: `flutter clean`, `flutter pub get`, `dart format` (`0 changed` on touched files), `flutter analyze` (`0 issues`), 42/42 unit/widget tests, `isolated_api_test.dart` (`All tests passed!`), debug web build, `node tool/web_qa.cjs` + `--analytics` + `--backup` (`Technician Chrome QA passed`, `Chrome QA passed`, `Analytics Chrome QA passed`, `Backup Chrome QA passed`), and 100-iteration Chrome benchmark (`loginToDashMs: 1217.3`, 100 tab switches -> 3 initial GETs / 0 auth / 0 errors, 100 searches -> 1 API call / 0 errors).
  - Android `.qa` (`STERLING_QA=true`, debug-signed): debug `170,841,508 B`, arm64 `--analyze-size` `23,956,750 B`, split `arm64-v8a` `23,718,086 B`, `armeabi-v7a` `21,818,842 B`, `x86_64` `25,175,906 B`, `.qa` AAB `64,238,603 B`.
- **Remaining / Blocked items:** Production-signed release APKs/AAB await `android/key.properties` (`R-SIZE-1`), Google Drive OAuth awaits client credentials (`R-BAK-6`), and physical Android device startup/frame/meminfo profiling remains `Blocked` (no device connected). Note `35483` & `35484` daemons were stopped cleanly at Task 10 close.

# Task 09 handoff — 21 December 2026

Branch `improvement/sterling-v2`. Completed Task 09 (Visual redesign, design system migration, branding, and full EN/GU localization), superseding earlier checkpoints below.

- **Commits added in Task 09:**
  - `bce13c6` — `design: establish Sterling water palette, mark, responsive desktop shell and full EN/GU localization` (`app.dart`, `app_localization.dart`, `en_strings.dart`, `gu_strings.dart`, `locale_provider.dart`, `app_router.dart`, `app_theme.dart`, `app_colors.dart`, `date_formatter.dart`, `app_button.dart`, `app_card.dart`, `app_text_field.dart`, `confirmation_dialog.dart`, `status_badge.dart`, `sterling_mark.dart`).
  - `f8a5ebd` — `mobile: redesign all screens to design tokens, localize errors/forms and verify 1.3x and responsive QA` (all feature screens & dialogs under `mobile/lib/features/`, `mobile/test/business_test.dart`, `mobile/tool/web_qa.cjs`).
- **Verified checks (isolated PostgreSQL `127.0.0.1:55483`, API `127.0.0.1:35483`, Chrome `127.0.0.1:35484`):**
  - Flutter: `dart format --output=none --set-exit-if-changed` across 50 modified Dart files (`0 changed`), `flutter analyze --no-pub` (`0 issues`), 42/42 tests passed (`isolated_api_test.dart`, `unit_test.dart`, `widget_test.dart`, `customer_detail_test.dart`, `business_test.dart` including `1.0×`/`1.3×` EN/GU routes at `360×740`, `pending_upload_test.dart`, `service_management_test.dart`, `billing_workflow_test.dart`, `report_groups_test.dart`), debug web build (`build/web`).
  - Chrome QA: `node tool/web_qa.cjs --after` passed (`360×800`, `390×844`, `412×915`, `1280×900` EN/GU + Gujarati `page.reload()` persistence verified; inspected before/after screenshots under `mobile/build/browser-qa/before/` & `after/`). Full `node tool/web_qa.cjs` passed (`Technician Chrome QA passed` & `Chrome QA passed`).
- **Remaining / Blocked items:**
  - Physical Android verification (`R-NAV-4` hardware back, camera/gallery/GPS denial/share/print, device `1.3×` font & outdoor check), Google Drive OAuth (`R-BAK-6`), release keystore/HTTPS (`R-SIZE-1`), and real client image logo (`R-BRAND-2`, replaceable in `SterlingMark`) remain `Blocked` or `Waiting for external setup`.
  - Next remaining work: security/resilience audit, cleanup, Android emulator checks, release signing/size metrics (once keystore provided), and final consolidated `doc/sterling-v2-final-audit.md`.
- **Next action:** On the next assignment, read its explicit scope and `doc/v2-task-rules.md`, run `git status -sb` & `git log -10 --oneline`, preserve the 7 pre-existing untracked files, and reuse the isolated `sterlingv2qa` PostgreSQL (`55483`) cluster.

# Task 08 handoff — 21 December 2026

Branch `improvement/sterling-v2`. Stop after Task 08. This entry supersedes the older backup and retention follow-ups.

- **Implemented** `80e44a9` changes `backend/prisma/schema.prisma`, additive migration `202612210002_backup_drive`, `backend/src/app.module.ts`, `backend/src/backup/{archive,backup.controller,drive,drive.controller}.ts` and `backend/test/{postgres,backup}.cjs`. Per-business encrypted local exports, stronger photo and restore validation, scheduler and retry queue, Drive OAuth and transfer adapter, history, storage and retention. No new dependencies.
- **Implemented** `05ec07c` changes `mobile/lib/features/shell/presentation/backup_screen.dart` and `mobile/tool/web_qa.cjs`. Owner controls in English and Gujarati. See `doc/v2-recovery.md` for the operator and account steps and `doc/v2-decisions.md` for defaults.
- **Tested** Prisma validation, migration on empty and populated QA data, TypeScript, ESLint, format, build, 37 Jest unit and 6 e2e tests. The guarded `node test/postgres.cjs` runner used generated data at 127.0.0.1:55483/postgres. For both drills set RECOVERY_DB and DRILL_DB to two distinct, newly migrated empty sterling_restore_ databases on the same isolated cluster. The first restore used the one-time key. The second used the master key and bytes downloaded from the in-process HTTP fixture. No real Google traffic. Tested explicit concurrent scheduler ticks, quota, partial upload, retries, cleanup, recovery and failure paths. See Task 08 in v2-progress.
- **Tested** Dart format, Flutter analyze, 38 Flutter tests including isolated API, debug web build, `node tool/web_qa.cjs --backup` in Chrome 390×844 using API port 35483 and web port 35484. Inspected `mobile/build/browser-qa/backup-now.png`. The key dialog is excluded from screenshots.
- **Waiting for external setup** Google Drive client configuration, owner's consent, scheduled real upload, remote download and isolated restore. Do not count a connection or fixture as verified cloud recovery. Android device sharing remains unverified. Mobile downloads use memory proportional to archive size.
- **Deferred** Task 09 until explicitly assigned. Resume at the Task 08 documentation commit. Read task rules, status and the next assigned spec sections, inspect local status and log, preserve the seven pre-existing untracked files and avoid uncontrolled live tests. No push or deployment.

# Task 07 handoff — 21 December 2026

Branch `improvement/sterling-v2`. Stop after Task 07. This entry supersedes earlier Nearby, Reports and finance performance follow-ups.

- **Implemented** `b140f6f` in `backend/src/reports/{analytics,reports.service}.ts` and `backend/test/{postgres,reports}.cjs`. Nearby now returns per-machine visit and AMC details with stable paging. Sales classifications, repair activities, monthly gaps and repeat visits use PostgreSQL. No schema changes.
- **Implemented** `8a425a1` in `mobile/lib/features/reports/{breakdowns,field_reports}.dart` and `mobile/test/report_groups_test.dart`. Decimal radius, result actions and report charts. The monthly chart has a separate scroll key to avoid the expansion-state type error caught in Chrome.
- **Tested** `b2287f9` adds `node tool/web_qa.cjs --analytics` under mobile. Use only the isolated loopback API on 35483 and Flutter web build on 35484. Chrome 390×844 covered GPS simulation, site origin, radius edge, captured external links, scheduling prefill, all date presets and a custom range, rankings, monthly and distribution charts. Local screenshots in `mobile/build/browser-qa`.
- **Tested** backend Prisma validation, tsc, lint, format, production build, 37 unit and 6 e2e tests, guarded `node test/postgres.cjs` including exact report assertions, and separate `--benchmark` run. Flutter format, analysis, 38 tests including isolated API and compact English/Gujarati widgets, debug web build. See Task 07 in v2-progress for totals and timings and v2-decisions for definitions.
- **Waiting for external setup** real GPS, dialer, WhatsApp and navigation handoff on Android. No phone connected. No known remaining Task 07 browser failures.
- **Deferred** Task 08 until assigned. Start at the Task 07 docs commit, read task rules and the next assigned spec sections, inspect local status and log, preserve the seven pre-existing untracked files. Do not run the uncontrolled live integration test.

# Task 06 handoff — 21 December 2026

Branch `improvement/sterling-v2`. Completed Task 06 (Billing and financial workflows), superseding older task numbering below.

- **Commits added in Task 06:**
  - `3c6a00d` — `billing: expose unallocated income, product snapshot, tax %, signature and corrections` (`backend/src/billing/*`, `backend/src/tenancy/*`, `backend/test/postgres.cjs`).
  - `5ed0dae` — `mobile: complete billing creation, linked income, QR/PDF memos, ledger corrections and Chrome QA` (`en_strings.dart`, `gu_strings.dart`, `billing_repository.dart`, `invoice_model.dart`, `create_invoice_screen.dart`, `invoice_detail_screen.dart`, `pdf_receipt_generator.dart`, `record_payment_dialog.dart`, `settings_screen.dart`, `mobile/test/billing_workflow_test.dart`, `mobile/tool/web_qa.cjs`).
- **Verified checks (isolated PostgreSQL `127.0.0.1:55483`, API `127.0.0.1:35483`, Chrome `127.0.0.1:35484`):**
  - Backend: `prisma validate`, `tsc --noEmit`, `eslint --max-warnings 0`, `prettier --check`, 37/37 unit tests, 6/6 E2E tests, `nest build`, `node test/postgres.cjs` (`Last customer page, phone search, summary in ms: 159`, `PostgreSQL workflow passed`).
  - Flutter: `dart format` (`0 changed`), `flutter analyze --no-pub` (`0 issues`), 35/35 unit/widget tests (including `test/billing_workflow_test.dart`), `isolated_api_test.dart` (`All tests passed!`), debug web build, sample EN / 2-page GU / paid zero-QR PDF generation & PNG visual inspection (`build/qa-pdfs/pages/`).
  - Chrome QA: `node tool/web_qa.cjs` (`Technician Chrome QA passed` & `Chrome QA passed` — receipt/payment Settings save, unbilled ₹100.00 service income linking banner, multi-item receipt + discount + 10% tax, UPI & Review QRs, partial -> paid UPI QR omission -> ₹50.00 `CORRECTION` regenerating QR, EN/GU share toggle; visually inspected `billing-create.png`, `billing-detail.png`, `billing-correction.png`).
- **Blocked / remaining external or later-task items:**
  - Physical Android printing, WhatsApp share-sheet handoff, camera/GPS denial prompts remain `Blocked` (no physical device connected).
  - Remaining unassigned checklist items: `analytics.ts` finance SQL optimization (`R-PERF-3`), backup retention full-disk usage & Google Drive OAuth (`R-BAK-4/6`), Nearby/Reports browser E2E (`R-NEAR-*`, `R-REP-*`), resilience/security cleanup, emulator checks, and release signing (`R-SIZE-1`).
- **Next action:** On the next assignment, read its explicit scope and `doc/v2-task-rules.md`, inspect `git status -sb` & `git log -10 --oneline`, and reuse isolated `sterlingv2qa` (`55483`). Note the `35483` daemon was stopped cleanly before ending Task 06.

# Task 05 handoff — 21 December 2026

Branch improvement/sterling-v2. The user's Task 05 covers service management, AMC and manual reminders. This checkpoint supersedes older task numbering below.

- 16df214 Implemented backend/src/jobs, amc, reminders and ro-units/catalogue.controller.ts, backend/prisma/schema.prisma, additive 202612210001_manual_reminder_links migration and backend/test/postgres.cjs. Includes transactional activity ordering, reminder link validation, expiry checks and concurrent AMC consumption.
- 10fd8df Implemented mobile/lib/core/utils/date_formatter.dart, features/jobs, amc, reminders, shell/presentation/catalogue_screen.dart and mobile/test/service_management_test.dart. Includes India time, unscheduled visits, repair details, history actors, coverage selection, reminder categories, editing and date groups. Direct-link saves now return to the list.
- 4b21cc3 Tested mobile/tool/web_qa.cjs on local headless Chrome at 390 × 844. Run node tool/web_qa.cjs with --service-owner, --service-owner --history and --service-tech separately using the setup below. Owner tests use a Los Angeles browser timezone and India business dates. Verified photo-backed installation, prefilled repair, AMC consumption and creation, calendar, schedule/assignment/cancellation, saved activity ordering, manual reminder lifecycle, technician service and reschedule request.
- Tested Prisma validation, migration on empty and existing generated data, TypeScript, ESLint, formatting, Nest build, 37 backend unit and 6 E2E tests, full isolated PostgreSQL workflow, Flutter format/analyze, 33 Flutter tests with ISOLATED_QA=true including test/service_management_test.dart, debug web build and manual screenshot inspection. See doc/v2-progress.md for scope and doc/v2-decisions.md for date and history rules.
- Deferred Android checks by user request. Photo checks used generated fixtures. Earlier finance optimization remains separate. Preserve the seven untracked workspace files including doc/v2-task-rules.md. Check the loopback services before restarting. PostgreSQL is the temporary sterlingv2qa cluster only.
- Stop here. On the next assignment read its explicit scope and doc/v2-task-rules.md, run git status -sb and git log -10 --oneline, then use this checkpoint. The existing Task 06 checklist covers backup retention storage and Drive preparation. No Task 06 work was started.

# Sterling V2 restart point

Read AGENTS.md, doc/v2-spec.md, doc/v2-sessions.md, doc/v2-progress.md, doc/v2-decisions.md and this file. Use the local branch improvement/sterling-v2 from c3fe61c. Check git status -sb, git diff, git diff --cached and git log -8 --oneline before editing. Preserve both uncommitted work and the six original untracked files. Never pull, reset, clean, push or deploy. No physical device testing in this pass. Use Chrome on loopback.

## Current checkpoint — Task 04 completed (start next assigned task from checklist)

- **Branch:** `improvement/sterling-v2` (from `c3fe61c`). Preserve the six original untracked files (`AGENTS.md`, `doc/v2-spec.md`, `doc/v2-sessions.md`, `mobile/test/build_full_inventory.js`, `mobile/test/build_ui_inventory.js`, `mobile/test/live_backend_integration_test.dart`) and `doc/v2-task-rules.md`.
- **Commits added in Task 04:**
  - `7585442` — `products: expose unit site in owner customer detail and validate unit edits` (`backend/src/customers/customers.service.ts`, `backend/src/ro-units/dto/update-ro-unit.dto.ts`, `backend/src/ro-units/ro-units.service.ts`, `backend/test/postgres.cjs`).
  - `e506d98` — `mobile: enhance customer profile, unit replacement/edit, GPS accuracy and photo retry UX` (`app_router.dart`, `customer_model.dart`, `customer_list_screen.dart`, `add_edit_customer_screen.dart`, `customer_detail_screen.dart`, `job_detail_screen.dart`, `field_reports.dart`, `ro_unit_model.dart`, `add_edit_ro_unit_screen.dart`, `ro_unit_detail_screen.dart`, `product_photos.dart`, `business_test.dart`, `tool/web_qa.cjs`).
- **Tests verified in Task 04 (isolated loopback `127.0.0.1:55483` PostgreSQL 16, `127.0.0.1:35483` API, `127.0.0.1:35484` Chrome `390x844`):**
  - Backend: `prisma validate`, `tsc --noEmit`, `eslint --max-warnings 0`, `prettier --check`, 37/37 unit tests, 6/6 E2E tests, `nest build`, `node test/postgres.cjs` (`Last customer page, phone search, summary in ms: 85`, `PostgreSQL workflow passed`).
  - Flutter: `dart format` (`0 changed`), `flutter analyze --no-pub` (0 issues), 28/28 unit/widget tests (`unit_test.dart`, `widget_test.dart`, `customer_detail_test.dart`, `business_test.dart`, `pending_upload_test.dart`), `isolated_api_test.dart` (`All tests passed!`), debug web build (`build/web`).
  - Chrome QA: `node tool/web_qa.cjs` (`Technician Chrome QA passed` & `Chrome QA passed` — Gujarati customer create & shared-phone warning, address search, Shop site creation, simulated browser GPS capture `22.3039, 70.8022 (± 18 m)`, RO model + Black chip + replacement with Solar `250 L`, aborted gallery upload persisted across `page.reload()` via Cache Storage and uploaded on `Retry`; visual check on `customer-profile-v2.png` & `product-photos-retry.png`).
- **Known remaining items & blockers:**
  - `analytics.ts` finance CTE regression (`4046.52 / 5427.22 ms` p50/p95 under 8,000 jobs — `R-PERF-3`, Task 05).
  - Localization completeness / Material dialog cleanup / 1.3× text scale (`R-L10N-1/2/4`, `R-DS-1`), full-disk backup byte count (`R-BAK-4`), and multi-page PDF edge cases (`R-BILL-2/3`).
  - Physical Android device checks (`R-NAV-4` hardware back, camera, GPS permission prompts, share/print/Maps handoff, UPI scan), Google Drive OAuth (`R-BAK-6`), release keystore/HTTPS (`R-SIZE-1`), and real business logo/settings (`R-BRAND-2`, `R-QR-1`) remain `Blocked` or `Waiting for external setup`.
- **Next action (start of Task 05):** Inspect `git status -sb` and `doc/v2-progress.md` Task 05 checklist (`analytics.ts` finance SQL optimization + `EXPLAIN ANALYZE` + `node test/postgres.cjs --benchmark`). Ensure any background `35483` server is stopped before running `prisma generate` on Windows.

## Historical checkpoint — Task 03 completed

- **Branch:** `improvement/sterling-v2` (from `c3fe61c`). Preserve the six original untracked files (`AGENTS.md`, `doc/v2-spec.md`, `doc/v2-sessions.md`, `mobile/test/build_full_inventory.js`, `mobile/test/build_ui_inventory.js`, `mobile/test/live_backend_integration_test.dart`) and `doc/v2-task-rules.md`.
- **Commits added in Task 02:**
  - `19fa6aa` — `permissions: scope technician customers, products, site photos, GPS and token revocation` (`backend/src/common/decorators/roles.decorator.ts`, `backend/src/customers/customers.controller.ts`, `customers.service.ts`, `backend/src/jobs/jobs.service.ts`, `backend/src/ro-units/ro-units.controller.ts`, `ro-units.service.ts`, `backend/src/technicians/technicians.service.ts`, `backend/test/postgres.cjs`)
  - `6ac4d65` — `mobile: complete technician permitted customers, job execution actions and UI route guards` (`app_router.dart`, `app_shell.dart`, `technician_dashboard_screen.dart`, `job_model.dart`, `job_list_screen.dart`, `job_detail_screen.dart`, `work_sheet.dart`, `customer_list_screen.dart`, `customer_detail_screen.dart`, `ro_unit_model.dart`, `ro_unit_detail_screen.dart`, `business_test.dart`, `tool/web_qa.cjs`)
- **Tests verified in Task 02 (isolated loopback `127.0.0.1:55483` PostgreSQL 16, `127.0.0.1:35483` API, `127.0.0.1:35484` Chrome):**
  - Backend: `prisma validate`, `tsc --noEmit`, `eslint --max-warnings 0`, `prettier --check`, 37/37 unit tests, 6/6 E2E tests, `nest build`, and `node test/postgres.cjs` (`Last customer page, phone search, summary in ms: 86`, `PostgreSQL workflow passed` — covering owner + tech1 + tech2 + second-business fixtures, permitted customer & product scoping, 403/404 boundaries, GPS & photo upload, WorkSheet completion, reschedule request, deactivation 401 on API/refresh/login, and role-change 401).
  - Flutter & Chrome: `dart format` (`0 changed`), `flutter analyze --no-pub` (0 issues), 26/26 unit/widget tests (`unit_test.dart`, `widget_test.dart`, `customer_detail_test.dart`, `business_test.dart`, `pending_upload_test.dart`), `isolated_api_test.dart` (`All tests passed!`), debug web build, and `node tool/web_qa.cjs` (`Technician Chrome QA passed` & `Chrome QA passed` — verifying technician Home, Services, Permitted Customers tabs, Job Detail Directions/Previous History/Start/WorkSheet/Complete/Request Reschedule, and `#/invoices` redirect back to `/dashboard`).
- **Known remaining items & blockers:**
  - Owner Home metric taps -> exact filtered lists & direct Record Income quick action (`R-DASH-1`) remain pending (address with Task 03 or next owner dashboard pass).
  - `analytics.ts` `finance` query 4.05s p50 / 5.43s p95 regression on 8,000 jobs (`R-PERF-3`, Task 05).
  - Physical Android device checks (`R-NAV-4` back, camera, GPS denial prompts, share/print, UPI scan), Google Drive OAuth (`R-BAK-6`), release keystore/HTTPS (`R-SIZE-1`), and real business logo/settings (`R-BRAND-2`, `R-QR-1`) remain `Blocked` or `Waiting for external setup`.
- **Next action (start of Task 03):** Inspect `git status -sb`, check `doc/v2-progress.md` Task 03 checklist (`R-L10N-1`, `R-L10N-2`, `R-L10N-4`, `R-DS-1`, `R-DS-2`, plus remaining `R-DASH-1` owner shortcuts if assigned), and proceed using isolated PostgreSQL + loopback Chrome. Note `node test/postgres.cjs --serve` (`35483`) and `python -m http.server 35484` were left running; close `35483` before any future `prisma generate` on Windows.

## Historical checkpoint — Task 01 completed

- **Branch:** `improvement/sterling-v2` (from `c3fe61c`, recovered from `f668ba5` handoff).
- **Commits added in Task 01:** `be0a114`, `9420d2c`, `72b6edc`.
- **Benchmark verification (`$env:TEMP/sterling-qa-current-benchmark.log`):** `PostgreSQL workflow passed`, `Last customer page, phone search, summary in ms: 774`; `search p50 26.46 / p95 36.59`, `profile p50 10.47 / p95 14.22`, `dashboard p50 26.10 / p95 32.49`, `nearby p50 30.40 / p95 42.89`, **`finance p50 4046.52 / p95 5427.22 ms`**.

## Historical handoff before Task 01

Use this exact prompt in Antigravity or another editor on D:/RO.

> Continue Sterling V2 on the existing local branch. Start with AGENTS.md and doc/v2-handoff.md. Check git status -sb, git log -10 --oneline, git diff and git diff --cached. Keep all existing changes. Treat uncommitted changes as work in progress and verify them before starting another feature. Read the status matrix and decisions. Use only isolated generated records and loopback Chrome. Never run the untracked live backend test. No device, pull, reset, push or deployment. Implement the first unresolved item below, run its checks, commit only relevant paths and update the checkpoint. Repeat for each remaining item. Document missing external access separately from unfinished implementation.

The local branch contains 85e27b8 for site and catalogue management and report groups, b6bcc13 for retry storage, 02af288 for backup warnings, 8f630dd for encrypted export and retention, b62b361 for offline fonts and Chrome, f668ba5 for customer restore, plus the later job and dashboard work. Use git log for the newest IDs. The six original untracked files are AGENTS.md, doc/v2-spec.md, doc/v2-sessions.md, mobile/test/build_full_inventory.js, mobile/test/build_ui_inventory.js and mobile/test/live_backend_integration_test.dart. They are local to this workspace.

### Remaining work in order

1. Compare R-NAV-3 and R-DASH-2 against the technician shell. It has Home and Services with settings via the toolbar. Add the permitted customer view scoped to assigned work and verify all API boundaries. Execution is inside job details. Recheck owner metric links against their exact filters and add the direct income shortcut.
2. Finish R-L10N-1 legacy labels and validation. Verify 1.3× layouts and apply shared tokens to older screens. Exercise web photo retry after reload and close the gaps in the owner and technician browser coverage. Test interruption, system back, camera, GPS denial, sharing, printing and UPI scanning only when a QA device is authorized.
3. R-BAK-6 requires the Drive adapter, credentials, consent and a real remote restoration drill. Check R-BAK-4 full retained bytes versus the currently shown subset. The QA API generates a different encryption key per process. Generate new accounts after restarting and never use QA exports for real recovery.
4. Repeat the spec audit, benchmark in isolation and update the single final audit before any pilot. Release signing must preserve compatibility. Do not use a replacement key. No production URL or deployment has been authorized.

### Browser run

In mobile, use the debug build below. Start python -m http.server 35484 --bind 127.0.0.1 --directory build/web in a separate terminal. In PowerShell use the following with the test server running. Close that server before Prisma generation on Windows because its DLL is locked while serving.

    $env:NODE_PATH="$env:TEMP\sterling-browser-qa\node_modules"
    node tool/web_qa.cjs
    flutter test --no-pub --dart-define=ISOLATED_QA=true test/isolated_api_test.dart test/pending_upload_test.dart test/unit_test.dart test/widget_test.dart test/business_test.dart test/customer_detail_test.dart

QA screenshots go to mobile/build/browser-qa. The browser denies outbound traffic. The script registers disposable users on port 35483. No real messages, payments or external logins. The earlier notes below are retained for context.

## Historical starting point

Antigravity through 2f6faee added photo actions, file sharing, session redirects and audit. Its status claims are partial. Verify against code. The next changes target model and activity management, registration by address, product rules, complete operational reports, persistent photo retries and browser verification. Commit each tested change and append evidence and the next step here. If interrupted, inspect any uncommitted changes first. Do not overwrite another editor's work.

## Local QA commands

Start at D:/RO/backend in PowerShell. Check the isolated cluster before any writes.

    $env:DATABASE_URL='postgresql://roqa@127.0.0.1:55483/postgres'
    $env:JWT_ACCESS_SECRET=[guid]::NewGuid().ToString('N')
    & 'C:/Program Files/PostgreSQL/16/bin/psql.exe' -c 'show data_directory' $env:DATABASE_URL

Only proceed for the temporary sterlingv2qa cluster. Never use .env defaults. Run npm.cmd ci before using the lockfile, then npx.cmd prisma migrate deploy, npx.cmd prisma generate, npx.cmd prisma validate, npm.cmd run typecheck, npm.cmd run lint, npm.cmd run format:check, npm.cmd test -- --runInBand, npm.cmd run test:e2e -- --runInBand, npm.cmd run build, node test/postgres.cjs and node test/postgres.cjs --benchmark. Use node test/postgres.cjs --serve in its own terminal for Flutter and Chrome. Never restore into the source DB. See doc/v2-recovery.md.

In D:/RO/mobile use flutter pub get, flutter analyze, flutter test --no-pub test/unit_test.dart test/widget_test.dart test/customer_detail_test.dart test/business_test.dart, flutter test --no-pub --dart-define=ISOLATED_QA=true test/isolated_api_test.dart. Do not run the untracked live_backend_integration_test.dart which targets an uncontrolled server. Build with flutter build web --debug --no-pub --no-web-resources-cdn --dart-define=API_BASE_URL=http://127.0.0.1:35483/api/v1 and serve build/web on 127.0.0.1:35484. Test generated fixtures only. Do not send messages or initiate payments.

Offsite restore is mandatory before pilot. No production signing credentials, live Drive setup or production HTTPS host confirmed. No secrets in commits.

## Catalogue and reports checkpoint after 2f6faee

Nest production build and generated-data PostgreSQL workflow passed. New controller under backend/src/ro-units and grouped queries under backend/src/reports. Customer profile offers extra addresses. Product creation selects a site and model and optionally links a replacement. More has model and activity management and Reports includes charts. The first Flutter run passed 23 tests before chart changes. Recheck the final version. Next run browser QA and verify the date filters and catalogue forms, then address durable upload retries, settings and remaining audit gaps. Chrome test driver is mobile/tool/web_qa.cjs. Install playwright-core under $env:TEMP/sterling-browser-qa and set NODE_PATH to its node_modules directory. Run from mobile. The installed Chrome browser is used with generated accounts.

## Historical checkpoint after 85e27b8

Tested backend validation, build, formatting, type checks, lint, 37 unit and 6 E2E tests and PostgreSQL workflow including backup age by business. Flutter 25 tests passed including isolated API and pending storage. Use the exact Flutter command above plus test/pending_upload_test.dart. Chrome login, generated outstanding balance and five owner tabs passed with local fonts. Release requires HTTPS, so always use --debug for this HTTP QA build. Serve with python -m http.server 35484 --bind 127.0.0.1 --directory build/web from mobile and run node tool/web_qa.cjs. Rebuild both servers from current source before repeating. Keep recovery keys private and use only generated data. Next verify Chrome catalogue saves, reports, settings, and translation. Inspect the latest git diff before resuming.

Historical stopping point archived above under Task 01 recovery (`be0a114`, `9420d2c`).
