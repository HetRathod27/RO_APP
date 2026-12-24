ALTER TABLE "service_jobs" ADD COLUMN "installation_address_id" TEXT
  REFERENCES "CustomerAddress"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
