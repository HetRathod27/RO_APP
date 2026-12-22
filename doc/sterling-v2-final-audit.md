# Sterling Water Solutions V2 engineering and release audit

22 December 2026 · improvement/sterling-v2 · **2. Ready for internal testing**

Use generated data only. Both roles completed connected Android workflows. The local ledger and isolated recovery checks passed. Pilot use still requires compatible signing, a stable HTTPS service, offsite recovery proof, business configuration and field acceptance. The role exception for installation registration needs work before relying on independent technician installation.

## Review basis

The local merge base with improvement/business-reliability is c3fe61c. Through 35b906e the comparison spans 62 commits and 197 changed files, +18,926 / −3,918 lines. These counts precede this audit update. The review compared code, migrations, test assertions, generated records, API and UI behavior. It is a risk-based review. A passing suite does not certify every branch, dependency, query or device combination. The local specification and execution rules remain untracked as received. Preserve them for another checkout.

### Architecture and implementation

- Flutter, Riverpod, GoRouter and Dio share a session, account-aware providers and read coalescing. Owner and technician route trees expose different capabilities. NestJS keeps the role map, JWT membership checks, DTO validation, business filtering and transaction boundaries on the server. Flutter receives serialized BigInt amounts and uses integer paise. UTC timestamps are presented on India business days.
- Four baseline migrations plus seven forward migrations add customer sites, product categories and replacement links, photo metadata, location history, activity snapshots, component history, payment allocation, receipt snapshots, retention, manual reminder links, Drive state, a service job unit index and the nullable customer external reference. No historical migration was edited. V1 unit IDs remain valid. Unknowns stay null.
- Inventory routes, module, stock screens, adjustment and job part entry, and provider were retired. The original tables, historical part rendering and tested backend service remain. Legacy Dart models and repository still support the local V1 test. No production inventory module is registered.
- Sharp handles image decoding and reduction. Flutter uses geolocator, image_picker, path_provider and share_plus, plus bundled Roboto and Gujarati fonts. The adaptive Cupertino back icon is still used. No new package in this review. Lockfile installation reported deprecated tooling including ESLint 9 and glob. No comprehensive dependency advisory or license clearance is claimed. No paid maps, payment integration or cloud account was added.

### Findings and changes

| Commit | Status | Resolution |
|---|---|---|
| bd39a48 | Tested | Added missing pre-processing guards. Login allows 20 requests per resolved IP per minute. Photo uploads allow 30 per authenticated user and business per minute. Bounded process memory, expiry and separation tests. Verify proxy address handling and shared-IP behavior before rollout. |
| 3c76eca | Tested | Added the missing nullable customer external reference. Ordinary creation and legacy upgrade leave it empty. Recovery preserves a populated reference. No import UI. |
| 650b22f | Tested | The Android GPS-off Settings message remained across multiple screens. It now expires after eight seconds. Empty visits no longer show a retired stock section. Recorded historical parts remain readable. |
| 35b906e | Tested | Applied Dart formatting to 12 pre-existing differences. All 108 tracked source and test inputs checked again. |

### Verification record

