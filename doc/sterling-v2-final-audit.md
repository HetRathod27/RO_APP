# Sterling Water Solutions V2 — Final Audit

**Date:** 20 December 2026  
**Branch:** `improvement/sterling-v2` (branched from `c3fe61c` on `improvement/business-reliability`)  
**Readiness classification:** **Ready for internal testing** *(not yet ready for real-business pilot or production deployment due to pending release signing credentials, production HTTPS hosting, offsite Google Drive OAuth setup, and physical-device verification of hardware intents).*

---

## 1. Executive Summary

Sterling Water Solutions V2 upgrades the legacy Sterling RO Management codebase across backend integrity, multi-category product & component tracking, receipt & ledger math, bilingual Gujarati/English UX, nearby customer lookup, and encrypted local backups.

All V2 database changes use additive forward-only migrations (`202612200001_v2`, `202612200002_receipt`, `202612200003_backup_retention`), preserving existing customer, unit, job, and historical inventory tables while removing runtime inventory workflows per §14.

---

## 2. Earlier S10 verification before the continuation

### Backend (`d:\RO\backend`)
| Check | Scope | Result |
|---|---|---|
| `npx prisma validate` | Schema validity | **Passed** |
| `npm run typecheck` (`tsc --noEmit`) | All TypeScript sources | **Passed** |
| `npm run lint` (`eslint --max-warnings 0`) | `src/`, `test/` | **Passed (0 warnings)** |
| `npm run format:check` (`prettier --check`) | `src/**/*.ts`, `test/**/*.ts` | **Passed** |
| `npm test -- --runInBand` | 7 Jest unit suites | **Passed (37/37)** |
| `npm run test:e2e -- --runInBand` | HTTP E2E guards & inventory 404 | **Passed (6/6)** |
| `npm run build` (`nest build`) | Production JS build | **Passed** |
| `node test/postgres.cjs` | Isolated PostgreSQL 16 (`127.0.0.1:55483`) full workflow (auth, RBAC, tenant isolation, sites/GPS, product replacement, photos + interrupted retry + primary + re-upload, AMC concurrency, service income allocation, refunds, backups/tamper/wrong key, activities/components, receipts) | **Passed** (`Last customer page, phone search, summary in ms: 53`) |

### Flutter (`d:\RO\mobile`)
| Check | Scope | Result |
|---|---|---|
| `flutter analyze` | Full Dart project | **Passed (0 issues)** |
| `dart format --output=none --set-exit-if-changed` | S10-modified files (`6` files) / Full `lib/` (`92` files) | **6/6 S10 files clean**; 31 older untouched `lib/` files have pre-existing formatting differences |
| `flutter test` (`unit_test.dart`, `widget_test.dart`, `customer_detail_test.dart`, `business_test.dart`) | Integer paise, phone/date formatting, models, routing, EN/GU key parity (263 keys), Gujarati PDF generation, WhatsApp message, session-expiry redirect, 28 owner + 3 tech routes at `360x740` | **Passed (23/23)** |
| `flutter test --dart-define=ISOLATED_QA=true test/isolated_api_test.dart` | Live isolated NestJS (`127.0.0.1:35483`) + PostgreSQL: concurrent refresh rotation, duplicate phone warning, RO edit, UTC schedule, concurrent payment + refund, GET coalescing, logout | **Passed (1/1)** |
| `flutter build web --dart-define=API_BASE_URL=https://example.invalid/api/v1` | Web release compilation + icon tree-shaking (`MaterialIcons` -98.8%, `CupertinoIcons` -99.4%) | **Passed** (`build/web`) |
| `STERLING_QA=true flutter build apk --debug` | Side-by-side `.qa` debug APK (`com.sterling.sterling_ro.qa`) | **Passed** (`202,324,702` bytes) |
| `flutter build apk --release` | Signing gate check | **Blocked as designed** (`Configure android/key.properties for release signing`) |

---

## 3. Architecture, Schema & Major Changes

