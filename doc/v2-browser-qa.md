# Sterling Water Solutions V2 · Chrome QA · 24 December 2026

**30 checks · 21 Pass · 7 Fail · 2 Blocked.** Each numbered check counts once. Findings are grouped by cause and do not add tests. The live UPI scan remains deferred.

Local 12f266b, existing Flutter debug build, installed headless Chrome, 1280×900 and 360×800 (script runs also 360×844). Used separate contexts, then reused one profile across accounts. Used the web_qa.cjs fixtures and workflows, rendered Flutter accessibility trees, Chrome interactions, network responses and finding screenshots. Loopback ports 35483/35484, generated records only on verified sterlingv2qa PostgreSQL 55483. GPS was simulated. External URLs were intercepted locally.

## Workflow results

| Checks | Result | Evidence |
|---|---|---|
| 01 Assigned work and permitted customers · 02 owner controls and routes | Pass | Technician saw two assigned visits, one customer and prior service. Other technician's work absent. Eleven owner links redirected home at both widths. Unassigned customer returned 404. Invoices, finance and backups returned 403. |
| 03 Complete assigned visit · 04 request another date | Pass | General cleaning and TDS 42, completion confirmation and activity history. Second job showed waiting for owner after reason submitted. |
| 05 Schedule and assign · 06 reschedule and calendar · 07 cancel | Pass | Unscheduled to scheduled, technician ID and reasons persisted. Moved 25 to 27 Dec, retained 12:01 IST (06:31 UTC). Calendar showed 27 Dec then removed cancelled entry. Today excluded unscheduled work. |
| 08 Capture and update GPS · 09 Maps · 10 Nearby | Pass | Denied and ±180 m warning states, owner save and technician update persisted. Directions used updated 22.31234,70.82345. A 0.49 km site was absent at 0.48 and present at 0.50 km. Address origin gave 0.00 km. Exercised all seven filters and scheduling handoff. |
| 11 AMC schedule and cancel · 12 complete covered visit | Pass | Same contract held at 0/2 after schedule, move and cancellation. Separate covered repair changed 0/2 to 1/2. Verified API and detail. Issued a ₹1,200.25 contract. |
| 13 Manual reminder lifecycle · 14 date filters | Pass | Created Owner call, edited to Updated call and confirmed COMPLETED in API. Rescheduled past item and dismissed future item. All, Due, Today, Upcoming, Overdue, Pending, Completed and Dismissed matched seeded dates and statuses. |
| 15 Local backup and restore | Pass | New business showed 0 B and setup disabled until enabled. Verified local history, retention 7 daily / 4 weekly / 6 monthly, manual export and Chrome download. Applied migrations to fresh sterling_restore_bdd455d7e. test/restore.cjs verified downloaded encrypted archive and restored counts. |
| 16 Reload · 17 logout and browser Back · 18 account and tenant isolation | Pass | Both roles retained Gujarati after reload. Back after logout stayed on Login. Owner A → technician A → owner B → A. B had only Separate House, zero outstanding, no receipts and no A backup. A's customer and invoice returned 404 for B. No prior balances or names exposed. |
| 19 Reports | Pass | Today, week, month, year, seven breakdowns and custom 5–9 Jan 2026 opened. Date range persisted on return from picker. |
| 20 Assigned installation registration · 21 replacement site · 22 refund and correction defaults | Fail | F1–F3 below. No refund or correction submitted. |
| 23 Denied-link handling · 24 customer history consistency · 25 Gujarati completeness · 26 visual clarity | Fail | F4–F10 below. |
| 27 Offsite recovery · 28 physical handoffs | Blocked | Drive reports server setup required. Missing OAuth setup and consent. No physical Android phone for real GPS, Maps app, camera or native Back. The QA server disables scheduler ticks. No unattended or cloud backup claim. |
| 29 Large customer picker · 30 photo retry | Pass | Selected an older customer by phone beyond the first 100. Interrupted a generated gallery upload, reloaded Chrome, opened Retry and confirmed the pending notice cleared and primary photo appeared. |

## Screens and overlays visited

Both widths covered the main routes. Dialogs and menus were sampled at their point of use. Gujarati review focused on 360 px. Screen navigation passed except where identified below.