| Area | Status | Evidence and boundary |
|---|---|---|
| Backend | Tested | Clean npm ci --offline --no-audit, Prisma generation and validation, Nest production build, typecheck, ESLint, Prettier, Jest 38/38 across eight suites and HTTP 6/6. HTTP suite uses mocks. The separate PostgreSQL program exercises real HTTP. |
| PostgreSQL 16 | Tested | Verified sterlingv2qa data directory on 127.0.0.1 port 55483. Prisma applied 11 migrations to two fresh recovery targets. Separately replayed the four V1 SQL files, inserted a generated business, customer, unit and job, then applied all seven V2 files with ON_ERROR_STOP. Query returned two sites, normalized phone, original job and unit IDs, Shop unit address and null external reference. Limited fixture, no production migration. |
| Workflow | Tested | backend/test/postgres.cjs --benchmark including reports.cjs and backup.cjs. Membership loss, refresh and access checks, tenant denial, shared phones, installations, photo retry and deletion, job races, component history, ledger allocation, refunds, AMC, reminders, report totals and nearby fixtures. No uncontrolled live test. |
| Flutter | Tested | Flutter clean, offline lock resolution, analyze with zero issues, format check, 48/48 tracked tests with ISOLATED_QA, including isolated API rotation and concurrent mutations. Windows desktop plugin symlink setup failed after package resolution. Android and web compiled with --no-pub. Desktop build excluded. PDF library emitted a Courier Unicode warning. Gujarati uses the bundled raster text path. |
| Chrome | Tested | Loopback debug app, local resources, headless Chrome. Default technician and owner journeys passed twice including rebuilt UI. Separate --service-owner, --analytics, --backup and --performance passed. The specialist runs preceded the last UI and schema fixes. Browser geolocation is a fixture. 45 local screenshots in mobile/build/browser-qa at review time. |
| Android | Tested | ADB-driven touch, keyboard, Back, captures and visual review on physical Moto g62 5G, 1080 × 2400, debug .qa. The existing business package was untouched. These are scripted device checks without independent hand acceptance. |
| Recovery | Tested | Generated tenant export, verification, wrong key, damaged archive, independent recovery-key and master-key restores, counts, external reference, original and thumbnail bytes, nonempty target refusal. Scheduler ticks, retention, OAuth and Drive protocol fixtures ran locally. QA keys are temporary. |
| Remote recovery | Waiting for external setup | No real Google account consent, remote upload, download or remote restore. Automatic offsite backup is unproven. |

### Physical walkthrough and reconciliation

The phone connected by adb reverse to the isolated Nest API. Owner and technician accounts, Test Site, a product and the first assignment were provisioned by API. The owner signed in, created Trial Customer by name and phone, issued a ₹550.25 filter receipt, opened Gujarati A4 print preview, recorded fixture cash, saw zero due and no UPI request, opened the share chooser and cancelled. No external message or payment occurred.

The technician signed in, saw only Test Site, opened product photo choices and GPS-off guidance, started the assigned visit, recorded TDS 110 and notes, completed it and saw no remaining open work. After reinstalling the corrected QA build, session recovery, GPS notice expiry, Back and Gujarati switching were checked. The owner signed in again, recorded ₹500 unbilled cash on that visit, then billed ₹650 less ₹50 plus 5% of ₹600. The ₹630 receipt showed ₹500 paid and ₹130 due. SQL found exactly two payments totaling 105,025 paise and one allocation of 50,000 paise. Owner Reports showed ₹1,180.25 billed, ₹1,050.25 collected, ₹0 unbilled and ₹130 outstanding. A new ₹1,800 AMC moved from 0/3 to 1/3 after the owner scheduled and completed a covered job. Manual reminder save was confirmed.

Billed sales sum receipt totals by issue date. Collections sum signed receipts of money less refunds by payment date, including independent service income. Unbilled income counts eligible unallocated collections. Outstanding sums invoice totals less net allocated payments. Allocation links an existing immutable payment through PaymentAllocation. It never adds another collection. A QR scan cannot mark a receipt paid.

### Screens and screenshots

| Screens | Status | Scope |
|---|---|---|
| Splash, login, registration, settings | Tested | Session restore and expiry, login, registration fixtures, language switch and logout. Account creation on Moto used API. |
| Dashboard shell, owner Home, technician Home, More | Tested | Role-specific tabs, shortcuts, Back, assignment, summary and alerts. |
| Customer directory, add and edit, profile, address form | Tested | Device creation, role filtering, browser site changes, search and pagination. |
| Product detail, add and edit, photos, model and activity catalogue | Tested | Fixture category and replacement flows, browser upload and retry, mobile photo screen. |
| Job list, calendar, create, detail, execution and reschedule forms | Tested | Owner and technician visits, history, service and installation fixtures. |
| Billing list, receipt create and detail, income and payment dialogs | Tested | Real UI over fixture API, partial and paid states, corrections, PDF and share chooser. |
| AMC list, create and detail, reminder list and create | Tested | Device contract and reminder, API limits and browser forms. |
| Technician list and add, business settings and backup | Tested | Widget routes, API membership and browser settings and backup. |
| Nearby, reports and chart details | Tested | Browser fixtures, filters and owner ledger comparison on Android. |

