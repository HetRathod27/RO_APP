# Local recovery drill

The phone holds a session. Revoke lost-device access and use the existing account on a replacement. Pending phone-only uploads are at risk. The owner must keep the recovery key offline.

## Preparation

Provide STERLING_BACKUP_KEY through a server secret manager as 32 random bytes encoded in base64. Never log this value. Set STERLING_STORAGE and STERLING_BACKUP_DIR to separate persistent server paths outside public web roots. Restrict access to the server identity. Use encrypted disks and monitor free space. Allow for the photo set, database export, framing overhead, retained copies and a separate restore workspace.

In More, open Backup and recovery. Enable backups, store the displayed recovery key offline and create a manual backup. Verify the run is VERIFIED. Authenticated owner downloads use GET /backups/{runId}/download under the API prefix. The archive contains sensitive records and password hashes. Keep both keys separate from the archive.

A running server checks hourly for the first missing backup of each Kolkata day. Downtime prevents backup. Changes since the latest recoverable copy may be lost. Retention selects the newest verified run for each of 7 days, 4 weeks and 6 months. The newest verified copy is protected. Local copies alone cannot protect against loss of the server.

## Server loss or recovery test

1. Obtain a verified .swb and the original business UUID. Keep the original untouched. Use a separate PostgreSQL 16 instance bound to loopback 55483 with role roqa. Create a fresh database named sterling_restore_ followed by a unique lowercase suffix. Use an empty photo parent directory.
2. In a clean shell under backend, set RECOVERY_DB to postgresql://roqa@127.0.0.1:55483/sterling_restore_SUFFIX using the chosen lowercase suffix. Set DATABASE_URL explicitly to that same isolated address. Verify the destination. Run npm ci, npx prisma migrate deploy, npx prisma generate and npm run build.
3. Supply STERLING_RECOVERY_KEY via protected process environment, or supply the server master key with the recovery variable unset. Run `node test/restore.cjs FILE BUSINESS_UUID EMPTY_DIRECTORY`. This operator tool refuses non-isolated URLs and existing business rows. An interrupted file restore can leave a partial folder. Use a new empty target and folder for every retry.
4. Verify the restored counts, recent receipts, open jobs and sample thumbnails and originals. Reconfigure keys and backup scheduling, reauthenticate users and validate the isolated service. No production promotion is automated.

## Offsite prerequisite

Drive transfer, remote retention and the remote restore drill remain outstanding. Create a Google Cloud project, enable Drive API, configure consent and a web OAuth client with an exact HTTPS callback when the adapter is implemented. Request only drive.file, store the client secret in server secrets and encrypt refresh credentials. Move consent out of Testing before relying on unattended operation. Check quota, perform a resumable upload, compare remote length and checksum and restore a downloaded copy into another empty isolated environment. Record evidence before pilot. No offsite success is implied by local verification.

## Owner controls

In More → Backup and recovery, use Backups to keep to set the number of daily (1–31), weekly (1–52) and monthly (1–24) copies. Changes take effect after the next verified local backup. A file can satisfy several periods. Storage shown covers the displayed history only. Use the download icon on a verified entry to export its encrypted .swb file. Keep the recovery key separately. A local copy or share-sheet launch does not prove offsite recovery.
