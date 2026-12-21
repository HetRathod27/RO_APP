ALTER TABLE "BackupSettings"
  ADD COLUMN "driveToken" TEXT,
  ADD COLUMN "oauthHash" TEXT,
  ADD COLUMN "oauthExpires" TIMESTAMP(3),
  ADD COLUMN "driveWarning" TEXT;
CREATE UNIQUE INDEX "BackupSettings_oauthHash_key" ON "BackupSettings"("oauthHash");

ALTER TABLE "BackupRun"
  ADD COLUMN "bytes" BIGINT,
  ADD COLUMN "error" TEXT,
  ADD COLUMN "driveId" TEXT,
  ADD COLUMN "driveStatus" TEXT,
  ADD COLUMN "driveAttempts" INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN "driveRetryAt" TIMESTAMP(3),
  ADD COLUMN "driveError" TEXT,
  ADD COLUMN "driveVerifiedAt" TIMESTAMP(3),
  ADD COLUMN "requestId" TEXT;
CREATE UNIQUE INDEX "BackupRun_business_id_requestId_key" ON "BackupRun"("business_id","requestId");
