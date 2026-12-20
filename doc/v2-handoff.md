# Sterling V2 restart point

Read AGENTS.md, doc/v2-spec.md, doc/v2-sessions.md, doc/v2-progress.md, doc/v2-decisions.md and this file. Use the local branch improvement/sterling-v2 from c3fe61c. Check git status -sb, git diff, git diff --cached and git log -8 --oneline before editing. Preserve both uncommitted work and the six original untracked files. Never pull, reset, clean, push or deploy. No physical device testing in this pass. Use Chrome on loopback.

## Current checkpoint — Task 01 completed (start Task 02 next)

- **Branch:** `improvement/sterling-v2` (from `c3fe61c`, recovered from `f668ba5` handoff). Preserve the six original untracked files (`AGENTS.md`, `doc/v2-spec.md`, `doc/v2-sessions.md`, `mobile/test/build_full_inventory.js`, `mobile/test/build_ui_inventory.js`, `mobile/test/live_backend_integration_test.dart`) and `doc/v2-task-rules.md`.
- **Commits added in Task 01:**
  - `be0a114` — `jobs: expose open schedule, site details, previous summary and daily visit counts` (backend DTO, jobs/reports services, `test/postgres.cjs`)
  - `9420d2c` — `mobile: update owner and technician dashboards, site directions and browser QA` (dashboard/jobs UI, null-safe recent visits, scheduled-before-unscheduled sort, `roUnitId` thumbnail guard, sanitized external dial/directions links, explicit `Unscheduled` job detail text, `business_test.dart`, `tool/web_qa.cjs`)
- **Benchmark verification (`$env:TEMP/sterling-qa-current-benchmark.log`):** Confirmed the prior benchmark run completed (`PostgreSQL workflow passed`, `Last customer page, phone search, summary in ms: 774`; `search p50 26.46 / p95 36.59`, `profile p50 10.47 / p95 14.22`, `dashboard p50 26.10 / p95 32.49`, `nearby p50 30.40 / p95 42.89`, **`finance p50 4046.52 / p95 5427.22 ms`**). The `analytics.ts` 4s+ finance latency regression is logged for Task 05.
- **Task 01 checks verified against isolated PostgreSQL (`127.0.0.1:55483`), API (`127.0.0.1:35483`), and Chrome (`127.0.0.1:35484`):**
  - Backend: `prisma validate`, `tsc --noEmit`, `eslint --max-warnings 0`, `prettier --check`, 37/37 unit tests, 6/6 E2E tests, `nest build`, and `node test/postgres.cjs` (`Last customer page, phone search, summary in ms: 67`, `PostgreSQL workflow passed`).
  - Flutter & Chrome: `dart format` across all 10 modified Dart files (`0 changed`), `flutter analyze --no-pub` (0 issues), 25/25 unit/widget tests (`unit_test.dart`, `widget_test.dart`, `customer_detail_test.dart`, `business_test.dart`, `pending_upload_test.dart`), `isolated_api_test.dart` (`All tests passed!`), `flutter build web --debug --no-pub --no-web-resources-cdn`, and `node tool/web_qa.cjs` (`Technician Chrome QA passed` and `Chrome QA passed`).
- **Remaining requirements audit:** Grouped into **Tasks 02–12** in `doc/v2-progress.md`. Physical Android checks (`R-NAV-4`, `R-PHOTO-2`, `R-GPS-1/2`, `R-WA-1`, `R-BILL-2` print), Google Drive OAuth (`R-BAK-6`), release keystore/HTTPS (`R-SIZE-1`), and real business logo/settings (`R-BRAND-2`, `R-QR-1`) remain `Blocked` or `Waiting for external setup`.
- **Next action (start of Task 02):** Inspect `git status -sb`, start isolated servers if needed (or reuse healthy loopback ports `55483`/`35483`/`35484` after verifying `psql`), and begin **Task 02**: add technician **Permitted Customers** view scoped strictly to assigned work (`R-NAV-3`, `R-PERM-1`, `R-PERM-3`, `R-DASH-2`), verify exact Owner Home metric filter links (`R-DASH-1`), and add the direct **Record Income** shortcut.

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