Screenshots are generated fixtures. [Before the GPS and history fix](qa/task12/done.png) and [after expiry](qa/task12/fixed.png) show the same Moto visit. No matching V1 screenshots were captured in this session.

| Owner | Technician | Gujarati |
|---|---|---|
| [Home](qa/task12/owner.png) | [Assignment](qa/task12/tech.png) | [Home](qa/task12/gu-home.png) |
| [Paid receipt](qa/task12/paid.png) | [Allocated receipt](qa/task12/allocated.png) | [Print preview](qa/task12/gu-pdf.png) |
| [Reports](qa/task12/reports.png) | [AMC after completion](qa/task12/consumed.png) | [Chrome installation](qa/task12/installation.png) and [analytics](qa/task12/analytics.png) |

## Performance and release artifacts

Loopback API p50 / p95 in milliseconds. Task 10 is historical context from v2-progress.md. Final sample uses 5,000 customers, 8,000 jobs and 10,000 payments. Runs shared the workstation with other checks. Treat variability as significant.

| Operation | Task 10 | Task 12 final |
|---|---:|---:|
| Search | 50.76 / 58.48 | 71.54 / 119.15 |
| Profile | 10.09 / 12.63 | 11.71 / 13.71 |
| Summary | 18.76 / 23.11 | 20.62 / 25.31 |
| Nearby | 30.14 / 34.74 | 32.03 / 36.51 |
| Finance | 82.24 / 90.62 | 82.70 / 96.35 |

The earlier concurrent-build search sample was 168.26 / 226.56 ms. Recheck search under controlled load before drawing a regression conclusion. Five EXPLAIN ANALYZE samples took 1.192, 0.140, 2.347, 2.377 and 18.465 ms in script order. These are selected statements, not whole requests.

Chrome debug with 107 customers measured 100 switches at 240 / 275 ms with zero GETs, 100 settled searches including debounce at 375 / 438 ms with 100 GETs, and no auth calls. Previous figures were 245 / 282 and 495 / 546 ms. Collected JS heap bytes progressed from 37,252,904 to 42,510,412, 42,882,432, 44,095,000 and 45,097,308. Long-run memory stability is unproven.

Moto debug am start -W reported cold 4,361 and 4,070 ms, warm 2,172 ms and hot 80 ms. Historical S9 debug cold was 5,668 ms. After restart dumpsys meminfo reported PSS 432,298 KB before and 447,575 KB after 30 scripted technician tab taps. Single samples cannot establish a leak. Profile frame times, jank and production startup were not measured.

All paths below are relative to mobile/build. QA only. The first size column is the historical matching pre-Task-10 QA build. No comparable V1 release set was available. The historical S0 debug APK was 168,925,412 bytes and the Task 12 debug APK was 170,971,722 bytes.

| Format | Earlier bytes | Task 12 bytes | File |
|---|---:|---:|---|
| Universal QA release | 67,235,422 | 67,464,934 | qa-universal.apk |
| Arm64 analysis | 23,892,388 | 23,958,060 | qa-analyzed-arm64.apk |
| Arm64 split | 23,653,724 | 23,719,396 | app/outputs/flutter-apk/app-arm64-v8a-release.apk |
| Armv7 split | 21,803,636 | 21,836,536 | app/outputs/flutter-apk/app-armeabi-v7a-release.apk |
| x86_64 split | 25,111,548 | 25,242,752 | app/outputs/flutter-apk/app-x86_64-release.apk |
| Bundle | 64,220,404 | 64,303,631 | app/outputs/bundle/release/app-release.aab |

Arm64 analysis attributed about 21 MB compressed to native libraries. Decompressed Dart AOT symbols accounted for 10 MB including Flutter 3 MB, image 800 KB, application 762 KB and Flutter localizations 426 KB. These figures overlap. The generic app-release.apk now contains the arm64 analysis build. Use the named universal copy. Android QA runtime used app/outputs/flutter-apk/app-debug.apk. Web debug and release outputs are web and web-qa-release. Release-format builds deliberately target https://example.invalid/api/v1 and are unsuitable for use with data. Android builds used the QA debug signing configuration. The device workflows preceded the formatting-only commit. No production-signed output or deployment.

