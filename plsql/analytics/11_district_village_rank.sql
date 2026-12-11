-- File: 11_district_village_rank.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Window analysis 1: ROW_NUMBER (real geographic data)
-- Oracle 21c | Execute as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 190
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

-- Business question: which districts have the greatest village coverage within
-- their own provinces? Decision: prioritize patrol-post mapping and map UX.
-- Works on 30 genuine districts even without any officer records.
WITH counts AS (
 SELECT p.province_name, p.province_id, d.district_name, d.district_id,
        COUNT(v.village_id) AS village_count
 FROM province p JOIN district d ON d.province_id=p.province_id
 JOIN sector s ON s.district_id=d.district_id
 JOIN cell c ON c.sector_id=s.sector_id
 JOIN village v ON v.cell_id=c.cell_id
 GROUP BY p.province_name,p.province_id,d.district_name,d.district_id
), ranked AS (
 SELECT counts.*,
        ROW_NUMBER() OVER (PARTITION BY province_id
          ORDER BY village_count DESC,district_id) AS within_province_rank
 FROM counts
)
SELECT province_name,district_name,village_count,within_province_rank
FROM ranked WHERE within_province_rank<=3
ORDER BY province_name,within_province_rank;
