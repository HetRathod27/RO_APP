# Security, Authorization, and Tenant Isolation

## 1. Security objective
A user belonging to one RO business must not be able to read, change, delete, infer, or export another business's private data.

## 2. Required controls
- Authentication must be implemented using a reviewed approach.
- Authorization must be checked server-side on every protected request.
- Every tenant-owned record must be scoped to the active business.
- Verify that related records belong to the same business.
- Validate request bodies, query parameters, and route parameters.
- Store secrets in environment variables or a suitable secret manager; never commit them.
- Do not embed backend secrets in the Flutter application.
- Use HTTPS in deployed environments.
- Apply rate limits and abuse protections appropriate to the deployment.
- Avoid logging passwords, tokens, sensitive customer details, or payment secrets.
- Keep dependencies patched, with reviewed updates.
- Use least-privilege database credentials.
- Backups must be access-controlled and protected.

## 3. Tenant-isolation rules
1. The server derives the user identity from verified authentication.
2. The server verifies membership in the requested/active business.
3. The server checks the user's role and permission.
4. Every query involving tenant-owned data includes tenant scope.
5. Nested IDs (for example, a job's customer ID) are validated against the same tenant.
6. Exports, search, background work, and reporting follow the same rules.
7. Tests attempt cross-tenant reads and writes and confirm they fail safely.

## 4. PostgreSQL Row-Level Security
PostgreSQL RLS may be used as defense in depth. It is not automatically enabled by choosing PostgreSQL. If adopted, design how the tenant context is set for each transaction/connection and test behavior with connection pooling. RLS does not replace application authorization.

## 5. Authentication decisions — resolved and remaining [D-013, D-014]

**Resolved:**
- **Method:** Email + password. Passwords hashed with bcrypt (work factor 12). **[D-013]**
- **Session:** Short-lived JWT access token (15-minute expiry). Database-persisted, hashed refresh token (7-day expiry) with rotation on every refresh and immediate revocation on logout. **[D-013]**
- **Roles:** `OWNER` and `TECHNICIAN`, carried in `BusinessMembership`. **[D-014]**
- **Onboarding:** A single atomic call creates `User`, `Business`, and an `OWNER` `BusinessMembership`. **[D-014]**

**Still unresolved — require decisions before the related features are built:**
- Account recovery and password reset flow, token expiry, rate limiting. (D-013 deferred)
- Technician invitation and acceptance mechanism. (D-014 deferred to Gate 4)
- Account deletion and data export.
- Whether a user may actively switch between multiple businesses in V1.

## 6. Privacy and data minimization
- Collect only data required for the service.
- Avoid storing payment card data.
- Define customer-data retention, export, and deletion rules before production.
- Do not promise legal compliance without jurisdiction-specific review.
- Ensure logs and backups do not unintentionally retain deleted personal data indefinitely.

## 7. Security acceptance tests
- User A cannot read User B's customer by guessing an ID. **[Required]**
- User A cannot modify or delete User B's service job. **[Required]**
- A job cannot be linked to another tenant's customer or RO unit. **[Required]**
- A technician cannot perform OWNER-only actions (e.g., cancel a job, edit business settings). **[Required; D-016]**
- A technician cannot view or alter another business's data. **[Required]**
- Invalid or expired access tokens are rejected with 401. **[Required; D-013]**
- Expired or revoked refresh tokens are rejected; rotation prevents token replay. **[Required; D-013]**
- Secrets, stack traces, and SQL errors are never returned to the client. **[Required]**
- A cross-business inventory stock decrement is rejected. **[Required; D-017]**
- Marking a job AMC-covered against an expired or exhausted contract is rejected. **[Required; D-018]**
- A correction payment that does not reference a valid original payment in the same business is rejected. **[Required; D-021]**
