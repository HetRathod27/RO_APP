BEGIN;
-- Customer and address substring searches in English and Gujarati.
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE INDEX customer_name_search ON customers USING gin (name gin_trgm_ops);
CREATE INDEX customer_address_search ON customers USING gin (address gin_trgm_ops);
-- Tenant-first indexes below support phone lookup, map bounding boxes, job calendar,
-- payment/customer history, dated reports, allocation lookup and scoped catalogues.
-- Unique indexes protect request retries, photo deduplication and one allocation per payment.
-- CreateEnum
CREATE TYPE "ProductCategory" AS ENUM ('RO', 'SOLAR', 'GEYSER');

-- CreateEnum
CREATE TYPE "ProductStatus" AS ENUM ('ACTIVE', 'REPLACED', 'INACTIVE', 'ARCHIVED');

-- CreateEnum
CREATE TYPE "PaymentType" AS ENUM ('ADVANCE', 'RECEIPT', 'SERVICE_INCOME', 'REFUND', 'CORRECTION');

-- AlterEnum
-- This migration adds more than one value to an enum.
-- With PostgreSQL versions 11 and earlier, this is not possible
-- in a single migration. This can be worked around by creating
-- multiple migrations, each migration adding only one value to
-- the enum.


ALTER TYPE "PaymentMethod" ADD VALUE 'CARD';
ALTER TYPE "PaymentMethod" ADD VALUE 'BANK';
ALTER TYPE "PaymentMethod" ADD VALUE 'OTHER';

-- AlterTable
ALTER TABLE "businesses" ADD COLUMN     "defaultBrand" TEXT NOT NULL DEFAULT 'Sterling',
ADD COLUMN     "receiptSettings" JSONB,
ADD COLUMN     "timezone" TEXT NOT NULL DEFAULT 'Asia/Kolkata';

-- AlterTable
ALTER TABLE "customers" ADD COLUMN     "archivedAt" TIMESTAMP(3),
ADD COLUMN     "phoneNormalized" TEXT,
ADD COLUMN     "referenceNotes" TEXT,
ADD COLUMN     "referenceSource" TEXT,
ADD COLUMN     "referrerName" TEXT;

-- AlterTable
ALTER TABLE "invoice_line_items" ADD COLUMN     "businessId" TEXT;

-- AlterTable
ALTER TABLE "invoices" ADD COLUMN     "createdBy" TEXT,
ADD COLUMN     "discountPaise" BIGINT NOT NULL DEFAULT 0;

-- AlterTable
ALTER TABLE "payments" ADD COLUMN     "balanceAfter" BIGINT,
ADD COLUMN     "balanceBefore" BIGINT,
ADD COLUMN     "customerId" TEXT,
ADD COLUMN     "jobId" TEXT,
ADD COLUMN     "requestId" TEXT,
ADD COLUMN     "type" "PaymentType" NOT NULL DEFAULT 'RECEIPT',
ALTER COLUMN "invoice_id" DROP NOT NULL;

-- AlterTable
ALTER TABLE "ro_units" ADD COLUMN     "addressId" TEXT,
ADD COLUMN     "capacityLitres" INTEGER,
ADD COLUMN     "category" "ProductCategory" NOT NULL DEFAULT 'RO',
ADD COLUMN     "color" TEXT,
ADD COLUMN     "geyserType" TEXT,
ADD COLUMN     "replacedAt" TIMESTAMP(3),
ADD COLUMN     "replacedByProductId" TEXT,
ADD COLUMN     "roModelId" TEXT,
ADD COLUMN     "status" "ProductStatus" NOT NULL DEFAULT 'ACTIVE';

-- AlterTable
ALTER TABLE "service_jobs" ADD COLUMN     "kind" TEXT;

