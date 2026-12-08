-- phase4_queries.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase IV - Oracle 21c, target PDB: MON_20251SEN259_CEDRICK_AB_DB
-- Connect as CEDRICK_ADMIN to this PDB, not SYS/CDB$ROOT.

SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET VERIFY OFF
SET LINESIZE 185
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK


-- Real data queries; expected results may vary only if source data changes.
SPOOL screenshots/phase4_query_results.txt
SELECT USER AS connected_user, SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
 TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS captured_at FROM dual;
PROMPT A. JOIN: village -> all administrative ancestors.
SELECT * FROM vw_village_location WHERE UPPER(village_name)='GIHANGA' AND ROWNUM<=10;
PROMPT B. GROUP BY: villages per province.
SELECT province_name,SUM(village_count) AS villages FROM vw_district_counts
 GROUP BY province_name ORDER BY villages DESC;
PROMPT C. SUBQUERY: villages in all Gitega sectors.
SELECT village_id,village_name FROM village
 WHERE cell_id IN (SELECT c.cell_id FROM cell c
 JOIN sector s ON s.sector_id=c.sector_id
 WHERE UPPER(s.sector_name)='GITEGA') AND ROWNUM<=15;
PROMPT D. All 3 views queried.
SELECT COUNT(*) AS readable_location_rows FROM vw_village_location;
SELECT COUNT(*) AS district_summary_rows FROM vw_district_counts;
SELECT COUNT(*) AS read_only_public_rows FROM vw_public_villages;
PROMPT E. Data-quality flagged villages.
SELECT v.village_id,v.village_name,v.cell_id,r.review_status
 FROM village_review r JOIN village v ON v.village_id=r.village_id
 WHERE r.review_reason='SAME_CELL_NAME' ORDER BY v.cell_id,v.village_name;
SPOOL OFF