- **Shared** — Login, connection settings, registration, Home, Services and all eight status filters, visit details, request reason, service worksheet, Customers, customer profile, service history, product details, photos, GPS prompts, Settings, language and logout. Technician tabs were Home, Services and Customers.
- **Owner** — All five tabs including Billing and More. Customer create/edit, referral, archive, address, AMC/outstanding sheet, product register/edit/replace/archive, site/type/model choices, gallery upload, preview and remove confirmation. Job creation, service/product/coverage choices, calendar, date/time pickers, assignment, reschedule, cancellation, installation and repair sheets. Nearby from Home and site, radius and filter menus.
- **Owner management** — AMC list and three filters, issue, detail, covered scheduling and cancel confirmation. Reminders list, both creation routes, category, edit and reschedule. Staff list, onboard, deactivate confirmation. RO models, activities, defaults, category, add/edit and reorder. Reports and range picker. Backup setup, key acknowledgement, history, retention and export.
- **Financial UI only** — Five billing filters, new receipt, line items, linked visit and income notice, receipt detail, language, PDF and share controls, ledger, payment/refund/correction, method/reference menus, income type, customer selection and receipt settings. Seeded cash and service-income rows for visibility. No repeat payment, PDF, messaging or refund workflow.

## Deduplicated findings

Screenshots are relative to [qa/browser](qa/browser/). Widths are CSS pixels. O = owner, T = technician.

| ID · severity | Screen, role, width and steps | Expected → observed |
|---|---|---|
| F1 High | T 360, assigned [installation](qa/browser/installation.png), start and open worksheet | Register a machine within the assigned installation only → no action before or after start. Registration route redirects home. Creating installation without a unit returned 400. Retained handoff issue R-PERM-1. |
| F2 High | O 360, [product](qa/browser/product.png) at Installation Avenue → [Replace machine](qa/browser/replace.png) | Retain existing site or require selection → Test Street silently selected while old machine is correctly selected. Model picker touches Manage models and serial label. |
| F3 High | O 360, partial receipt → Record Payment → [Refund](qa/browser/refund.png) or Correction | Blank or at most ₹60 remaining → ₹190 outstanding prefilled for both. Cash reference defaults to UPI. Mode buttons wrap, reference uses “rem” and notes hint is cut short. No evidence of an accepted over-refund. |
| F4 Medium | [O](qa/browser/denied-owner.png) and [T](qa/browser/denied-tech.png) 360, open foreign or unassigned customer URL | Prompt unavailable state → loading, then generic Retry. Owner trace recorded 11 HTTP 404s, first at 135 ms and Retry at 38,977 ms. Edit icon visible while loading. Access stayed denied. |
| F5 Medium | O 360 [profile](qa/browser/profile.png) vs 1280 [Nearby](qa/browser/nearby.png), yesterday's visit completed today | Consistent service date → “1 days ago” vs “24 Dec 2026 · Today”. Recent services also includes future cancelled work without a status. |
| F6 Medium | O 360 Gujarati [contract](qa/browser/gu-amc.png), [customer](qa/browser/gu-customer.png), [receipt](qa/browser/gu-receipt.png) and T [visit](qa/browser/gu-visit.png) | Localized, legible fields → English visit counts, missing date separator glyph, English address hint and system history reasons. Receipt description hint ends mid-example. Gujarati date and time pickers opened correctly. |
| F7 Medium | O 360 [schedule](qa/browser/schedule.png) → [coverage](qa/browser/amc-choice.png) | Identify site and remaining visits before saving → address ends at “Install…” and contracts show ID fragments and an unexplained trailing number. |
| F8 Medium | O 360 [staff](qa/browser/staff.png), open email-only fixture | Show email and omit unavailable call action → +91 before wrapped email with call icon. UI onboarding requires phone, so this affects missing-phone records. |
| F9 Low | O 360 [receipt](qa/browser/share.png), product and profile above | One clear action per task → duplicate WhatsApp and photo entry points. Address lines repeat, adjacent map and directions icons lack visible labels. |
| F10 Low | O 1280 [Home](qa/browser/wide.png), Nearby above and 360 [Settings](qa/browser/settings.png) | Clear destinations and consistent hierarchy → recent visits omit status, Nearby packs plain result text under the search button with widely separated page controls. Settings gives a grey development URL action prominent space. Debug build only. Blue and teal branding is strongest on Home. |

## Boundaries and stopping point

The existing reminder and analytics runs were timing-sensitive. Rechecked the affected steps interactively with persisted records and rendered results. One automated account switch showed a required-email error after text insertion. Normal typing succeeded. Recheck paste manually before classifying it. No separate earlier manual issue list was found in the workspace. Existing audit and evidence were preserved.

Logged out both role contexts and finished with the large customer picker and photo retry in a fresh context. Main routes and the overlays above were opened. Exhaustive coverage of every conditional menu at both sizes is unconfirmed. Drive-only dialogs and native choosers remain outside this run. No physical verification, 1.3× device font check or live UPI scan in this pass.
