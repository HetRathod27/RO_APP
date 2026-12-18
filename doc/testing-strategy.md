# Testing Strategy

## 1. Testing principle
Tests must verify behavior and data isolation, not merely whether the app compiles or a screen renders.

## 2. Backend tests
- Unit tests for business rules and validation.
- Integration tests for PostgreSQL queries and transactions.
- API tests for authentication and authorization.
- Tenant-isolation tests for every tenant-owned resource.
- Relationship tests: a job cannot reference another business's customer/unit.
- Error tests for invalid inputs and missing records.
- Retry/idempotency tests for operations where duplicates are harmful.
- Migration tests against a disposable development/test database.

## 3. Flutter tests
- Unit tests for validation and state logic.
- Widget tests for important forms, lists, loading/empty/error states.
- Navigation tests for the primary customer-to-job workflow.
- API error and timeout handling tests.
- Localization checks for English and Gujarati if both are included in the approved MVP.

## 4. End-to-end scenarios
At minimum, test:
1. Owner signs in and accesses the correct business.
2. Owner creates a customer.
3. Owner adds an RO unit to that customer.
4. Owner creates and updates a service job.
5. Invalid fields are rejected.
6. A network failure does not falsely report success.
7. One business cannot access another business's data.
8. A multi-record operation either commits fully or rolls back fully.

## 5. Quality gates
Before marking a milestone complete:
- Relevant automated tests pass.
- Static analysis/linting passes.
- Build succeeds.
- No known tenant-isolation defect remains.
- Documentation and progress log are updated.
- User-visible behavior is checked where feasible.
- Any skipped test or known limitation is reported honestly.

## 6. Test data and secrets
- Use fake/test data, not real customer records.
- Keep local secrets out of Git.
- Never run destructive tests against production.
