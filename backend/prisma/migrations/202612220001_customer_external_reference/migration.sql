-- Preserve unknown source identifiers as NULL for legacy and manually entered customers.
ALTER TABLE "customers" ADD COLUMN "externalReference" TEXT;