## Requirement register

Status applies to the specific evidence stated in each row. Scope limits in the last column remain open. See the corresponding IDs in [progress](v2-progress.md) for source paths. This register supersedes earlier broader claims.

| Requirement | Status | Evidence and remaining scope |
|---|---|---|
| R-PERM-1 | Tested | PostgreSQL denied owner actions and cross-tenant reads. Assigned installation registration exception remains absent. |
| R-PERM-2 | Tested | Role redirects, expiry, membership deactivation and technician UI checks. |
| R-PERM-3 | Tested | Assignment filters and restricted customer projections. Phone showed Test Site only. |
| R-DATA-1 | Implemented | Domain queries use tenant scope. Global identities and refresh sessions are exceptions to literal per-table wording. No exhaustive query proof. |
| R-DATA-2 | Tested | Upgrade preserved legacy site, distinct unit address and linked job. |
| R-DATA-3 | Tested | Shared phone warning and subsequent save. |
| R-DATA-4 | Tested | Replacement keeps predecessor and service history. |
| R-DATA-5 | Tested | Nullable legacy records and required installation fields. |
| R-DATA-6 | Implemented | Search and spatial indexes plus unit lookup. Plans sampled, full index coverage not certified. |
| R-DATA-7 | Tested | Eleven migrations from empty and V1 SQL replay with linked fixture. |
| R-DATA-8 | Tested | Inventory tables retained. Endpoint 404 and history checks. |
| R-BRAND-1 | Implemented | New display label and mark. Legacy names remain in development metadata and internal identifiers. |
| R-BRAND-2 | Implemented | Provisional mark. Owner artwork still needed. |
| R-DS-1 | Implemented | Shared components exist. Inline dimensions and text styles remain in visit details. |
| R-DS-2 | Implemented | Route and control coverage below. No exhaustive measurement of every control. |
| R-DS-3 | Tested | Gujarati shaping and English rendering. Font weight minimization not audited. |
| R-NAV-1 | Tested | Five owner destinations on Android and Chrome. |
| R-NAV-2 | Tested | More menu and owner management routes. |
| R-NAV-3 | Tested | Technician tabs, settings and visit actions. Restricted route tests. |
| R-NAV-4 | Tested | Android Back returned to Home and exited. Chrome repeated tab navigation. |
| R-DASH-1 | Tested | Owner summaries, shortcuts, filtered work and backup age. Recent list is visit-based. |
| R-DASH-2 | Implemented | Assigned work, call and directions. Start, completion and rescheduling are on visit detail. |
| R-DASH-3 | Implemented | Owner aggregates and scoped open-job list for technician. Different endpoints. |
| R-CUST-1 | Tested | Search, pagination, older selection and stale request tests. |
| R-CUST-2 | Tested | Name and phone creation on device. Normalization and duplicate checks via API. |
| R-CUST-3 | Tested | Archive, restore and filtering fixtures. |
| R-CUST-4 | Implemented | Profile, product cards and history. Legacy completion prompt not established. |
| R-CUST-5 | Tested | Referral fields exercised with customer fixtures. |
| R-CUST-6 | Tested | No-product customer and nullable external reference. Round trip verified. |
| R-ADDR-1 | Tested | Separate shop and home sites with unit links. |
| R-PROD-1 | Tested | Category validation and site links. Installation fixtures cover required metadata. |
| R-PROD-2 | Tested | Prior machine and replacement links. |
| R-PROD-3 | Tested | Product and customer photo views and specifications. |
| R-MODEL-1 | Tested | Catalogue editor, model state and product snapshot checks. |
| R-PHOTO-1 | Tested | Installation completion requires a ready photo. |
| R-PHOTO-2 | Tested | Chrome picker and retry, API primary and deletion checks. Phone opened photo screen only. |
| R-PHOTO-3 | Tested | Content checks, resizing, interrupted uploads and retry fixtures. Cleanup timer inspected. Private no-store response. |
| R-PHOTO-4 | Tested | Thumbnail views and persistent retry storage. One pending upload per user, tenant and product. |
| R-PHOTO-5 | Tested | Restored original and thumbnail bytes. |
| R-PHOTO-6 | Deferred | Optional before and after visit photos are future scope. |
| R-GPS-1 | Tested | Browser fixture captured coordinates. No physical fix. |
| R-GPS-2 | Tested | GPS off on Moto and transient Settings action regression. Permission branches still need device coverage. |
| R-GPS-3 | Tested | Updated location and audit history fixtures. |
| R-GPS-4 | Tested | Manifest check and single foreground request. |
| R-GPS-5 | Implemented | External actions present. Missing-coordinate behavior and Maps fallback need a device drill. |
| R-JOB-1 | Tested | Installation, service and repair workflows. Status transitions and history. |
| R-JOB-2 | Tested | Owner execution without assignment. |
| R-JOB-3 | Tested | India calendar and scheduling against non-India Chrome timezone. |
| R-JOB-4 | Tested | Completion retries and races checked against PostgreSQL. |
| R-JOB-5 | Implemented | Manual reminders and service dates. Relative age on every surface not established. |
| R-ACT-1 | Tested | Owner activity editing, ordering and category scope. |
| R-ACT-2 | Tested | Checklist selection, free text and historical snapshot. |
| R-COMP-1 | Tested | Separate RO values and flags. Technician entered TDS 110. |
| R-COMP-2 | Tested | Component history and copied receipt values. |
| R-BILL-1 | Tested | Receipt fields and settings under fixtures. Real identity and signature pending. |
| R-BILL-2 | Tested | PDF generation and Moto Gujarati A4 preview. Physical print and all row boundaries unverified. |
| R-BILL-3 | Tested | Receipt wording and percentage tax. No statutory claim. |
| R-BILL-4 | Tested | Tenant sequence, retries and uniqueness checks. |
| R-BILL-5 | Tested | Snapshot, corrections and refund history. |
| R-LEDGER-1 | Tested | Independent income allocated once. Concurrent payments, advances, refunds and reversals. |
| R-LEDGER-2 | Tested | Owner-only money actions and technician denials. |
| R-LEDGER-3 | Implemented | Payment actors, snapshots and correction history. Full before and after coverage for every discount unproven. |
| R-QR-1 | Tested | Fixture settings validation. Owner configuration outstanding. |
| R-QR-2 | Tested | Integer-paise URI and paid suppression. No scanner interoperability claim. |
| R-QR-3 | Tested | Local QR generation and receipt amount label. No bank app launched. |
| R-QR-4 | Tested | Review URL validation and rendering. No review submitted. |
| R-WA-1 | Tested | Generated PDF and Android chooser. Recipient handoff and delivery untested. |
| R-WA-2 | Implemented | File sharing and text fallback. Missing-app path untested on Moto. |
| R-AMC-1 | Tested | Contract links, dates, allowance, history and cancellation fixtures. |
| R-AMC-2 | Tested | Concurrent completion, invalid product, expiry and exhausted allowances. |
| R-REM-1 | Tested | Manual linked reminders, lifecycle and filters. |
| R-NEAR-1 | Tested | Fixture location and selected address modes. |
| R-NEAR-2 | Tested | Decimal radius and presets. |
| R-NEAR-3 | Tested | Scoped bounding box, distance order and paging. |
| R-NEAR-4 | Tested | Result details and action controls. External intents excluded. |
| R-NEAR-5 | Tested | Service gap, pending and AMC filters. |
| R-NEAR-6 | Tested | Straight-line labels and missing-coordinate handling. |
| R-NEAR-7 | Tested | Owner access and technician denial. |
| R-NEAR-8 | Tested | Known-distance, boundary and isolation cases. |
| R-REP-1 | Tested | Ledger summaries and method breakdown in seeded reports. |
| R-REP-2 | Tested | Product counts and rankings. |
| R-REP-3 | Tested | Service counts and repair activity fixtures. |
| R-REP-4 | Tested | Customer groups and acquisition fixtures. |
| R-REP-5 | Tested | Chrome chart, range and ranking workflows. |
| R-REP-6 | Tested | Known totals asserted in reports.cjs. Does not prove every possible grouping. |
| R-BAK-1 | Tested | Encrypted tenant export and scheduler tick. |
| R-BAK-2 | Tested | Verification, tampering and wrong-key rejection. |
| R-BAK-3 | Tested | Two separate empty targets and overwrite refusal. |
| R-BAK-4 | Tested | Retention and storage fixtures. |
| R-BAK-5 | Tested | Chrome owner backup controls, settings and history. |
| R-BAK-6 | Waiting for external setup | Drive adapter and local protocol fixtures only. Real authorization and remote recovery required. |
| R-BAK-7 | Implemented | Operator recovery guide present. |
| R-BAK-8 | Tested | Isolated recovery with count, customer reference and file comparisons. |
| R-L10N-1 | Implemented | Bilingual keys and tested routes. Exhaustive dynamic message coverage unproven. |
| R-L10N-2 | Implemented | Native Gujarati terminology review still needed. |
| R-L10N-3 | Tested | Runtime switch on Moto and browser. Restart persistence needs final device confirmation. |
| R-L10N-4 | Tested | Key parity and compact English and Gujarati widget runs at 1.0 and 1.3. |
| R-L10N-5 | Tested | Gujarati PDF generation and Android print preview. Owner proofreading pending. |
| R-PERF-1 | Tested | API, Chrome, launch and memory samples below. Profile frame timings absent. |
| R-PERF-2 | Tested | Coalescing, stale search cancellation, session reset and invalidation tests. Full disposal audit incomplete. |
| R-PERF-3 | Tested | Benchmark and sampled SQL plans. Connection pool and sustained concurrency need sizing. |
| R-SIZE-1 | Tested | Comparable QA formats below. Original V1 release baseline incomplete. |
| R-SIZE-2 | Tested | Icon tree shaking, splits, bundle and retained Gujarati assets. Optimized runtime unverified. |

