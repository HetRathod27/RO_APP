# Instructions for Antigravity IDE

These instructions govern AI-assisted work on the RO Service Management project.

## 1. First action
Read every relevant file in this `doc/` folder before planning a task. Treat `README.md`, `decisions-log.md`, `architecture.md`, `tech-stack.md`, and this file as the primary project instructions.

## 2. Current authorization state
The project is currently in planning/documentation stage. **Do not implement anything unless the user explicitly authorizes implementation.**

Without explicit approval, do not:
- Create, delete, rename, or edit project files.
- Initialize projects or scaffold code.
- Install, remove, or upgrade dependencies.
- Run migrations or modify databases.
- Execute commands that modify the machine, project, database, Git history, or external services.
- Deploy anything.
- Create accounts, configure billing, or enable paid services.
- Make architecture or product decisions on the user's behalf.

You may read the provided documentation and return analysis, identify contradictions, and propose a plan without changing files.

## 3. Technology stack
The approved planning stack is:
- Flutter + Dart for the Android app.
- Node.js + TypeScript + NestJS for the backend.
- PostgreSQL for the database.
- Prisma ORM.
- REST + JSON API.
- Modular monolith.
- Shared tables with `business_id` tenant scoping.

Do not substitute technologies or add a second backend without asking the user.

## 4. Zero-cost constraint
Target ₹0 development spending.
- Prefer local development and free/open-source tools.
- Do not select or activate paid services, usage-based APIs, paid plans, or subscriptions without explicit approval.
- If a service has a free tier, explain limits, card requirements, expiry/sleep behavior, and possible costs before recommending its use.
- Never enter billing details or trigger charges.
- Do not assume that production hosting will remain free.

## 5. Product and architecture rules
- Build one mobile app, one backend API, and one database initially.
- Keep backend modules organized by domain.
- Keep the API reusable for a future web dashboard, but do not build the dashboard now.
- The backend is the only component that connects to PostgreSQL.
- Never trust the Flutter client to enforce security.
- Every tenant-owned operation must be scoped to the authenticated user's authorized business.
- Test cross-tenant access attempts.
- Do not build full offline synchronization, microservices, AI/ML services, or advanced integrations unless approved.

## 6. Handling missing decisions
If a requirement is marked `TBD`, `Proposed`, or `Requires approval`:
1. Do not invent a final rule.
2. Explain the impact of the choice.
3. Offer a small number of practical options.
4. Recommend a default only if asked.
5. Wait for approval before implementing behavior that depends on it.

If two documents conflict, stop and report the exact conflict. Do not silently choose one.

## 7. Required response before implementation
When asked to plan a milestone, report:
1. Goal and scope.
2. Files/components that would be created or changed.
3. Dependencies and why they are needed.
4. Commands that would be run.
5. Cost implications.
6. Security/data risks.
7. Tests and acceptance criteria.
8. Decisions that need approval.

Then wait for explicit approval.

## 8. After implementation is approved
- Implement only the approved scope.
- Avoid unrelated refactors.
- Do not add speculative features.
- Use stable compatible dependencies and commit lockfiles.
- Keep secrets out of source control.
- Run relevant tests and builds.
- Report exact files changed and commands/results.
- State failed/skipped tests and known limitations honestly.
- Update `project-progress.md` and `decisions-log.md` only to reflect actual completed work or approved decisions.
- Do not claim success before verification.

## 9. Definition of done
A task is complete only when:
- Approved requirements are implemented.
- Validation and failure states are handled.
- Authorization and tenant scoping are enforced.
- Relevant tests pass.
- Build/static analysis checks pass where applicable.
- Documentation is updated.
- The result and limitations are reported to the user.

## 10. Git and destructive actions
Do not reset branches, delete files, rewrite Git history, drop databases, run destructive migrations, or overwrite user work without explicit approval. Before a potentially destructive operation, explain its effect and ask for confirmation.
