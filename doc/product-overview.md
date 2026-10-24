# Product Overview

## 1. Product vision
Build a mobile-first service management SaaS for independent RO (reverse osmosis) water-purifier service businesses in India. The product should help a small business manage its customer records, purifier/unit details, service jobs, technicians, inventory, AMC plans, invoices, payments, and reminders in one place.

The product should be practical for a single owner-operator first, while allowing the business to add technicians and staff later.

## 2. Target users
- **Business owner / administrator:** Owns the business workspace, manages customers, jobs, billing, inventory, and staff.
- **Technician:** Receives and updates assigned service jobs, subject to permissions defined before implementation.
- **Future platform administrator:** Operates the SaaS platform itself. This is not required for the first MVP unless explicitly approved.

## 3. Primary platform
- Android mobile application built with Flutter.
- English and Gujarati are intended language options; exact translation coverage and language-switching UX must be confirmed during UI planning.
- No separate customer-facing app in the initial version.
- A future web dashboard may use the same backend API.

## 4. Product principles
1. **Fast for field work:** Common actions should be simple on a phone.
2. **Reliable records:** Customer, purifier, job, invoice, and payment records should remain consistent.
3. **Tenant privacy:** One business must never access another business's private data.
4. **Low operating cost:** Use local development and free tools/services where practical.
5. **Incremental scope:** Build a usable MVP before adding advanced automation.
6. **No hidden assumptions:** Unresolved business rules require a decision, not an invented implementation.
7. **Future-ready, not future-built:** Keep clean boundaries for future features without building them prematurely.

## 5. Value proposition
- Reduce missed service visits and forgotten follow-ups.
- Keep customer and purifier history in one place.
- Track service status and technician assignments.
- Record parts used and stock changes.
- Track AMC coverage, invoices, and payment status.
- Provide a foundation for future reports and reminders.

## 6. Initial scope candidates
The following are candidate MVP areas, not a claim that every feature has been finally approved:
- Business account and owner access.
- Customer management.
- RO unit/purifier records linked to customers.
- Service job creation and status tracking.
- Technician assignment, if approved for MVP.
- Basic parts/inventory tracking, if approved for MVP.
- Basic AMC records and expiry dates, if approved for MVP.
- Invoice and payment records, with tax/legal scope confirmed before implementation.
- Manual customer contact at launch; automated SMS/WhatsApp is not assumed.
- Basic search and operational summaries.

## 7. Out of initial scope unless explicitly approved
- Customer-facing mobile app.
- Microservices or multiple backends.
- AI/ML features.
- Paid SMS/WhatsApp integrations.
- Paid maps, geocoding, or routing APIs.
- Complex full offline synchronization.
- Multi-country localization or tax systems.
- A separate web dashboard in the first Android MVP.
- Automated subscription billing for the SaaS itself.
