# Sterling V2 restart point

Read AGENTS.md, doc/v2-spec.md, doc/v2-sessions.md, doc/v2-progress.md, doc/v2-decisions.md and this file. Use the local branch improvement/sterling-v2 from c3fe61c. Check git status -sb, git diff, git diff --cached and git log -8 --oneline before editing. Preserve both uncommitted work and the six original untracked files. Never pull, reset, clean, push or deploy. No physical device testing in this pass. Use Chrome on loopback.

## Last verified point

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

## Checkpoint after 85e27b8

Tested backend validation, build, formatting, type checks, lint, 37 unit and 6 E2E tests and PostgreSQL workflow including backup age by business. Flutter 25 tests passed including isolated API and pending storage. Use the exact Flutter command above plus test/pending_upload_test.dart. Chrome login, generated outstanding balance and five owner tabs passed with local fonts. Release requires HTTPS, so always use --debug for this HTTP QA build. Serve with python -m http.server 35484 --bind 127.0.0.1 --directory build/web from mobile and run node tool/web_qa.cjs. Rebuild both servers from current source before repeating. Keep recovery keys private and use only generated data. Next verify Chrome catalogue saves, reports, settings, and translation. Inspect the latest git diff before resuming.
