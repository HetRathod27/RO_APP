# V2 decisions

## 25 December 2026 — Responsive Sterling screens

- Keep the indexed GoRouter branches. At 960 logical pixels the same role-specific destinations move from bottom tabs to a rail. Two related panels can share a row at 720 available pixels. Shorter widths stack them without fixed card heights.
- Show only the installed product's authorized thumbnail on a visit. Do not substitute catalogue pictures for it. With no machine photo, preserve the available product information and photo action.
- The dashboard summary now selects each recent visit's existing status. No additional fetch or authorization change. Customer history displays a completed service's completion timestamp or the terminal update timestamp used in Nearby, then its scheduled time for legacy rows. Compare calendar days in India. Customer detail is still limited to its ten returned visits.

## 25 December 2026 — Catalogue images and service names

- D1 applies to RO model references. Keep a single metadata-free JPEG up to 192 pixels on the longer side in tenant storage. The model holds only its immutable file key. Reuse the existing authenticated catalogue and assigned installation responses to deliver previews. The original is discarded. A catalogue reference can never count as a ProductPhoto.
- R-ACT-1 still requires both names. No documented exception makes Gujarati optional. R-COMP-1 keeps five identifiers, a separate TDS reading and two checkboxes.

S0 · Defaults confirmed for compatibility with the specified stack and local operation. D9 changed by the direct request for immutable allocation records.

| D1 | Photo storage | Files on a server disk volume behind a `StorageService` interface (an S3-compatible adapter can be added later). Database rows hold keys, never image bytes or Base64. Served only through authenticated, business-scoped endpoints. | confirmed |
| D2 | Backup keys | Per-business data key (AES-256-GCM, streamed in chunks) wrapped by a server master key kept in server secrets (never in the database, never on a phone). At setup the owner is shown a recovery key once, to print or store offline. Restore works with either the master key or the recovery key. | confirmed |
| D3 | Backend hosting | Assumed to be an always-on machine the owner controls. The scheduler runs inside the backend with a database lock so only one instance runs a job. If the backend is down, no backup runs; document this. | confirmed |
| D4 | Nearby search | Plain `latitude`/`longitude` columns, bounding-box prefilter on an index, Haversine in SQL, pagination. PostGIS is optional later, not required. | confirmed |
| D5 | Map links | Show location: `https://www.google.com/maps/search/?api=1&query=LAT,LNG`. Directions: `https://www.google.com/maps/dir/?api=1&destination=LAT,LNG`. Open with `url_launcher` in external mode; browser fallback. No API key. | confirmed |
| D6 | Charts | `fl_chart` (or the lightest maintained equivalent). | confirmed |
| D7 | PDF and Gujarati | Spike first (S0): render Gujarati conjunct-heavy sample text with the chosen PDF package and a bundled Gujarati font and check shaping. If shaping is wrong, fallback is to render the receipt with Flutter widgets (correct shaping) and embed it as a high-resolution image in the PDF (text not selectable; document the tradeoff). Do not ship a PDF with broken Gujarati. | confirmed |
| D8 | Receipt numbers | Keep the existing format if one exists. Sequence per business, incremented atomically in the same transaction as invoice creation. Unique constraint on (businessId, number). | confirmed |
| D9 | Ledger model | See §9.2. | changed |
| D10 | Package identity | Keep application id and signing. Change only the display name and branding. QA flavor uses `.qa` suffix. | confirmed |
| D11 | Product brand | Always "Sterling" for this business, stored as a business setting (`defaultBrand`) so other tenants can differ later. Brand input is hidden when the setting is fixed. | confirmed |
| D12 | Backup file layout | `manifest.json` (schema version, business id, counts, SHA-256 per file) + NDJSON per table filtered by `businessId` + photo files, archived and encrypted. Not a whole-database dump. | confirmed |

Receipt photograph, logo, contact details, terms, signature, UPI and review link absent. Use written fields and leave personal settings empty. Offsite restore required before pilot.

D7 test with Noto Sans Gujarati and Gujarati conjuncts including શ્રી and કૃષ્ણ showed separate viramas. Choose Flutter rasterized receipt for correctly shaped text. PDF text will not be searchable. D9 uses separate immutable allocations. Continue using Business.invoiceSequence for D8.

Reuse ro_units for all product categories to preserve V1 IDs and all job and AMC references. Only full positive payments can be allocated. Reject invoices below already collected income.

InventoryModule detached. Historical tables, part display and isolated legacy service tests retained. Received paper memo and payment image after S0. Use its component section, line columns, discount, advance and separate balance. Keep payee configurable. No customer transcription.

