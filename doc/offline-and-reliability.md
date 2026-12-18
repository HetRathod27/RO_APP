# Offline Behavior and Reliability

## 1. Initial policy
Do not build a complex full offline-first synchronization engine for the first release unless the user explicitly approves it. Begin with a network-connected app that handles failures clearly and prevents duplicate actions where practical.

## 2. Expected client behavior
- Show a clear loading state while requests are running.
- Show empty states when no records exist.
- Show useful errors when requests fail.
- Preserve unsent form input where practical.
- Allow the user to retry safe requests.
- Do not claim a write succeeded until the server confirms it.
- Clearly distinguish saved data from unsaved local input.

## 3. Retry safety
- Avoid automatically retrying non-idempotent writes without a safe mechanism.
- Consider idempotency keys for job creation and financial actions.
- Use unique request IDs where useful for troubleshooting.
- Backend operations that update multiple related records should use database transactions.
- Handle duplicate taps and slow responses gracefully.

## 4. Offline support — future decision
If offline use becomes essential, define:
- Which screens and records are cached.
- Which edits can be made offline.
- Conflict-resolution rules.
- How deletions and permissions propagate.
- How users see pending/sync-failed changes.
- How duplicate writes are prevented.
- How tenant data is removed from a device after logout or business switching.

Do not claim full offline support merely because the app caches a screen or form.