## Local run instructions

Use PowerShell, Node 20 or later compatible with the lockfile, Flutter with Dart 3.12 or later within the SDK constraint, Android SDK, JDK 17, PostgreSQL 16, Python, Chrome and the local Playwright Core installation. Windows desktop plugin symlinks may require Developer Mode. Start the existing disposable cluster only if stopped. Use a log outside its data directory.

```powershell
Set-Location D:\RO\backend
$pg = 'C:\Program Files\PostgreSQL\16\bin'
$qa = "$env:TEMP\sterlingv2qa"
& "$pg\pg_ctl.exe" -D $qa status
# If stopped, run the following command
# & "$pg\pg_ctl.exe" -D $qa -l "$env:TEMP\sterling-task12.log" -o "-h 127.0.0.1 -p 55483" start
$env:DATABASE_URL = 'postgresql://roqa@127.0.0.1:55483/postgres'
$actual = & "$pg\psql.exe" -Atc 'show data_directory' $env:DATABASE_URL
if (!$actual -or (Resolve-Path $actual).Path -ne (Resolve-Path $qa).Path) { throw 'Wrong QA cluster' }
$env:JWT_ACCESS_SECRET = [guid]::NewGuid().ToString('N')
# Stop any previous QA API before replacing its Prisma client
npm.cmd ci
npx.cmd prisma generate
npx.cmd prisma validate
npx.cmd prisma migrate deploy
npm.cmd run build
node test/postgres.cjs --serve
```

