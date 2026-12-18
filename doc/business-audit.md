# Sterling RO business readiness review

18 December 2026 · improvement/business-reliability · based on e5a6ab8

**Requires further development.** The QA build can be used with synthetic records. Keep the existing reminder system during evaluation. No public rollout, production database migration or merge was performed.

## Evidence boundaries

The previous inventory grouped the product into 29 workflows. Source discovery found 29 screen files including the dashboard role switch and More, one navigation shell, seven reusable dialog files, a login server dialog, two in-page sheets, and platform pickers. The count below includes 167 callback declarations across these files after changes, up from 155. It counts onTap, onPressed, onChanged, onSelected and onSubmitted. Some callbacks repeat per record and some actions live in shared widgets. These counts do not measure tested actions.

Flutter rendered 28 owner route states and three technician states in each language at 360 × 740 with fixture responses. The captures show the first viewport and include separate add/edit forms. The logged-in fixture bypasses normal credential entry. The profile stored for the settings fixture is empty. Captures use Windows Nirmala and Material icons. [English](qa/english.png) and [Gujarati](qa/gujarati.png) contact sheets show the results. [Technician view](qa/technician.png) uses a synthetic visit.

A physical Android device separately ran a debug package with a distinct .qa application ID and the local test API. Login, owner totals, customer list, More and Settings were inspected. Switching to Gujarati, stopping the app and restarting returned to the correct dashboard without another login. One visit today, one open job, one due reminder, one low-stock part and INR 100 outstanding appeared before and after restart. This device pass preceded the last translation, customer profile and submission refinements. [Dashboard](qa/android-owner.png) · [Restart](qa/android-restored.png) · [Customers](qa/android-customers.png).

## Workflow review

The last column is outstanding verification or work. Render evidence alone does not establish persistence, tap behavior, slow-network recovery or device accessibility.

| Area | Observed problem or implemented change | Open checks |
|---|---|---|
| S01 Splash | Waits for storage restoration instead of a 1.2-second timer. Physical restart verified. | Revoked cached profile while offline |
| S02 Login | Existing connection dialog is debug only. One shared token rotation and bounded retry. | Field-level translated errors |
| S03 Register | Owner onboarding tested via live Flutter repository and NestJS. | Invalid form and keyboard behavior |
| S04 Shell and More | Technician sees dashboard and jobs, with settings on dashboard. | Deep-link experience and logout from nested routes |
| S05 Owner | Removed duplicate lifetime totals, misleading monthly label and status breakdown. Shows actionable counts, payments and dates. | Some links open full directories |
| S06 Technician | Replaced welcome banner with ordered visits, call and directions. | Dialer, map handoff, unassigned day |
| S07 Jobs | Owner-only create controls. Technician results scoped on server. | Very large lists and fast filter changes |
| S08 Create job | Dropped unsupported priority, added contract choice, machine validation and UTC submission. | Long dropdowns and interrupted submission |
| S09 Job detail | Corrected issue, technician and used-part fields. Receipt and reminder actions after completion. | Exercise each dialog and repeated transitions on device |
| S10 Schedule | Open jobs sorted chronologically, today and overdue links. | Device timezone outside India |
| S11 Customers | Search debounce, clear control and page traversal. Live search verified. | Search performance on low-memory phones |
| S12 Customer detail | Fixed phone overflow. Replaced duplicate unit action with reminder. Added notes, recent services, balances and contracts. | Linked sheet interactions and full historical paging |
| S13 Customer form | Stored city, email and pincode, explicit nulls, shared-number warning after save. | Duplicate warning when changing an existing number |
| S14 Unit detail | Recent jobs attached per machine. | History older than the latest ten |
| S15 Unit form | Prefills existing values, supports clearing, stores location, omits customerId on PATCH. | Warranty workflow remains absent |
| S16 Inventory | SKU, sale price and adjustment timestamps mapped. Tap item for recent movements. | Purchase costing, longer audit history |
| S17 Part and adjustment | Transactional stock checks, idempotent keyed writes. | Dialog input errors and concurrent device use |
| S18 Technicians | Inactive membership invalidates API access. | Reassignment when staff leave |
| S19 Onboarding | New technician tested. Existing-account linking disabled to prevent silent membership changes. | Verified invitation workflow for existing accounts |
| S20 AMC list | Recognizes expired dates in client. | Upcoming expiry filter and renewal flow |
| S21 AMC detail | Booking carries actual contract and unit. | Cancellation after open bookings |
| S22 AMC form | Optional machine selection, stored contract value. | Long serials and coverage changes mid-booking |
| S23 Ledger | All returned pages read. Payment action available from dashboard. | Dedicated outstanding-only drilldown |
| S24 Receipt form | Restored missing labels. Backend uses integer paise and business counter. | Multi-page receipts and invalid fractional entries |
| S25 Receipt detail | Fixed line totals, method and PDF subtotal. Removed duplicate payment action. | Printer, share chooser and Gujarati PDF fonts |
| S26 Payments | Refund on paid receipt, reference linked, aggregate refund limit. | Reversal review UX and retries across app termination |
| S27 Reminders | Due time shown, status filter, date and time rescheduling, complete and dismiss. | Full title editing and due-window filters |
| S28 Reminder form | UTC due time, links from profile and job, exact matching pending submissions reused. | Similar reminders with changed time, explicit machine linkage |
| S29 Settings | Removed milestone text, hid release server configuration. Physical language persistence verified. | Remaining English hints and validation |

