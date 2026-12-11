-- File: 13_running_sector_coverage.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Window analysis 3: running SUM (real sector geography)
-- Oracle 21c | Execute as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 190
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

-- Business question: as sectors are considered in alphabetical order within
-- a district, how quickly does the number of mapped villages accumulate?
-- Decision: choose which sectors need more patrol post coverage setup.
WITH by_sector AS (
 SELECT d.district_id,d.district_name,s.sector_id,s.sector_name,
 COUNT(v.village_id) AS villages_in_sector
 FROM district d JOIN sector s ON s.district_id=d.district_id
 JOIN cell c ON c.sector_id=s.sector_id JOIN village v ON v.cell_id=c.cell_id
 GROUP BY d.district_id,d.district_name,s.sector_id,s.sector_name
)
SELECT district_name,sector_name,villages_in_sector,
 SUM(villages_in_sector) OVER (
  PARTITION BY district_id ORDER BY sector_name,sector_id
  ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
 ) AS cumulative_villages
FROM by_sector ORDER BY district_name,sector_name,sector_id;