-- CreateTable
CREATE TABLE "CustomerAddress" (
    "id" TEXT NOT NULL,
    "business_id" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "customerId" TEXT NOT NULL,
    "label" TEXT,
    "lines" TEXT,
    "area" TEXT,
    "city" TEXT,
    "pincode" TEXT,
    "latitude" DOUBLE PRECISION,
    "longitude" DOUBLE PRECISION,
    "accuracyMeters" DOUBLE PRECISION,
    "locationCapturedAt" TIMESTAMP(3),
    "locationCapturedBy" TEXT,

    CONSTRAINT "CustomerAddress_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "PaymentAllocation" (
    "id" TEXT NOT NULL,
    "business_id" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "paymentId" TEXT NOT NULL,
    "invoiceId" TEXT NOT NULL,
    "amountPaise" BIGINT NOT NULL,
    "allocatedBy" TEXT NOT NULL,

    CONSTRAINT "PaymentAllocation_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ProductPhoto" (
    "id" TEXT NOT NULL,
    "business_id" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "productId" TEXT NOT NULL,
    "storageKey" TEXT NOT NULL,
    "thumbKey" TEXT NOT NULL,
    "isPrimary" BOOLEAN NOT NULL DEFAULT false,
    "checksum" TEXT NOT NULL,
    "sizeBytes" INTEGER NOT NULL,
    "uploadedBy" TEXT NOT NULL,
    "status" TEXT NOT NULL,

    CONSTRAINT "ProductPhoto_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ProductComponent" (
    "id" TEXT NOT NULL,
    "business_id" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "productId" TEXT NOT NULL,
    "type" TEXT NOT NULL,
    "identifier" TEXT,
    "value" BOOLEAN,
    "installedAt" TIMESTAMP(3) NOT NULL,
    "replacedAt" TIMESTAMP(3),
    "visitId" TEXT NOT NULL,
    "actedBy" TEXT NOT NULL,

    CONSTRAINT "ProductComponent_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "JobActivity" (
    "id" TEXT NOT NULL,
    "business_id" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "jobId" TEXT NOT NULL,
    "activityId" TEXT,
    "nameSnapshot" TEXT NOT NULL,
    "nameGuSnapshot" TEXT,

    CONSTRAINT "JobActivity_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "RoModel" (
    "id" TEXT NOT NULL,
    "business_id" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "name" TEXT NOT NULL,
    "active" BOOLEAN NOT NULL DEFAULT true,

    CONSTRAINT "RoModel_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ServiceActivity" (
    "id" TEXT NOT NULL,
    "business_id" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "category" "ProductCategory" NOT NULL,
    "name" TEXT NOT NULL,
    "nameGu" TEXT,
    "sortOrder" INTEGER NOT NULL DEFAULT 0,
    "active" BOOLEAN NOT NULL DEFAULT true,

    CONSTRAINT "ServiceActivity_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "BackupSettings" (
    "id" TEXT NOT NULL,
    "business_id" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "enabled" BOOLEAN NOT NULL DEFAULT false,
    "wrappedKey" TEXT,
    "recoveryEnvelope" TEXT,

    CONSTRAINT "BackupSettings_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "BackupRun" (
    "id" TEXT NOT NULL,
    "business_id" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "status" TEXT NOT NULL,
    "storageKey" TEXT,
    "finishedAt" TIMESTAMP(3),

    CONSTRAINT "BackupRun_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "CustomerAddress_business_id_customerId_idx" ON "CustomerAddress"("business_id", "customerId");

-- CreateIndex
CREATE INDEX "CustomerAddress_business_id_latitude_longitude_idx" ON "CustomerAddress"("business_id", "latitude", "longitude");

-- CreateIndex
CREATE UNIQUE INDEX "PaymentAllocation_paymentId_key" ON "PaymentAllocation"("paymentId");

-- CreateIndex
CREATE INDEX "PaymentAllocation_business_id_invoiceId_idx" ON "PaymentAllocation"("business_id", "invoiceId");

-- CreateIndex
CREATE UNIQUE INDEX "ProductPhoto_business_id_productId_checksum_key" ON "ProductPhoto"("business_id", "productId", "checksum");

-- CreateIndex
CREATE INDEX "ProductComponent_business_id_productId_type_idx" ON "ProductComponent"("business_id", "productId", "type");

-- CreateIndex
CREATE INDEX "JobActivity_business_id_jobId_idx" ON "JobActivity"("business_id", "jobId");

-- CreateIndex
CREATE UNIQUE INDEX "RoModel_business_id_name_key" ON "RoModel"("business_id", "name");

-- CreateIndex
CREATE UNIQUE INDEX "ServiceActivity_business_id_category_name_key" ON "ServiceActivity"("business_id", "category", "name");

-- CreateIndex
CREATE UNIQUE INDEX "BackupSettings_business_id_key" ON "BackupSettings"("business_id");

-- CreateIndex
CREATE INDEX "BackupRun_business_id_createdAt_idx" ON "BackupRun"("business_id", "createdAt");

-- CreateIndex
CREATE INDEX "customers_business_id_phoneNormalized_idx" ON "customers"("business_id", "phoneNormalized");

-- CreateIndex
CREATE INDEX "invoices_business_id_created_at_idx" ON "invoices"("business_id", "created_at");

-- CreateIndex
CREATE INDEX "invoices_business_id_service_job_id_idx" ON "invoices"("business_id", "service_job_id");

-- CreateIndex
CREATE INDEX "payments_business_id_customerId_idx" ON "payments"("business_id", "customerId");

-- CreateIndex
CREATE INDEX "payments_business_id_created_at_idx" ON "payments"("business_id", "created_at");

-- CreateIndex
CREATE INDEX "payments_business_id_jobId_idx" ON "payments"("business_id", "jobId");

-- CreateIndex
CREATE UNIQUE INDEX "payments_business_id_requestId_key" ON "payments"("business_id", "requestId");

-- CreateIndex
CREATE INDEX "ro_units_business_id_addressId_idx" ON "ro_units"("business_id", "addressId");

-- CreateIndex
CREATE INDEX "service_jobs_business_id_status_scheduled_at_idx" ON "service_jobs"("business_id", "status", "scheduled_at");

-- AddForeignKey
ALTER TABLE "ro_units" ADD CONSTRAINT "ro_units_addressId_fkey" FOREIGN KEY ("addressId") REFERENCES "CustomerAddress"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "CustomerAddress" ADD CONSTRAINT "CustomerAddress_customerId_fkey" FOREIGN KEY ("customerId") REFERENCES "customers"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "PaymentAllocation" ADD CONSTRAINT "PaymentAllocation_paymentId_fkey" FOREIGN KEY ("paymentId") REFERENCES "payments"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "PaymentAllocation" ADD CONSTRAINT "PaymentAllocation_invoiceId_fkey" FOREIGN KEY ("invoiceId") REFERENCES "invoices"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ProductPhoto" ADD CONSTRAINT "ProductPhoto_productId_fkey" FOREIGN KEY ("productId") REFERENCES "ro_units"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ProductComponent" ADD CONSTRAINT "ProductComponent_productId_fkey" FOREIGN KEY ("productId") REFERENCES "ro_units"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "JobActivity" ADD CONSTRAINT "JobActivity_jobId_fkey" FOREIGN KEY ("jobId") REFERENCES "service_jobs"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

CREATE INDEX site_lines_search ON "CustomerAddress" USING gin (lines gin_trgm_ops);
INSERT INTO "CustomerAddress" (id,business_id,"customerId",lines,city,pincode)
 SELECT id,business_id,id,address,city,pincode FROM customers;
INSERT INTO "CustomerAddress" (id,business_id,"customerId",lines)
 SELECT gen_random_uuid()::text,u.business_id,u.customer_id,u.address FROM ro_units u
 JOIN customers c ON c.id=u.customer_id AND c.business_id=u.business_id
 WHERE nullif(trim(u.address),'') IS NOT NULL AND u.address IS DISTINCT FROM c.address
 GROUP BY u.business_id,u.customer_id,u.address;
UPDATE ro_units u SET "addressId"=coalesce((SELECT a.id FROM "CustomerAddress" a
 WHERE a.business_id=u.business_id AND a."customerId"=u.customer_id AND a.lines=u.address LIMIT 1),u.customer_id),
 status=CASE WHEN is_archived THEN 'ARCHIVED' ELSE 'ACTIVE' END::"ProductStatus";
UPDATE customers SET "phoneNormalized"=right(regexp_replace(phone,'[^0-9]','','g'),10)
 WHERE regexp_replace(phone,'[^0-9]','','g') ~ '^(91|0)?[0-9]{10}$';
UPDATE invoice_line_items l SET "businessId"=i.business_id FROM invoices i WHERE l.invoice_id=i.id;
UPDATE payments p SET "customerId"=i.customer_id,"jobId"=i.service_job_id,
 type=CASE WHEN p.amount_paise<0 THEN 'REFUND' ELSE 'RECEIPT' END::"PaymentType"
 FROM invoices i WHERE p.invoice_id=i.id AND p.business_id=i.business_id;
-- Full allocation only. A payment keeps the original invoice_id, including NULL.
CREATE FUNCTION check_allocation() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM payments p JOIN invoices i ON p.business_id=i.business_id
 WHERE p.id=NEW."paymentId" AND i.id=NEW."invoiceId" AND p.business_id=NEW.business_id
 AND p.invoice_id IS NULL AND p."customerId"=i.customer_id AND p."jobId"=i.service_job_id
 AND p.amount_paise=NEW."amountPaise" AND p.amount_paise>0)
 THEN RAISE EXCEPTION 'Invalid payment allocation'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER validate_allocation BEFORE INSERT ON "PaymentAllocation" FOR EACH ROW EXECUTE FUNCTION check_allocation();
CREATE FUNCTION protect_ledger() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN RAISE EXCEPTION 'Ledger entries are immutable'; END $$;
CREATE TRIGGER immutable_payments BEFORE UPDATE OR DELETE ON payments FOR EACH ROW EXECUTE FUNCTION protect_ledger();
CREATE TRIGGER immutable_allocations BEFORE UPDATE OR DELETE ON "PaymentAllocation" FOR EACH ROW EXECUTE FUNCTION protect_ledger();
COMMIT;
