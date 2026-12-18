# RO Service Management — Documentation

See the [business readiness review](business-audit.md) for the December 2026 implementation, migration steps, verification record and remaining release work.

This folder is the documentation source of truth for the RO Service Management SaaS project.

## Project status
- **Current stage:** Architecture and product planning.
- **Implementation status:** Not started / not confirmed by these documents.
- **Approved technology stack:** Flutter + Dart, Node.js + TypeScript + NestJS, PostgreSQL, Prisma ORM, REST + JSON.
- **Cost constraint:** Target ₹0 spending during development. Do not introduce paid services, subscriptions, APIs, or infrastructure without explicit approval.
- **AI coding-agent rule:** Read `antigravity-instructions.md` before doing any work. Do not implement, edit files, install dependencies, run migrations, or execute destructive commands unless explicitly approved by the user.

## Document index
1. `product-overview.md` — product purpose, users, and principles.
2. `requirements.md` — feature requirements and MVP boundary.
3. `architecture.md` — system architecture and component responsibilities.
4. `tech-stack.md` — selected technologies and rationale.
5. `data-model.md` — conceptual data model; not a migration script.
6. `api-design.md` — REST API conventions and planned resource groups.
7. `security-and-tenancy.md` — authentication, authorization, and tenant isolation.
8. `workflows.md` — core service-business workflows and lifecycle rules.
9. `offline-and-reliability.md` — network failure, retries, and offline expectations.
10. `testing-strategy.md` — quality gates and test approach.
11. `zero-cost-development.md` — ₹0 development policy and free-tier caveats.
12. `roadmap.md` — implementation sequence and approval gates.
13. `project-progress.md` — current status and progress tracking.
14. `decisions-log.md` — recorded decisions and unresolved choices.
15. `antigravity-instructions.md` — binding instructions for Antigravity.
16. `glossary.md` — domain terms.

## How to use these documents
- Treat confirmed decisions in `decisions-log.md` as authoritative unless the user explicitly changes them.
- Where a document says **Proposed**, **TBD**, or **Requires approval**, do not silently convert it into a confirmed requirement.
- If documents conflict, stop and report the conflict; do not guess.
- Update `project-progress.md` only after the user approves the relevant work and it is actually completed.
- Keep the docs aligned with actual code once implementation is authorized.
