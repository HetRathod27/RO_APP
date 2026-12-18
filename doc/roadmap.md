# Implementation Roadmap and Approval Gates

This is a proposed order of work. It is not permission to begin implementation.

## Gate 0 — Documentation and decisions
- Confirm this documentation set as the baseline.
- Resolve only decisions needed for the first vertical slice.
- Keep the MVP small.
- Confirm authentication approach and exact first-slice job lifecycle.
- Confirm local development setup and versions.

**Exit condition:** User explicitly approves the first implementation milestone.

## Gate 1 — Project foundation
- Initialize Flutter app.
- Initialize NestJS backend.
- Configure local PostgreSQL and Prisma.
- Add environment-variable handling and safe `.gitignore`.
- Add basic health endpoint and API configuration.
- Add linting, formatting, and minimal automated tests.

**Approval required before file creation, dependency installation, or commands.**

## Gate 2 — Authentication and tenant foundation
- Implement the approved authentication flow.
- Model business and membership.
- Resolve active business server-side.
- Add authorization helpers/guards.
- Add cross-tenant security tests.

**Exit condition:** Tenant isolation is tested before customer data features are added.

## Gate 3 — First vertical slice
- Customer create/list/detail/edit.
- RO unit create/list/detail linked to customer.
- Service job create/list/detail and approved status updates.
- Flutter screens for the same workflow.
- Validation, loading/empty/error states.
- Automated tests.

## Gate 4 — Operational features
Add only in user-approved priority order:
- Technician assignment.
- Inventory and job part usage.
- AMC tracking.
- Invoices and payments.
- Reminders.
- Basic reports/export.

## Gate 5 — Hardening
- Security review.
- Tenant-isolation regression tests.
- Error handling and retry safety.
- Backup/restore plan.
- Performance checks on realistic sample data.
- Accessibility and localization review.
- Release checklist.

## Gate 6 — Deployment and Play Store preparation
Only when explicitly requested:
- Compare current zero-cost/free-tier options.
- Decide backend/database hosting.
- Configure secrets and HTTPS.
- Test production migration and backups.
- Prepare app signing, privacy policy, data-safety disclosures, and Play Store assets.
- Explain any unavoidable fees or account requirements before proceeding.

## Change control
At every gate, report:
1. What was completed.
2. Files changed.
3. Tests/build commands run and results.
4. Known issues.
5. Decisions required.
6. Whether the next gate requires approval.

Never mark a gate complete based only on intended work.
