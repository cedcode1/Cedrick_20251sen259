-- File: 05_analytics_results.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Execute and spool all four window-function queries
-- Oracle 21c | Execute as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- Real geographic data remains unchanged. Every officer/source/contact fixture is SYNTHETIC.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 190
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

SPOOL screenshots/phase5_analytics_output.txt
SELECT USER AS db_user,SYS_CONTEXT('USERENV','CON_NAME') AS pdb,
 TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS observed_at FROM dual;
PROMPT === 1 ROW_NUMBER: ranked real districts ===
@plsql/analytics/11_district_village_rank.sql
PROMPT === 2 LAG: previous duty shift ===
@plsql/analytics/12_previous_officer_shift.sql
PROMPT === 3 RUNNING SUM: village coverage ===
@plsql/analytics/13_running_sector_coverage.sql
PROMPT === 4 DENSE_RANK: citizen search demand ===
@plsql/analytics/14_citizen_search_demand_rank.sql
PROMPT If operational tables have zero rows, annotate EMPTY as expected, not PASS data fabrication.
SPOOL OFF
