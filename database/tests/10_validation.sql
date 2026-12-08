-- 10_validation.sql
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


-- Run LAST, on the real local PDB; save genuine proof for the lecturer.
SPOOL screenshots/phase4_validation_output.txt
PROMPT === IDENTITY / CAPTURE TIME ===
SELECT USER AS connected_user, SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
 TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS captured_at FROM dual;
PROMPT === STAGING VS 3NF COUNTS ===
SELECT 'STAGE_UNITS' AS item,COUNT(*) AS row_count FROM stg_raw_unit
UNION ALL SELECT 'SOURCE_FILES',COUNT(*) FROM stg_raw_source
UNION ALL SELECT 'PROVINCE',COUNT(*) FROM province
UNION ALL SELECT 'DISTRICT',COUNT(*) FROM district
UNION ALL SELECT 'SECTOR',COUNT(*) FROM sector
UNION ALL SELECT 'CELL',COUNT(*) FROM cell
UNION ALL SELECT 'VILLAGE',COUNT(*) FROM village
UNION ALL SELECT 'REVIEWS',COUNT(*) FROM village_review;
PROMPT === PARENTS MISSING: EXPECT ALL ZERO ===
SELECT 'DISTRICT->PROVINCE' AS link,COUNT(*) AS orphan_rows FROM district d
 WHERE NOT EXISTS(SELECT 1 FROM province p WHERE p.province_id=d.province_id)
UNION ALL SELECT 'SECTOR->DISTRICT',COUNT(*) FROM sector s
 WHERE NOT EXISTS(SELECT 1 FROM district d WHERE d.district_id=s.district_id)
UNION ALL SELECT 'CELL->SECTOR',COUNT(*) FROM cell c
 WHERE NOT EXISTS(SELECT 1 FROM sector s WHERE s.sector_id=c.sector_id)
UNION ALL SELECT 'VILLAGE->CELL',COUNT(*) FROM village v
 WHERE NOT EXISTS(SELECT 1 FROM cell c WHERE c.cell_id=v.cell_id)
UNION ALL SELECT 'PROVINCE->SOURCE',COUNT(*) FROM province p
 WHERE NOT EXISTS(SELECT 1 FROM source_snapshot s WHERE s.snapshot_id=p.snapshot_id)
UNION ALL SELECT 'REVIEW->VILLAGE',COUNT(*) FROM village_review r
 WHERE NOT EXISTS(SELECT 1 FROM village v WHERE v.village_id=r.village_id);
PROMPT === ALL CONSTRAINTS MUST BE ENABLED AND VALIDATED ===
SELECT table_name, constraint_name, constraint_type, status, validated, delete_rule
 FROM user_constraints
 WHERE table_name IN ('SOURCE_SNAPSHOT','PROVINCE','DISTRICT','SECTOR',
 'CELL','VILLAGE','VILLAGE_REVIEW')
 ORDER BY table_name,constraint_name;
SELECT COUNT(*) AS disabled_or_unvalidated FROM user_constraints
 WHERE table_name IN ('SOURCE_SNAPSHOT','PROVINCE','DISTRICT','SECTOR',
 'CELL','VILLAGE','VILLAGE_REVIEW')
 AND (status<>'ENABLED' OR validated<>'VALIDATED');
PROMPT === REAL JOIN, GROUP BY, SUBQUERY, VIEWS ===
SELECT * FROM vw_village_location WHERE ROWNUM<=5;
SELECT * FROM vw_district_counts WHERE ROWNUM<=5;
SELECT village_id,village_name FROM village
 WHERE cell_id IN (SELECT cell_id FROM cell WHERE sector_id IN
 (SELECT sector_id FROM sector WHERE UPPER(sector_name)='GITEGA'))
 AND ROWNUM<=10;
SELECT * FROM vw_public_villages WHERE ROWNUM<=5;
PROMPT === END OF READ-ONLY VALIDATION ===
SPOOL OFF

