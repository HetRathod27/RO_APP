import { Prisma } from '@prisma/client';

// Keep the report and all monetary sums in PostgreSQL. Rates and totals are integer paise.
export function breakdowns(tx: Prisma.TransactionClient, id: string, start: Date, end: Date) {
  return tx.$queryRaw<{ section: string; label: string; value: string }[]>`
 WITH bounds AS (SELECT ${id}::text tenant, ${start}::timestamptz AT TIME ZONE 'UTC' lo, ${end}::timestamptz AT TIME ZONE 'UTC' hi),
 products AS (SELECT p.* FROM ro_units p,bounds WHERE business_id=tenant),
 installs AS (SELECT p.* FROM products p,bounds WHERE installation_date>=lo AND installation_date<hi),
 work AS (SELECT j.*,coalesce(j.scheduled_at,j.created_at) visit FROM service_jobs j,bounds WHERE business_id=tenant),
 visits AS (SELECT w.* FROM work w,bounds WHERE visit>=lo AND visit<hi),
 billed AS (SELECT i.total_paise,i.issue_date,p.category,w.kind FROM invoices i CROSS JOIN bounds b
 LEFT JOIN work w ON w.id=i.service_job_id LEFT JOIN products p ON p.id=w.ro_unit_id
 WHERE i.business_id=b.tenant AND i.issue_date>=lo AND i.issue_date<hi),
 clients AS (SELECT c.* FROM customers c,bounds WHERE business_id=tenant AND created_at>=lo AND created_at<hi),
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
 UNION ALL SELECT 'months',to_char(issue_date+interval '330 minutes','YYYY-MM'),sum(total_paise) FROM billed GROUP BY 2
 UNION ALL SELECT 'jobs',status::text,count(*) FROM visits GROUP BY status
 UNION ALL SELECT 'summary','PENDING',count(*) FROM visits WHERE status NOT IN ('CANCELLED','COMPLETED')
 UNION ALL SELECT 'summary','AMC',count(*) FROM visits WHERE status='COMPLETED' AND amc_covered
 UNION ALL SELECT 'summary','REPEAT',count(*) FROM visits v WHERE status='COMPLETED' AND EXISTS(SELECT FROM work w WHERE w.ro_unit_id=v.ro_unit_id AND w.status='COMPLETED' AND w.visit<v.visit)
 UNION ALL SELECT 'workload',tech,count(*) FROM staff GROUP BY tech
 UNION ALL SELECT 'completed',tech,count(*) FROM staff WHERE status='COMPLETED' GROUP BY tech
 UNION ALL SELECT 'activities',a."nameSnapshot",count(*) FROM "JobActivity" a JOIN visits v ON v.id=a."jobId" CROSS JOIN bounds WHERE a.business_id=tenant AND v.status='COMPLETED' GROUP BY 2
 UNION ALL SELECT 'sources',"referenceSource",count(*) FROM clients GROUP BY "referenceSource"
 UNION ALL SELECT 'areas',coalesce(a.area,a.city),count(distinct a."customerId") FROM "CustomerAddress" a JOIN clients c ON c.id=a."customerId" AND c.business_id=a.business_id GROUP BY 2
 UNION ALL SELECT 'customers','NEW',count(*) FROM clients
 UNION ALL SELECT 'customers','RETURNING',count(distinct v.customer_id) FROM visits v CROSS JOIN bounds JOIN customers c ON c.business_id=tenant WHERE c.id=v.customer_id AND c.created_at<lo AND v.status='COMPLETED'
 UNION ALL SELECT 'customers','GAP',count(*) FROM (SELECT customer_id FROM work,bounds WHERE status='COMPLETED' AND service_type='SERVICE' AND visit<hi GROUP BY customer_id,hi HAVING max(visit)<hi-interval '6 months') gaps
 )
 SELECT section,coalesce(nullif(label,''),'—') label,n::text AS value FROM groups
 ORDER BY section, CASE WHEN section='months' THEN label END,n DESC,label`;
}
