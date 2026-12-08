-- 03_indexes.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase IV - Oracle 21c, target PDB: MON_20251SEN259_CEDRICK_AB_DB
-- Connect as CEDRICK_ADMIN to the PDB service; NOT CDB$ROOT. No credentials embedded.

SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET VERIFY OFF
SET LINESIZE 180
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK


-- IMPORTANT: run AFTER 07_load_tables.sql to compare plans on real 14,816 village rows.
-- PK/UQ indexes were already created in ABANY_IDX by 02_constraints.sql.
-- Every FK receives an index here (village.cell_id covered by composite prefix).
CREATE INDEX idx_province_snapshot ON province(snapshot_id) TABLESPACE abany_idx;
CREATE INDEX idx_district_province ON district(province_id) TABLESPACE abany_idx;
CREATE INDEX idx_sector_district ON sector(district_id) TABLESPACE abany_idx;
CREATE INDEX idx_cell_sector ON cell(sector_id) TABLESPACE abany_idx;
CREATE INDEX idx_vreview_village ON village_review(village_id) TABLESPACE abany_idx;
CREATE INDEX idx_vreview_snapshot ON village_review(snapshot_id) TABLESPACE abany_idx;

-- 1) Capture baseline, BEFORE the composite/function-based search index exists.
BEGIN
  DBMS_STATS.GATHER_TABLE_STATS(USER,'VILLAGE');
END;
/
DELETE FROM plan_table WHERE statement_id IN ('P4_BEFORE','P4_AFTER');
EXPLAIN PLAN SET STATEMENT_ID='P4_BEFORE' FOR
 SELECT village_id, village_name FROM village
 WHERE cell_id='province-umujyi-wa-kigali-district-nyarugenge-sector-gitega-cell-akabahizi'
 AND UPPER(village_name)='GIHANGA';
PROMPT === QUERY PLAN BEFORE COMPOSITE INDEX ===
SELECT plan_table_output FROM TABLE(DBMS_XPLAN.DISPLAY(NULL,'P4_BEFORE','BASIC +PREDICATE'));

-- 2) One composite index AND function-based index: covers mandatory cell FK,
-- location-specific searches, and case-insensitive name matches.
CREATE INDEX idx_village_cell_name ON village(cell_id, UPPER(village_name))
 TABLESPACE abany_idx;

BEGIN
  DBMS_STATS.GATHER_TABLE_STATS(USER,'VILLAGE');
END;
/
EXPLAIN PLAN SET STATEMENT_ID='P4_AFTER' FOR
 SELECT village_id, village_name FROM village
 WHERE cell_id='province-umujyi-wa-kigali-district-nyarugenge-sector-gitega-cell-akabahizi'
 AND UPPER(village_name)='GIHANGA';
PROMPT === QUERY PLAN AFTER COMPOSITE INDEX ===
SELECT plan_table_output FROM TABLE(DBMS_XPLAN.DISPLAY(NULL,'P4_AFTER','BASIC +PREDICATE'));
-- Compare ACTUAL optimizer choices; do not claim an index scan if Oracle
-- selects a full scan. SQL Developer screenshots must show this genuine output.
COMMIT;

