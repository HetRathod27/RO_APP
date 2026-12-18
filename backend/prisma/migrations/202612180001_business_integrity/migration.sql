BEGIN;
ALTER TABLE inventory_items ADD COLUMN unit_price_paise BIGINT;
ALTER TABLE amc_contracts ADD COLUMN amount_paise BIGINT;
-- Only unwind booking charges where the complete ledger matches the previous counter.
WITH counts AS (
 SELECT business_id,amc_contract_id,count(*) booked,
 count(*) FILTER (WHERE status='COMPLETED') completed
 FROM service_jobs WHERE amc_covered GROUP BY business_id,amc_contract_id
)
UPDATE amc_contracts a SET visits_used=c.completed
FROM counts c WHERE a.id=c.amc_contract_id AND a.business_id=c.business_id
 AND a.visits_used=c.booked AND c.completed<c.booked;
COMMIT;