## Code inventory

- confirmation_dialog (2)
- amc_detail_screen (2)
- amc_list_screen (3)
- create_amc_screen (6)
- login_screen (8)
- register_screen (3)
- splash_screen (0)
- create_invoice_screen (4)
- invoice_detail_screen (3)
- invoice_list_screen (3)
- record_payment_dialog (6)
- add_edit_customer_screen (1)
- customer_detail_screen (13)
- customer_list_screen (7)
- dashboard_screen (0)
- owner_dashboard_screen (11)
- technician_dashboard_screen (5)
- add_item_screen (1)
- inventory_list_screen (7)
- adjust_stock_dialog (5)
- create_job_screen (7)
- job_detail_screen (16)
- job_list_screen (5)
- schedule_calendar_screen (1)
- add_job_part_dialog (5)
- assign_technician_dialog (3)
- reschedule_dialog (4)
- transition_reason_dialog (2)
- create_reminder_screen (4)
- reminders_list_screen (6)
- add_edit_ro_unit_screen (3)
- ro_unit_detail_screen (3)
- settings_screen (4)
- app_shell (2)
- more_menu_screen (7)
- add_technician_screen (1)
- technician_list_screen (4)

## Backend and integrity findings

- Removed fallback signing secrets in three places. Startup requires JWT_ACCESS_SECRET of at least 32 characters. Provision high-entropy random bytes. The access guard now checks the current role and active membership. Owner-only guards cover customer and RO directories, reports, billing, AMC, reminders and inventory management. Job access and part use are assignment-scoped for technicians. Financial joins and stock prices are withheld from technicians.
- Replaced stale payment reads with a PostgreSQL invoice row lock, original-payment refund aggregation and one transaction. The existing per-business receipt counter is atomic. Stock adjustments and part use lock stock rows before reading. Part use also locks the job. Money stays in integer paise on the ledger. A client-generated requestId on invoice, payment, adjustment and usage writes prevents reapplying the same operation. Existing callers without keys retain legacy behavior. Conflicts return HTTP 409. Identical in-flight mobile submissions share a Future and ambiguous transport failures retain the key in memory. A process restart loses that retry context.
- Replaced premature AMC deductions with a conditional completion transaction. Both service dates must qualify and the customer and any restricted unit must match. A simultaneous edit may require refreshing the record. Rescheduling clears stale assignment. The previous booking-time rule in D-018 is superseded.
- Exact pending reminder duplicates are serialized by business. New appointment and reminder timestamps use UTC. Date-only installation and contract fields use calendar dates. Earlier timestamps of uncertain origin were left unchanged.
- Dashboard totals use PostgreSQL counts and sums under repeatable read. Previous code loaded individual payments, invoices, contracts and parts. Date windows use India time. List endpoints have stable tie-breakers. The previous pagination report was partly stale because several repositories already recognized items. Remaining pages are now followed, but unfiltered lists still materialize all rows in memory.
- Remaining safeguards include resilient validation for malformed optional fields, translating server errors, review of diagnostic logging and abuse controls, and testing backup restoration. No audit of external infrastructure was performed.

## Verification record