Leave the loopback API terminal open. The QA launcher creates ephemeral keys, disables background scheduling and listens on 35483. Use a disposable owner via Register, then More → Technicians to create a technician. Create a customer and product as owner, schedule and assign a job, then log out and log in as the technician. No fixed test password. To reproduce SQL benchmarks run node test/postgres.cjs --benchmark in a second backend terminal with the same verified database URL. For isolated recovery follow [the recovery guide](v2-recovery.md). Never restore into the source database.

```powershell
Set-Location D:\RO\mobile
flutter pub get --offline
$env:STERLING_QA = 'true'
$api = '--dart-define=API_BASE_URL=http://127.0.0.1:35483/api/v1'
flutter build apk --debug --no-pub $api
$apk = 'build/app/outputs/flutter-apk/app-debug.apk'
$aapt = (Get-ChildItem 'D:/Development/Android/build-tools/*/aapt.exe' | Select-Object -Last 1).FullName
$identity = & $aapt dump badging $apk | Select-Object -First 1
if (!$identity.StartsWith("package: name='com.sterling.sterling_ro.qa'")) { throw 'Wrong APK' }
adb devices -l
adb reverse tcp:35483 tcp:35483
adb install -r $apk
adb shell am start -W -n com.sterling.sterling_ro.qa/com.sterling.sterling_ro.MainActivity
flutter build web --debug --no-pub --no-web-resources-cdn $api
python -m http.server 35484 --bind 127.0.0.1 --directory build/web
```

