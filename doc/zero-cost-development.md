# ₹0 Development Cost Policy

## 1. Objective
Develop and test the application without spending money during the development phase. This is separate from future monetization: the product may charge its customers in the future, but the developer should not incur development expenses now.

## 2. Rules
- Prefer free and open-source tools.
- Develop and test locally wherever possible.
- Do not purchase a domain, hosting plan, database plan, API plan, or software license without explicit approval.
- Do not enable paid APIs or paid usage-based services.
- Do not add billing details to a service merely because an AI agent suggests it.
- Do not assume a service is free because it advertises a free tier.
- Before recommending a free hosted service, verify current limits, card requirements, sleep/expiry rules, data location, backup/export options, and whether commercial use is permitted.
- Ask before any action that could incur charges.
- Never commit to a vendor-specific design when a portable alternative is reasonable.

## 3. Local development
The expected development model is:
- Flutter app running on an emulator or physical Android device.
- NestJS backend running locally.
- PostgreSQL running locally.
- Prisma used for schema and migrations.
- Git for version control.

Exact OS setup, package versions, and commands should be documented after the user approves setup.

## 4. Free-tier caveat
Free tiers can change, impose usage limits, require a payment card, sleep after inactivity, or delete inactive data. A free tier is not a guarantee of permanent zero-cost production hosting.

## 5. Development vs production
- **Development:** Target ₹0 spend.
- **Testing:** Prefer local/free options; ask before paid test services.
- **Production:** Not yet selected. Evaluate free options only when deployment is approved; explain trade-offs and potential limits.
- **Future SaaS billing:** Out of the current development scope unless explicitly approved.

## 6. Prohibited without explicit approval
- Paid hosting/database tiers.
- Paid SMS, WhatsApp, maps, geocoding, email, or push services.
- Paid third-party APIs.
- Paid monitoring/analytics.
- Paid licenses or subscriptions.
- Any command or integration that could trigger charges.