- PostgreSQL 16 cluster on loopback port 55483 with synthetic tenants. Prisma validation, all four migrations starting from an empty database, client generation and schema diff passed. No schema drift. Upgrade with ambiguous existing balances was not fixture-tested.
- Typecheck, Nest build, lint and Prettier passed. Jest passed 37 unit checks and six HTTP checks with mocked database access. The separate PostgreSQL test exercised registration, owner and technician login, two machines, assigned and unassigned jobs, wrong-machine rejection, two competing covered jobs, stock usage, duplicate adjustment rejection, receipts, partial and remaining payment, refunds, reminder, service history, totals, schedule history path, cancellation, tenant separation and deactivation. The race tests check the stored state. There was one successful contender for each scarce resource.
- Bulk fixture contained 1,001 customers, 2,503 jobs and 1,001 items. Final customer page, phone lookup and dashboard summary together took 114 ms on one local run. This is a single sample, with no comparative baseline or phone performance claim.
- Flutter 3.44.8 and Dart 3.12.2 resolved offline. Analyzer passed. 23 tests passed across the five named files below, including the real API test. It exercised concurrent refresh, shared phone numbers, RO changes, timestamp round trip, identical payment submissions, refund and logout. [Generated receipt](qa/test-receipt.pdf) was checked by extracting text. Two filters at INR 100, subtotal 200, tax 5, total 205, net paid 150 and due 55 matched the API. Built-in PDF fonts reported missing Unicode coverage.
- Initial checks caught a splash override failure, phone overflow at 360 logical pixels, missing translation entries and analyzer problems. These were fixed and rerun. 21 missing localization keys and additional form and action labels were supplied. Several messages, examples, filters and dialog strings still need Gujarati review.
- Web release compilation used an intentionally non-routable HTTPS URL. Android release APK and App Bundle attempts both stopped at the missing signing file check. Any earlier release APK in a build folder predates this work. Only the separate debug package should be used in QA. No private signing material was created.
- Pre-existing untracked mobile/test/live_backend_integration_test.dart uses an uncontrolled localhost server and bypasses certificate validation. It and the two untracked inventory scripts were left untouched and excluded from the named test command.

## Running locally

From backend, use the locked dependencies with npm ci on a clean checkout. Configure a private .env with DATABASE_URL for a development PostgreSQL database and a unique JWT_ACCESS_SECRET. Generate one locally with node -e "console.log(require('crypto').randomBytes(48).toString('hex'))". Keep the generated value out of Git. Run npx prisma generate, npx prisma migrate deploy and npm run start:dev. The default API prefix is /api/v1. On Windows use npm.cmd or npx.cmd if PowerShell blocks script shims.

From mobile run flutter pub get. For a USB device run adb reverse tcp:3000 tcp:3000 and flutter run --dart-define=API_BASE_URL=http://127.0.0.1:3000/api/v1. Android emulator and local Web debug defaults are also supported. For the QA APK use port 35483 at both ends and the test server below. Set STERLING_QA=true in the build process environment to use a separate Android debug package. Release requires a real HTTPS API_BASE_URL and private mobile/android/key.properties containing storeFile, storePassword, keyAlias and keyPassword. Use an absolute keystore path or resolve it relative to android/app. Neither this file nor keys belong in Git.

### Repeating isolated checks

Use only a disposable PostgreSQL cluster with a dedicated roqa account on 127.0.0.1 port 55483, database postgres. The harness expects the exact URL below. Keep the cluster inaccessible to other users. Use local isolated authentication and shut it down after testing. The harness inserts synthetic businesses on each run. It never resets a database.

```powershell
# From backend with the disposable database already running
$env:DATABASE_URL='postgresql://roqa@127.0.0.1:55483/postgres'
$env:JWT_ACCESS_SECRET=[guid]::NewGuid().ToString('N')
npx.cmd prisma migrate deploy
npx.cmd prisma generate
npm.cmd run build
npm.cmd run typecheck
npm.cmd run lint
npm.cmd run format:check
npm.cmd test -- --runInBand
npm.cmd run test:e2e -- --runInBand
node test/postgres.cjs
node test/postgres.cjs --serve
```

In a second terminal from mobile run the following. CAPTURE uses Windows Nirmala and saves images and PDFs in build. Omit it elsewhere. Stop the server with Ctrl+C.

```powershell
flutter analyze --no-pub
flutter test --no-pub --dart-define=CAPTURE=true --dart-define=ISOLATED_QA=true test/unit_test.dart test/customer_detail_test.dart test/widget_test.dart test/business_test.dart test/isolated_api_test.dart
```

## Migration review before any pilot

Back up and rehearse on a private clone first. Pause writes and stop old API instances during the upgrade. The first new migration adds nullable sale price and AMC value columns. It reduces counters to completed jobs only where the previous balance equals the total covered booking count. Export and inspect these rows before applying. Matching counts alone cannot establish imported history. Unmatched balances are preserved and require review before completing legacy open jobs. The next migration adds nullable customer contact and machine-location fields. The third adds the mutation key table. Apply the versioned migrations with prisma migrate deploy, regenerate the client, rebuild the API and compare counts and financial sums before opening access. Do not apply the loose prisma/migration.sql snapshot on top of migrations. Rollback needs the pre-upgrade counter snapshot and a compatible application version. Do not restart a booking-time deduction server against reconciled counters.

## Pilot blockers

Complete Gujarati content and PDF font coverage. Verify every dialog, long receipts, real printing and sharing, navigation under failed requests, stale forms and small-device keyboards. Test production-like migration history, large mobile lists, cancellation and contract edits under load, long-running service reminders and time changes. Provision the HTTPS endpoint and signing credentials privately and retest a signed build. Keep customer imports and paid messaging out of this release.