Open http://127.0.0.1:35484 in Chrome. To run the browser fixtures from a separate mobile terminal set `$env:NODE_PATH="$env:TEMP\sterling-browser-qa\node_modules"` and run `node tool/web_qa.cjs`. For Flutter run `flutter test --no-pub --dart-define=ISOLATED_QA=true (git ls-files test/*_test.dart)`. Do not run the untracked live test. Stop the two foreground servers with Ctrl+C and remove only the QA reverse rule with `adb reverse --remove tcp:35483` after testing.

## Release gates and next checks

1. **Waiting for external setup** Supply the compatible owner signing key and untracked android/key.properties, increment versionCode above the installed release, retain com.sterling.sterling_ro and unset STERLING_QA for a production build. Verify certificate continuity and update behavior using disposable devices. QA manifest inspection found Sterling Water Solutions 1.0.0+1, internet, coarse and fine location, no background location or broad media permission. Release configuration disallows cleartext and checks for HTTPS.
2. **Waiting for external setup** Configure an always-on HTTPS API, trusted proxy policy, restricted origins, private database, durable photo and archive volumes, monitored storage, JWT_ACCESS_SECRET and STERLING_BACKUP_KEY. Follow [recovery](v2-recovery.md) for key custody, Google Drive API, drive.file OAuth, GOOGLE_DRIVE_CLIENT_ID, GOOGLE_DRIVE_CLIENT_SECRET and GOOGLE_DRIVE_REDIRECT_URI ending in /api/v1/backups/drive/callback. Verify a real scheduled upload, download, isolated restore and photo comparison before pilot.
3. **Waiting for external setup** Owner enters verified identity, contact details, terms, signature, UPI ID, payee name and review URL in receipt settings. Confirm artwork and Gujarati phrasing. Test the amount and destination on a second device without paying or posting a review.
4. **Deferred** The §2 role table allows technician registration during an assigned installation. ROUnitsController currently gates creation with owner-only products.manage. Use owner preregistration in internal testing. Implement a narrowly job-scoped workflow with assignment, tenant, product and replay tests before enabling this exception. Do not give technicians general catalogue access. Dashboard actions, design token coverage and legacy prompts also need a final pass.
5. **Deferred** Complete manual field verification of GPS fix, low accuracy, denial and timeout, app settings, camera capture and picker return, failed uploads after process death, dialer, Maps fallback, WhatsApp availability, physical printing, scan behavior and profile-mode long sessions on a lower-memory phone. GPS was off on the Moto. Private gallery, live calls, messaging, payments and public reviews were excluded. Physical coverage is partial. Repeat signed release acceptance and offsite recovery before production.

## Local implementation history

The following commits are in chronological order from c3fe61c through 35b906e. The audit commit itself follows this list.


