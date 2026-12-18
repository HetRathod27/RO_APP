# Approved Technology Stack

## 1. Selected stack

| Layer | Selection | Role |
|---|---|---|
| Mobile | Flutter + Dart | Android application |
| Backend runtime | Node.js | Runs the backend server |
| Backend language | TypeScript | Typed backend code |
| Backend framework | NestJS | Modular REST API and server-side rules |
| Database | PostgreSQL | Relational data storage |
| ORM | Prisma ORM | Typed queries, schema, migrations |
| API | REST + JSON | Mobile/backend communication |
| Architecture | Modular monolith | One backend, separated by domain modules |
| Tenancy | Shared tables with `business_id` | Logical isolation between businesses |

## 2. Why this stack
- Flutter supports a single mobile codebase and can later support other platforms if needed.
- Node.js is the runtime; NestJS is the framework running on it. They are not competing alternatives.
- TypeScript helps maintain consistent types and catches many mistakes during development.
- NestJS provides structure for modules, dependency injection, guards, and request validation.
- PostgreSQL fits relational entities and transactional workflows such as jobs, parts usage, invoices, and payments.
- Prisma provides typed database access and a defined migration workflow.
- REST + JSON keeps the API accessible to a future web dashboard or other approved client.

## 3. Why not Python initially?
Python is a valid backend choice, especially for AI/ML and data-science-heavy products. The initial RO service app is primarily CRUD, workflow, authorization, and transactional business logic. NestJS is selected for a consistent TypeScript backend structure. Do not add a second Python backend unless a specific, approved requirement justifies it.

## 4. Version policy
- Use stable, mutually compatible releases at the time implementation is approved.
- Pin dependencies and commit lockfiles.
- Check official compatibility requirements before selecting versions.
- Do not use prerelease/nightly versions unless explicitly approved.
- Do not upgrade major versions automatically.
- Record selected versions in the project setup documentation after they are actually selected and installed.

## 5. Tooling
Preferred tools may include Flutter SDK, Dart SDK, Node.js LTS, npm, PostgreSQL, Git, and an editor/IDE. Use free/open-source tools where practical. The exact local setup and versions should be recorded after approval.

## 6. Alternatives not selected
- Express: viable, but less opinionated and requires more conventions to be established by the team.
- FastAPI/Django: viable Python options, not selected for the initial backend.
- MongoDB: not selected because the initial domain has many related entities and transactional relationships.
- Multiple services: not selected because they add deployment and operational complexity without a current need.