### Database & Migrations (`backend/prisma/migrations`)
* `202612200001_v2`: Added `Customer` reference fields, `CustomerAddress` + `LocationHistory`, `ProductCategory` (`RO`, `SOLAR`, `GEYSER`), `ROUnit` replacement chain, `ProductPhoto`, `ProductComponent`, `ServiceActivity` & `JobActivity`, `Payment.type`, `Business.receiptSettings` & `defaultBrand`, `BackupSettings` & `BackupRun`, backfill, and trigram/lookup indexes. (Note: `202612200002_receipt` and `202612200003_backup_retention` follow in the migration sequence; 7 total migrations verified from empty DB and upgrade.)
* **`202612200002_receipt`**: Added `invoices."receiptSnapshot" JSONB` to preserve customer, component, and business setting snapshots at receipt issuance.
* **Inventory retirement (`R-DATA-8`, §14)**: `InventoryModule` detached from `AppModule` and inventory routes return `404`; UI Inventory tab, add/adjust screens, and job-part consumption checks removed. Historical database tables (`inventory_items`, `inventory_adjustments`, `job_part_usages`) remain untouched, and `inventory_repository.dart` / `inventory_item_model.dart` are retained unused at runtime solely so pre-existing untracked `mobile/test/live_backend_integration_test.dart` keeps compiling.

### Security, RBAC & Integrity
* Single capability map in `backend/src/common/decorators/roles.decorator.ts` enforced by `RolesGuard`, `TenantGuard`, and `JwtAuthGuard` (verifies active membership per request so deactivated technicians immediately lose access with `401`).
* No fallback JWT signing secret (`auth.module.ts` requires `JWT_ACCESS_SECRET` ≥ 32 chars).
* `AndroidManifest.xml` sets `usesCleartextTraffic="false"` in main/release builds (overridden `true` in `debug/AndroidManifest.xml` only) and declares only foreground location permissions (`ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`).
* `app_router.dart` includes a `refreshListenable` + `redirect` watching `authProvider.isAuthenticated` so session expiry or logout returns immediately to `/login`.

### Billing, Gujarati PDF & Sharing
* `Business.invoiceSequence` + `requestId` in `mutation_keys` guarantee unique sequential receipts and idempotent creation/payments/income/adjustments.
* `InvoiceModel` + `BillingService` allocate pre-recorded `SERVICE_INCOME` / `ADVANCE` payments cleanly to a later receipt without double-counting collections.
* `PdfReceiptGenerator` rasterizes Noto Sans Gujarati text via Flutter `ParagraphBuilder` (`D7`) so Gujarati conjuncts render without shaping errors, includes technical components, discount/advance/balance, local UPI QR (`am` from integer paise; omitted when balance is 0), Google review QR, and shares via `share_plus` (`XFile.fromData` PDF + bilingual EN/GU message) with `wa.me/91<phone>` fallback.

### Backup & Local Recovery
* AES-256-GCM streamed `.swb` tenant archives with `manifest.json` SHA-256 checksums, master key + one-time owner recovery key (`doc/v2-recovery.md`), daily scheduler, and `backend/test/restore.cjs` operator restore tool verified to restore binary photos and refuse non-empty targets.
* Offsite Google Drive backup (`R-BAK-6`) remains **Waiting for external setup** (awaiting Google Cloud OAuth client credentials and published consent screen).

---

### Task 10 cleanup review

- Removed the unregistered inventory REST controller, module and unused permission. Kept the service and DTOs for tested historical behavior, the V1 Dart client used by a local integration test, models, migrations and backup tables. No inventory routes or stock step returned to the app.
- Replaced five separate customer dropdown implementations with one paginated picker. Removed the hard cutoff that excluded customers beyond page one. The original 100-row cap was introduced during optimization.
- Restored the adaptive back-button font after inspecting the tree-shaken font and build warning. Kept existing platform support, release defaults and signing. No savings are attributed to comparing different ABIs.

## 4. Performance & Size Benchmarks

**Tested** Task 10 QA release comparison with matching plugin registration. Universal APK grew 0.34% from 67,235,422 to 67,464,934 bytes. Split arm64 grew from 23,653,724 to 23,719,396 bytes. See the Task 10 verification in v2-progress.md for all matching formats and caveats. No Android runtime or signing verification in this review.

* **5,000-customer / 8,000-job / 10,000-payment API benchmark (`postgres.cjs --benchmark`, S8–S9 & Task 01):**
  * S8 p50 / p95 (ms): Customer search `23.20 / 27.36`, Customer profile `16.18 / 22.94`, Dashboard summary `22.31 / 30.77`, Nearby search `179.68 / 282.93`, Finance report `25.01 / 48.95`.
  * S9 p50 / p95 (ms): Customer search `42.09 / 65.36`, Customer profile `24.65 / 37.93`, Dashboard summary `37.20 / 50.77`, Nearby search `128.06 / 164.79`, Finance report `52.57 / 62.77`.
  * Post-analytics benchmark (`$env:TEMP/sterling-qa-current-benchmark.log`, verified complete in Task 01): Customer search `26.46 / 36.59`, Customer profile `10.47 / 14.22`, Dashboard summary `26.10 / 32.49`, Nearby search `30.40 / 42.89`, Finance report `4046.52 / 5427.22` (regression introduced by `analytics.ts` correlated queries on 8,000 jobs; scheduled for optimization in Task 05).
  * S10 / Task 01 `postgres.cjs` 1,001-customer check: `53 ms` (S10) and `67 ms` (Task 01) combined for last customer page + phone search + dashboard summary.