```text
7b73a28 docs: record V2 baseline, coverage checklist and design decisions
a7eaa3d billing: migrate product and customer links and allocate service income without rewriting payments
3a5a005 api: enforce capabilities, protect product photos and retire inventory routes
6f9ad18 mobile: update Sterling branding and replace stock workflows with a billing tab
ae74645 customers: paginate search and link references, locations and replacement products
1db36b4 jobs: support owner visits, activity snapshots and component history on completion
a93f62d receipts: snapshot memo details, support discounts and advances and render Gujarati payment PDFs
bb09168 reports: add tenant-scoped finance, nearby search and foreground location and photo actions
fea0d42 backup: verify tenant exports and recover into an empty isolated database
16aa442 performance: coalesce pending reads and benchmark five endpoints on 5000 customers
b5ed319 qa: exercise expanded billing and visit fixtures and document physical QA
1607c7d photos: support interrupted upload retries, primary photo selection and post-delete re-upload
a5af57c mobile: wire primary product photo selection and WhatsApp PDF receipt sharing
ee31a3c routing: redirect expired or cleared sessions to login with regression test
2f6faee docs: update V2 progress matrix and write final S10 audit
06ca85e docs: preserve the Antigravity checkpoint and reproducible isolated checks
85e27b8 operations: manage catalogues and sites and add dated product, visit and customer reports
b6bcc13 photos: persist interrupted uploads by business, user and product
02af288 dashboard: flag missing or stale verified backups by business
8f630dd backups: configure tenant retention and export verified archives
b62b361 web: bundle offline fonts and fix tab transitions and async refresh errors found in Chrome
f668ba5 customers: restore archived customers and verify their outstanding balance is preserved
be0a114 jobs: expose open schedule, site details, previous summary and daily visit counts
9420d2c mobile: update owner and technician dashboards, site directions and browser QA
72b6edc docs: reconcile Task 01 baseline, finance benchmark and Tasks 02-12 checklist
19fa6aa permissions: scope technician customers, products, site photos, GPS and token revocation
6ac4d65 mobile: complete technician permitted customers, job execution actions and UI route guards
581137e docs: record Task 02 technician workflows, permissions and handoff
dae6053 dashboard: complete owner metrics, quick actions, filtered lists and navigation state
1569745 docs: record Task 03 owner dashboard, navigation state and handoff
7585442 products: expose unit site in owner customer detail and validate unit edits
e506d98 mobile: enhance customer profile, unit replacement/edit, GPS accuracy and photo retry UX
e1f572f docs: record Task 04 customer, product, GPS and photo reload verification
16df214 service: validate manual reminder links, order activities and guard concurrent AMC visits
10fd8df mobile: support unscheduled work, India time, AMC history and editable manual reminders
4b21cc3 qa: exercise owner and technician service, AMC, reminder and activity workflows in Chrome
c249ba7 docs: record Task 05 service workflow evidence and handoff
3c6a00d billing: expose unallocated income, product snapshot, tax %, signature and corrections
5ed0dae mobile: complete billing creation, linked income, QR/PDF memos, ledger corrections and Chrome QA
20fb262 docs: record Task 06 billing, PDF/QR and Chrome verification
b140f6f reports: aggregate nearby service history and classify sales with fixture coverage
8a425a1 mobile: show nearby visit details and make sales charts navigable at phone widths
b2287f9 qa: exercise nearby actions and analytics ranges in mobile-width Chrome
d16eb13 docs: record Task 07 evidence and handoff
80e44a9 backup: add tenant Drive OAuth, verified transfers, retry queue and recovery drills
05ec07c mobile: show owner backup history, Drive controls and encrypted downloads
748dae1 docs: record recovery drills, Drive setup and Task 08 handoff
bce13c6 design: establish Sterling water palette, mark, responsive desktop shell and full EN/GU localization
f8a5ebd mobile: redesign all screens to design tokens, localize errors/forms and verify 1.3x and responsive QA
d97b4d2 docs: record Task 09 visual redesign, localization and Chrome verification
28793e0 perf: scope nearby/search queries, index roUnitId, remove dead inventory wiring and fix backup race
c07668b mobile: remove cupertino_icons, enable R8 release shrink, cancel stale searches and optimize providers
4c1a636 docs: record Task 10 performance benchmarks, APK size comparisons and handoff
e79570c mobile: guard session reads and refresh balances after concurrent writes
c361f63 android: preserve adaptive back icon and original release optimizer settings
9a897c2 customers: search beyond recent entries in five forms and test cache races
23a47cc qa: measure 100 tab switches and completed customer searches in Chrome
b32ef89 docs: correct Task 10 size comparisons and record verification handoff
bd39a48 security: limit login and photo upload requests before expensive processing
3c76eca customers: preserve optional external references through backup and recovery
650b22f mobile: expire GPS warnings and show parts only for recorded history
35b906e mobile: normalize tracked Dart formatting for release checks
```