Keep the V1 inventory client only for compatibility with the untracked user test. No runtime imports or server routes.

Retain primary address using customer ID for V1 sync. Extra sites keep separate IDs. Store phone digits for display formatting in the client.

Keep legacy serviceType. New kind distinguishes the three forms. Record component deltas in the same transaction as completion.

Separate receipt snapshots preserve issued customer and component values. Keep UPI, payee, contacts, terms and review URL in owner settings only. Never embed a real payee or customer. WhatsApp links cannot guarantee a tappable UPI URI.

Use foreground GPS only. Local camera retries currently last for the screen lifetime. No account or paid maps required.

Use an ordered authenticated stream of NDJSON blocks and binary photo frames with a final hash manifest. Exclude refresh sessions. Restore only into a newly migrated isolated database. Offsite verification remains a pilot blocker.

Optimized QA uses .qa and debug certificate only when STERLING_QA=true. Production signing gate remains. No signing secret available.

Treat debug startup and Android gfxinfo as diagnostics. Production targets require a profile build with a configured server.

## Continuation after Antigravity

Training and QA use loopback Chrome only in this pass. Owners explicitly add preset activities, preserving custom names. Registration snapshots a selected active RO model. Historical units retain free text. Solar capacity choices are 150, 200, 250, 300 and 500 litres. Geysers use only the energy type. Revenue follows the invoice job link. Receipts without a link appear in an unspecified group. Use Flutter CustomPainter for small report charts, with exact values always visible in the labels.

Store one unconfirmed upload per user, tenant and product using private app storage or browser Cache Storage. Keep the original request ID across restarts. A missing verified backup counts as overdue. Debug web QA uses loopback HTTP and bundled fonts. Release HTTPS enforcement remains unchanged.

The installation site overrides the customer's default address for visit directions. The visit schedule uses the India business day and excludes undated jobs. Today's service count covers non-installation visits, including repairs. Recent activity uses the three most recently updated visits of active customers. Backup retention controls use 1–31 daily, 1–52 weekly and 1–24 monthly periods. Policy changes apply when a subsequent backup is verified.

## Task 05 — service management, AMC and manual reminders

The current user request defines Task 05 as service workflows. The earlier finance optimization checklist entry remains separate. A missing appointment is stored as null. Calendar input represents Indian wall time and the API receives UTC. Today includes all pending reminders on the current Indian calendar day, overdue is earlier days and upcoming is later days. The dashboard Due filter combines today and overdue. Closed reminders retain their history. Previous reminders default to General. A visit can supply the product, installation address and customer links. Explicit mismatches are rejected.

Repair diagnosis and work are labelled lines in completion notes so earlier visit readers continue to display them. RO component values remain distinct history records. A covered completion claims the job first and atomically increments the active contract if capacity remains. Two different jobs may consume two available visits concurrently. Rescheduling returns the job to the unassigned schedule. The owner can then assign a technician.

## Task 07 · Nearby and reports · 21 December 2026

- Each matching address shows its active machines individually, or one address row if there is no active machine. The missing-location count is per customer with no saved coordinate pair. Distances use a 6,371 km sphere and the inclusive radius before display rounding. The API allows 1e-9 km numerical slack. The equator regression allows 1 mm error.
- Last service uses completion of regular SERVICE work (updated_at on a terminal job). Repairs and installations stay separate. Elapsed days and strict 3/6/12 calendar-month filters use India dates. Active coverage requires a valid date and unused visits for the machine or customer.
- Installation receipts count as product sales. Service and repair receipts count as service revenue. Unlinked receipts remain visible under Other receipts. Prefer the saved receipt snapshot and use the job for older records. Monthly totals include zero months between billing months. Month selection narrows the current range.
- Area counts use distinct newly acquired customers per area, falling back to city. A customer in two areas counts once in each. Active product distribution reflects today's base. Visit counts use scheduled time or creation time for unscheduled visits.

## Task 08 · Backup and recovery · 21 December 2026

- D1, D2 and D12 remain in force. Export ready photos and thumbnails from the tenant volume, verify their manifest membership and compare writes on restore. Keep the existing archive format. Neither refresh sessions nor backup credentials belong in a restored business. The operator must provision backup keys and authorize Drive again.
- D3 uses a five-minute backend tick, an India-day check inside a PostgreSQL advisory lock and a one-hour delay after local failure. A completed manual run counts for the day. The backup request UUID deduplicates mobile retries. Local storage counts the entire tenant backup directory independently of history pagination.
- Google Drive is optional. Use the standard Node HTTPS and crypto APIs, a web OAuth client, drive.file only, browser-bound PKCE and one-use state. Encrypt the refresh token separately with the server master key and business-specific authenticated context. Never send Google credentials to Flutter.
- Upload state is independent of local verification. Use a durable per-run queue, a 30-minute worker lease, a preallocated Drive ID, resumable chunks and a separate metadata read for size and SHA-256. Retries can restart a session after a process restart. Cleanup follows verification in each location and matches the remote ID and both private app tags. No remote discovery or deletion by filename.
- Remote recovery after server loss uses the owner's direct Drive download and offline key. A connected account or local test adapter is insufficient evidence of an actual offsite recovery.

