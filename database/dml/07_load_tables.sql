-- 07_load_tables.sql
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


-- Run ONCE after SQL*Loader and 06_clean.sql; parent tables FIRST.
-- If an error occurs, WHENEVER SQLERROR rolls back uncommitted inserts.
SPOOL screenshots/phase4_load_output.txt
SELECT USER AS connected_user, SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
 TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS captured_at FROM dual;
INSERT INTO source_snapshot
 (snapshot_id,country,source_title,source_date,source_version,
  dataset_version,license,code_standard,original_filename,source_url,original_git_sha)
SELECT snapshot_id,country,source_title,TO_DATE(source_date_text,'YYYY-MM-DD'),
 source_version,dataset_version,license,code_standard,original_filename,source_url,original_git_sha
FROM stg_raw_source;

INSERT INTO province(province_id,province_name,snapshot_id)
SELECT r.clean_id,r.clean_name,ss.snapshot_id FROM stg_raw_unit r
JOIN stg_raw_source ss ON ss.original_filename=r.raw_file
WHERE r.raw_level='province';
INSERT INTO district(district_id,district_name,province_id)
SELECT clean_id,clean_name,clean_parent_id FROM stg_raw_unit WHERE raw_level='district';
INSERT INTO sector(sector_id,sector_name,district_id)
SELECT clean_id,clean_name,clean_parent_id FROM stg_raw_unit WHERE raw_level='sector';
INSERT INTO cell(cell_id,cell_name,sector_id)
SELECT clean_id,clean_name,clean_parent_id FROM stg_raw_unit WHERE raw_level='cell';
INSERT INTO village(village_id,village_name,source_nep,cell_id)
SELECT clean_id,clean_name,raw_nep,clean_parent_id FROM stg_raw_unit WHERE raw_level='village';

-- 7 same-cell duplicate-name groups = 14 distinct-ID source village records.
-- Log one OPEN review per affected village; do not delete/merge any of them.
INSERT INTO village_review(village_id,snapshot_id,review_reason,review_note)
SELECT v.village_id,p.snapshot_id,'SAME_CELL_NAME',
 'Identical trimmed village name within the same cell. IDs differ; verify before any merge.'
FROM village v JOIN cell c ON c.cell_id=v.cell_id
 JOIN sector s ON s.sector_id=c.sector_id
 JOIN district d ON d.district_id=s.district_id
 JOIN province p ON p.province_id=d.province_id
 JOIN (
  SELECT cell_id,UPPER(TRIM(village_name)) AS key_name
  FROM village GROUP BY cell_id,UPPER(TRIM(village_name)) HAVING COUNT(*)>1
 ) repeated ON repeated.cell_id=v.cell_id
 AND repeated.key_name=UPPER(TRIM(v.village_name));

COMMIT;
PROMPT === LOADED COUNTS (EXPECTED: 5,5,30,416,2142,14816,14 REVIEW FLAGS) ===
SELECT 'SOURCE_SNAPSHOT' AS entity,COUNT(*) AS row_count FROM source_snapshot
UNION ALL SELECT 'PROVINCE',COUNT(*) FROM province
UNION ALL SELECT 'DISTRICT',COUNT(*) FROM district
UNION ALL SELECT 'SECTOR',COUNT(*) FROM sector
UNION ALL SELECT 'CELL',COUNT(*) FROM cell
UNION ALL SELECT 'VILLAGE',COUNT(*) FROM village
UNION ALL SELECT 'VILLAGE_REVIEW',COUNT(*) FROM village_review;
SPOOL OFF

