-- File: 14_citizen_search_demand_rank.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Window analysis 4: DENSE_RANK (citizen demand)
-- Oracle 21c | Execute as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 190
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

-- Business question: which districts are searched most frequently by
-- citizens, and how many searches returned no verified contact?
-- Decision: review coverage/verification gaps without falsely inventing staff.
-- The query can return zero rows until actual/synthetic search audits exist.
WITH demand AS (
 SELECT d.district_id,d.district_name,
        COUNT(a.lookup_id) AS search_count,
        SUM(CASE WHEN a.fallback_used='Y' THEN 1 ELSE 0 END) AS fallback_count
 FROM district d LEFT JOIN contact_lookup_audit a
   ON a.search_level='DISTRICT' AND a.search_key=d.district_id
 GROUP BY d.district_id,d.district_name
)
SELECT district_name,search_count,fallback_count,
 DENSE_RANK() OVER (ORDER BY search_count DESC) AS demand_rank
FROM demand WHERE search_count>0 ORDER BY demand_rank,district_name;