* **APK / Build Size:**
  * S0 QA debug APK baseline: `168,925,412` bytes.
  * S10 QA debug APK (`STERLING_QA=true`): `202,324,702` bytes (includes added `geolocator`, `image_picker`, `share_plus`, `NotoSansGujarati.ttf`).
  * Release universal APK, arm64 split APK, and `.aab` bundle sizes: **Not measured / Waiting for external setup** (`android/key.properties` signing keystore not present).
* **Physical device (`Moto G62` in S9):** Cold debug launch `5,668 ms`; owner tabs, session persistence, and Gujarati toggle verified on device in S9. No physical device was connected during S10.

---

## 5. Remaining Gaps, Blocked & Waiting Items

| Item | Status | Reason / What Is Needed |
|---|---|---|
| Release Android signing & size optimization (`R-SIZE-1/2`) | **Waiting for external setup** | Use the existing compatible private signing key and `mobile/android/key.properties`, plus configure production HTTPS `API_BASE_URL` |
| Business settings values (logo, address, phones, UPI ID, review URL, terms) | **Waiting for external setup** | Owner enters real business details in **Settings -> Receipt and payment settings** (never hardcoded in Git) |
| Offsite Google Drive backup (`R-BAK-6`) | **Waiting for external setup** | Create Google Cloud project, OAuth web client (`drive.file`), publish consent screen, implement Drive adapter, and run remote restore drill |
| Physical-device interactive checks (Camera, Gallery, GPS fix & denial prompts, WhatsApp share sheet, PDF print, UPI QR scan, Android system back) | **Blocked** | No physical Android phone connected during S10 |
| Owner catalogues, grouped reports, persistent upload retries | **Implemented** | See doc/v2-progress.md for specific browser and API evidence |
| Remaining untranslated legacy fields, full dashboard coverage and interruption checks | **Deferred** | Additional implementation and regression coverage are needed |
| Existing `ro_service_dev` DB migration | **Note for local dev** | S0–S10 tests ran on isolated port `55483`. Before running the V2 backend against `ro_service_dev`, back up `ro_service_dev` and run `npx prisma migrate deploy` |

---

## 6. Commit History (`c3fe61c..HEAD`)

* `7b73a28` — `docs: record V2 baseline, coverage checklist and design decisions`
* `a7eaa3d` — `billing: migrate product and customer links and allocate service income without rewriting payments`
* `3a5a005` — `api: enforce capabilities, protect product photos and retire inventory routes`
* `6f9ad18` — `mobile: update Sterling branding and replace stock workflows with a billing tab`
* `ae74645` — `customers: paginate search and link references, locations and replacement products`
* `1db36b4` — `jobs: support owner visits, activity snapshots and component history on completion`
* `a93f62d` — `receipts: snapshot memo details, support discounts and advances and render Gujarati payment PDFs`
* `bb09168` — `reports: add tenant-scoped finance, nearby search and foreground location and photo actions`
* `fea0d42` — `backup: verify tenant exports and recover into an empty isolated database`
* `16aa442` — `performance: coalesce pending reads and benchmark five endpoints on 5000 customers`
* `b5ed319` — `qa: exercise expanded billing and visit fixtures and document physical QA`
* `1607c7d` — `photos: support interrupted upload retries, primary photo selection and post-delete re-upload`
* `a5af57c` — `mobile: wire primary product photo selection and WhatsApp PDF receipt sharing`
* `ee31a3c` — `routing: redirect expired or cleared sessions to login with regression test`
* `85e27b8..f668ba5` — `site/catalogue editors, grouped reports, durable upload storage, backup warnings/retention, bundled fonts, chrome QA & customer restore`
* `be0a114` — `jobs: expose open schedule, site details, previous summary and daily visit counts`
* `9420d2c` — `mobile: update owner and technician dashboards, site directions and browser QA`

---

## 7. Local Run Commands (Browser / Development)

Use the isolated run instructions in [v2-handoff.md](v2-handoff.md). Never point QA at a live database.
