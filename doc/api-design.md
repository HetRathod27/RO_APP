# REST API Design

**Status:** Contract conventions and resource groups only. Endpoint details and request/response schemas must be reviewed before implementation.

## 1. Conventions
- Base path: `/api/v1`.
- Format: JSON request and response bodies.
- Use HTTPS in any deployed environment.
- Use standard HTTP methods and status codes.
- Validate all request input on the backend.
- Return consistent error objects without exposing secrets or stack traces.
- Add pagination to list endpoints that may grow.
- Use filters/sorting only when their behavior is documented.
- Use ISO 8601 timestamps and a documented timezone convention.
- Document the API with OpenAPI/Swagger if supported by the chosen NestJS setup.

## 2. Suggested resource groups

| Resource group | Example operations |
|---|---|
| Auth / session | Sign in, sign out, refresh session, recovery (exact method TBD) |
| Businesses | Get active business, update business settings |
| Customers | Create, list/search, view, update, archive |
| RO units | Create, list by customer, view, update, archive |
| Service jobs | Create, list/filter, view, update permitted fields, change status |
| Technicians | List staff, invite/assign staff if approved |
| Inventory | List items, create/update item, adjust stock if approved |
| Job part usage | Record parts used and apply stock change transactionally |
| AMC | Create/list/view/update contract if approved |
| Invoices | Create/list/view/update status if approved |
| Payments | Record/list payment if approved |
| Reports | Basic summaries or exports if approved |
| Health | Readiness/liveness endpoint for operations |

These are logical groups, not authorization to implement every endpoint.

## 3. Tenant resolution
- Resolve the authenticated user from a verified session/token.
- Resolve the active business from a trusted membership relationship.
- Confirm the user's role/permission for the operation.
- Apply `business_id` scope to every query.
- If a record ID is supplied, fetch it using both its ID and tenant scope; do not fetch globally and assume the UI sent a valid ID.
- Do not trust a request body `business_id` as proof of access.

## 4. Errors
Use a consistent shape, for example:

```json
{
  "statusCode": 400,
  "code": "VALIDATION_ERROR",
  "message": "The request contains invalid fields.",
  "details": []
}
```

The actual schema can be refined, but do not leak SQL, credentials, stack traces, or other tenants' data.

## 5. Retries and duplicate requests
For operations where a network retry could create duplicates, decide whether an idempotency key is required. This is especially important for invoice/payment recording and job creation. Idempotency behavior must be implemented and tested before those operations are considered reliable.

## 6. API evolution
- Keep breaking changes versioned.
- Prefer additive changes where possible.
- Keep Flutter models and API schemas aligned.
- A future web dashboard must consume this same API rather than connect directly to PostgreSQL.
