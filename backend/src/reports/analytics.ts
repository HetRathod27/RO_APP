import { Prisma } from '@prisma/client';

// Keep the report and all monetary sums in PostgreSQL. Rates and totals are integer paise.
export function breakdowns(tx: Prisma.TransactionClient, id: string, start: Date, end: Date) {
  return tx.$queryRaw<{ section: string; label: string; value: string }[]>`
 WITH bounds AS (SELECT ${id}::text tenant, ${start}::timestamptz AT TIME ZONE 'UTC' lo, ${end}::timestamptz AT TIME ZONE 'UTC' hi),
 products AS (SELECT p.id,p.category,p.status,p.is_archived,p.installation_date,p.model,p.color,p."capacityLitres",p."geyserType" FROM ro_units p,bounds WHERE business_id=tenant),
 installs AS (SELECT p.* FROM products p,bounds WHERE installation_date>=lo AND installation_date<hi),
 work AS (SELECT j.id,j.customer_id,j.ro_unit_id,j.status,j.amc_covered,j.assigned_technician_id,
    coalesce(j.kind,j.service_type) kind,j.updated_at,
    coalesce(j.scheduled_at,j.created_at) visit,
    min(coalesce(j.scheduled_at,j.created_at)) FILTER(WHERE j.status='COMPLETED') OVER(PARTITION BY j.ro_unit_id) first_visit
    FROM service_jobs j,bounds WHERE business_id=tenant),
 visits AS (SELECT w.* FROM work w,bounds WHERE visit>=lo AND visit<hi),
 billed AS (SELECT i.total_paise,i.issue_date,coalesce(i."receiptSnapshot"->'product'->>'category',p.category::text) category,
    coalesce(i."receiptSnapshot"->>'serviceType',w.kind) kind FROM invoices i CROSS JOIN bounds b
 LEFT JOIN work w ON w.id=i.service_job_id LEFT JOIN products p ON p.id=w.ro_unit_id
 WHERE i.business_id=b.tenant AND i.issue_date>=lo AND i.issue_date<hi),
 clients AS (SELECT c.id,c.business_id,c.city,c."referenceSource" FROM customers c,bounds WHERE business_id=tenant AND created_at>=lo AND created_at<hi),
 staff AS (SELECT v.*,coalesce(u.name,'—') tech FROM visits v CROSS JOIN bounds b
 LEFT JOIN business_memberships m ON m.business_id=b.tenant AND m.id=v.assigned_technician_id LEFT JOIN users u ON u.id=m.user_id),
 groups AS (
 SELECT 'installed' section,category::text label,count(*) n FROM installs GROUP BY category
 UNION ALL SELECT 'base',category::text,count(*) FROM products WHERE status='ACTIVE' AND NOT is_archived GROUP BY category
 UNION ALL SELECT 'models',model,count(*) FROM installs WHERE category='RO' AND model IS NOT NULL GROUP BY model
 UNION ALL SELECT 'colors',color,count(*) FROM installs WHERE category='RO' AND color IS NOT NULL GROUP BY color
 UNION ALL SELECT 'solar',"capacityLitres"::text||' L',count(*) FROM installs WHERE category='SOLAR' GROUP BY "capacityLitres"
 UNION ALL SELECT 'geyser',"geyserType",count(*) FROM installs WHERE category='GEYSER' GROUP BY "geyserType"
 UNION ALL SELECT 'revenue',category::text,sum(total_paise) FROM billed GROUP BY category
 UNION ALL SELECT 'incomeType',kind,sum(total_paise) FROM billed GROUP BY kind
 UNION ALL SELECT 'sales',CASE WHEN kind='INSTALLATION' THEN 'PRODUCT' WHEN kind IN ('SERVICE','REPAIR') THEN 'SERVICE' ELSE 'UNCLASSIFIED' END,sum(total_paise) FROM billed GROUP BY 2
 UNION ALL SELECT 'months',to_char(month_start,'YYYY-MM'),coalesce(sum(total_paise),0)
 FROM (
   SELECT generate_series(min(m),max(m),interval '1 month') month_start
   FROM (SELECT date_trunc('month',issue_date+interval '330 minutes') m FROM billed) dates
 ) calendar LEFT JOIN billed ON date_trunc('month',issue_date+interval '330 minutes')=month_start GROUP BY month_start
 UNION ALL SELECT 'jobs',status::text,count(*) FROM visits GROUP BY status
 UNION ALL SELECT 'summary','PENDING',count(*) FROM visits WHERE status NOT IN ('CANCELLED','COMPLETED')
 UNION ALL SELECT 'summary','AMC',count(*) FROM visits WHERE status='COMPLETED' AND amc_covered
 UNION ALL SELECT 'summary','REPEAT',count(*) FROM visits v WHERE status='COMPLETED' AND v.ro_unit_id IS NOT NULL AND v.first_visit<v.visit
 UNION ALL SELECT 'workload',tech,count(*) FROM staff GROUP BY tech
 UNION ALL SELECT 'completed',tech,count(*) FROM staff WHERE status='COMPLETED' GROUP BY tech
 UNION ALL SELECT 'activities',a."nameSnapshot",count(*) FROM "JobActivity" a JOIN visits v ON v.id=a."jobId" CROSS JOIN bounds WHERE a.business_id=tenant AND v.status='COMPLETED' GROUP BY 2
 UNION ALL SELECT 'repairs',a."nameSnapshot",count(*) FROM "JobActivity" a JOIN visits v ON v.id=a."jobId" CROSS JOIN bounds WHERE a.business_id=tenant AND v.status='COMPLETED' AND v.kind='REPAIR' GROUP BY 2
 UNION ALL SELECT 'sources',"referenceSource",count(*) FROM clients GROUP BY "referenceSource"
 UNION ALL SELECT 'areas',coalesce(nullif(trim(a.area),''),a.city,c.city),count(distinct c.id) FROM clients c LEFT JOIN "CustomerAddress" a ON c.id=a."customerId" AND c.business_id=a.business_id GROUP BY 2
 UNION ALL SELECT 'customers','NEW',count(*) FROM clients
 UNION ALL SELECT 'customers','RETURNING',count(distinct v.customer_id) FROM visits v CROSS JOIN bounds JOIN customers c ON c.business_id=tenant WHERE c.id=v.customer_id AND c.created_at<lo AND v.status='COMPLETED'
 UNION ALL SELECT 'customers','GAP',count(*) FROM (SELECT customer_id FROM work,bounds WHERE status='COMPLETED' AND kind='SERVICE' AND updated_at<hi GROUP BY customer_id,hi HAVING max(updated_at)<hi-interval '6 months') gaps
 )
 SELECT section,coalesce(nullif(label,''),'—') label,n::text AS value FROM groups
 ORDER BY section, CASE WHEN section='months' THEN label END,n DESC,label`;
}