## Task 10 · Performance, Size & Cleanup · 21 December 2026

- Remove detached `InventoryModule` (`inventory.module.ts`), unused `InventoryController` (`inventory.controller.ts`), and `'inventory.manage'` capability from `roles.decorator.ts`, while retaining `InventoryService`, its unit tests, historical schema/backup tables, and V1 `inventory_repository.dart` / `inventory_item_model.dart` for `live_backend_integration_test.dart` compatibility.
- Add forward-only index `service_jobs(business_id, ro_unit_id)` (`202612210003_service_job_unit_index`) and scope `reports.service.ts` `nearby` history/coverage CTEs to bounding-box matches. Keep non-materialized CTEs in `analytics.ts` (measured faster than explicit `MATERIALIZED` under 8,000 jobs).
- Keep the in-memory token and language cache. Guard late token reads against logout or a new session. Retire shared in-flight GETs again after a successful write, since reads started during it can still see the previous balance.
- Replace the first-100-only picker with 40 recent customers, on-demand paging and a debounced search. Hydrate a preselected ID separately when missing. Customer lists and forms cancel superseded requests. Keep historical customers reachable without downloading a business's entire customer table.
- Keep the Flutter defaults for release optimization and preserve the signing gate. Additional shrinking requires release runtime verification. Restore cupertino_icons because the SDK references CupertinoIcons.back (U+F3CF) even with no direct application imports. The original tree-shaken font contained that glyph and cost 533 compressed bytes. Removing the package caused a missing-font warning.
- Compare only matching QA release builds. The first reported 64% difference compared universal and arm64-only APKs. It cannot establish a code-size saving. A single debounced request also cannot stand in for 100 completed searches.

## Receipt branding — 24 December 2026

- Use the issued business name first and the account name only when the snapshot has no name. For display, map exact Sterling, Sterling RO, Sterling RO Management, Sterling Water Solution and Sterling Water Solutions names to Sterling Water Solutions, ignoring case and extra spaces. Keep longer names such as Sterling RO Services unchanged. Never infer an account name from a product brand or payee. No historical records are edited.
- Preserve omitted receipt fields during partial saves. Only explicit clearing removes an optional value. The printed address, phone, QR details, terms and signature continue to come from the issued snapshot.

## Customer forms — 24 December 2026

- Name and mobile number are sufficient for quick creation. Another address needs a street line. Email, city, area, label, PIN and referral details remain optional. Editing submits changed values so untouched legacy data can remain as recorded. Gujarati phone and PIN digits are converted to ASCII.
- Fetch Current Address uses the existing one-shot foreground location request. A separate client sends only latitude, longitude and a result limit to the [Photon public service](https://github.com/komoot/photon#demo-server). No business token, name, phone or typed address is sent. Fill only empty fields. A six-second lookup timeout or missing result leaves manual input available. Saving GPS coordinates remains a separate confirmed action.
- Customer detail skips Riverpod retries on 401, 403 and 404. A shared unavailable message avoids revealing whether a customer belongs to someone else. The server still filters by tenant and assignment.

## Installation registration — 24 December 2026

- An owner can schedule an installation with an existing product or choose the customer address for on-site registration. The latter stores a nullable site reference on the visit so the server can check the technician's selection independently. Existing visits need no backfill.
- Allow registration while ASSIGNED or IN_PROGRESS. Lock the visit before validating assignment and linking the product. A duplicate while open returns HTTP 409. The original product stays linked. Replacement stays owner-only and defaults to the previous machine's address, which the owner may change.

## Task 12 - 22 December 2026

- Use fixed per-process windows of one minute. Allow 20 login attempts per resolved IP and 30 photo uploads per authenticated business and user. The 10,000 active-key cap bounds storage per guard. Revisit proxy and multi-instance behavior in hosting acceptance.
- Keep customer externalReference nullable without uniqueness or a public import endpoint. No external identifier convention has been agreed. Do not infer this value from a phone or referral.
- Expire GPS-off notices with a Settings action after eight seconds. Preserve the historical parts list only for visits with recorded parts. Android testing used the existing QA identity and generated data.
