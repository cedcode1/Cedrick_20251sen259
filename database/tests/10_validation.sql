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
COLUMN validation_log NEW_VALUE validation_log NOPRINT
SELECT CASE WHEN EXISTS(SELECT 1 FROM user_tables WHERE table_name='P5_OPER_LOCK') THEN 'screenshots/phase5_phase4_regression_validation.txt' ELSE 'screenshots/phase4_validation_output.txt' END validation_log FROM dual;
SPOOL &validation_log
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

PROMPT === CITIZEN-FIRST OPERATIONAL SCHEMA VALIDATION ===
SELECT table_name FROM user_tables
 WHERE table_name IN ('PERSONNEL_SOURCE','AUTHORITY_USER','OFFICER_REFERENCE',
 'PERSONNEL_EVENT','PATROL_POST','POST_COVERAGE','DUTY_SHIFT','DUTY_ASSIGNMENT',
 'DUTY_ATTENDANCE','DUTY_CHANGE_LOG','PUBLIC_DUTY_CONTACT',
 'CITIZEN_LOCATION_PREF','CONTACT_LOOKUP_AUDIT') ORDER BY table_name;
SELECT COUNT(*) AS expected_20_permanent_tables FROM user_tables
 WHERE table_name IN ('SOURCE_SNAPSHOT','PROVINCE','DISTRICT','SECTOR','CELL','VILLAGE',
 'VILLAGE_REVIEW','PERSONNEL_SOURCE','AUTHORITY_USER','OFFICER_REFERENCE','PERSONNEL_EVENT',
 'PATROL_POST','POST_COVERAGE','DUTY_SHIFT','DUTY_ASSIGNMENT','DUTY_ATTENDANCE',
 'DUTY_CHANGE_LOG','PUBLIC_DUTY_CONTACT','CITIZEN_LOCATION_PREF','CONTACT_LOOKUP_AUDIT');
SELECT COUNT(*) AS expected_26_fk_constraints FROM user_constraints
 WHERE constraint_type='R'
 AND table_name IN ('SOURCE_SNAPSHOT','PROVINCE','DISTRICT','SECTOR','CELL','VILLAGE',
 'VILLAGE_REVIEW','PERSONNEL_SOURCE','AUTHORITY_USER','OFFICER_REFERENCE','PERSONNEL_EVENT',
 'PATROL_POST','POST_COVERAGE','DUTY_SHIFT','DUTY_ASSIGNMENT','DUTY_ATTENDANCE',
 'DUTY_CHANGE_LOG','PUBLIC_DUTY_CONTACT','CITIZEN_LOCATION_PREF','CONTACT_LOOKUP_AUDIT');
SELECT constraint_name,table_name,status,validated FROM user_constraints
 WHERE table_name IN ('PERSONNEL_SOURCE','AUTHORITY_USER','OFFICER_REFERENCE',
 'PERSONNEL_EVENT','PATROL_POST','POST_COVERAGE','DUTY_SHIFT','DUTY_ASSIGNMENT',
 'DUTY_ATTENDANCE','DUTY_CHANGE_LOG','PUBLIC_DUTY_CONTACT',
 'CITIZEN_LOCATION_PREF','CONTACT_LOOKUP_AUDIT')
 AND (status <> 'ENABLED' OR validated <> 'VALIDATED');
SELECT object_name,object_type,status FROM user_objects
 WHERE object_name IN ('VW_VERIFIED_DUTY_CONTACTS','VW_SUPERVISOR_DUTY_PLAN',
 'VW_ACTIVE_COVERAGE_SUMMARY','PKG_ABANYERONDO')
 ORDER BY object_type,object_name;
SELECT COUNT(*) AS currently_verified_duty_rows FROM vw_verified_duty_contacts;
SELECT COUNT(*) AS lookup_audit_rows FROM contact_lookup_audit;
PROMPT === COMPLETE SCHEMA / INDEX / COMPILATION AUDIT ===
COLUMN table_name FORMAT A26
COLUMN constraint_name FORMAT A36
COLUMN index_name FORMAT A36
SELECT table_name,constraint_name,constraint_type,status,validated,delete_rule
 FROM user_constraints ORDER BY table_name,constraint_name;
SELECT index_name,table_name,index_type,uniqueness,tablespace_name,status
 FROM user_indexes ORDER BY table_name,index_name;
SELECT name,type,line,position,text FROM user_errors ORDER BY name,sequence;
DECLARE
 n NUMBER;
 PROCEDURE require_count(label VARCHAR2,actual NUMBER,expected NUMBER) IS
 BEGIN
  IF actual<>expected THEN RAISE_APPLICATION_ERROR(-20810,label||': expected '||expected||', got '||actual); END IF;
  DBMS_OUTPUT.PUT_LINE('PASS: '||label||' = '||actual);
 END;
BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB'
 THEN RAISE_APPLICATION_ERROR(-20811,'Wrong validation user or PDB'); END IF;
 SELECT COUNT(*) INTO n FROM user_tables WHERE table_name IN ('SOURCE_SNAPSHOT','PROVINCE','DISTRICT','SECTOR','CELL','VILLAGE','VILLAGE_REVIEW','PERSONNEL_SOURCE','AUTHORITY_USER','OFFICER_REFERENCE','PERSONNEL_EVENT','PATROL_POST','POST_COVERAGE','DUTY_SHIFT','DUTY_ASSIGNMENT','DUTY_ATTENDANCE','DUTY_CHANGE_LOG','PUBLIC_DUTY_CONTACT','CITIZEN_LOCATION_PREF','CONTACT_LOOKUP_AUDIT','STG_RAW_UNIT','STG_RAW_SOURCE'); require_count('20 original application + 2 staging tables',n,22);
 SELECT COUNT(*) INTO n FROM user_tables WHERE table_name NOT IN ('SOURCE_SNAPSHOT','PROVINCE','DISTRICT','SECTOR','CELL','VILLAGE','VILLAGE_REVIEW','PERSONNEL_SOURCE','AUTHORITY_USER','OFFICER_REFERENCE','PERSONNEL_EVENT','PATROL_POST','POST_COVERAGE','DUTY_SHIFT','DUTY_ASSIGNMENT','DUTY_ATTENDANCE','DUTY_CHANGE_LOG','PUBLIC_DUTY_CONTACT','CITIZEN_LOCATION_PREF','CONTACT_LOOKUP_AUDIT','STG_RAW_UNIT','STG_RAW_SOURCE','P5_OPER_LOCK','P5_SEARCH_RESULT','PERSONNEL_ROSTER_DOCUMENT','P5_PLAN_TARGET','P5_FEED_EVENT','P5_WORKFLOW_AUDIT','HOLIDAYS','P6_DML_AUDIT'); require_count('Unexpected tables outside approved Phase IV/V/VI schema',n,0);
 SELECT COUNT(*) INTO n FROM user_tables WHERE table_name IN ('HOLIDAYS','P6_DML_AUDIT');
 IF n>0 THEN require_count('Complete Phase VI durable extension',n,2); END IF;
 SELECT COUNT(*) INTO n FROM user_constraints WHERE constraint_type='R' AND table_name IN ('SOURCE_SNAPSHOT','PROVINCE','DISTRICT','SECTOR','CELL','VILLAGE','VILLAGE_REVIEW','PERSONNEL_SOURCE','AUTHORITY_USER','OFFICER_REFERENCE','PERSONNEL_EVENT','PATROL_POST','POST_COVERAGE','DUTY_SHIFT','DUTY_ASSIGNMENT','DUTY_ATTENDANCE','DUTY_CHANGE_LOG','PUBLIC_DUTY_CONTACT','CITIZEN_LOCATION_PREF','CONTACT_LOOKUP_AUDIT','STG_RAW_UNIT','STG_RAW_SOURCE') AND constraint_name<>'FK_OP_AUTO_CELL'; require_count('Original foreign keys',n,26);
 SELECT COUNT(*) INTO n FROM user_tables WHERE table_name IN ('PERSONNEL_ROSTER_DOCUMENT','P5_PLAN_TARGET','P5_FEED_EVENT','P5_WORKFLOW_AUDIT');
 IF n>0 THEN require_count('Complete Phase V durable extension',n,4); END IF;
 SELECT COUNT(*) INTO n FROM source_snapshot; require_count('Source snapshots',n,5);
 SELECT COUNT(*) INTO n FROM province; require_count('Provinces',n,5);
 SELECT COUNT(*) INTO n FROM district; require_count('Districts',n,30);
 SELECT COUNT(*) INTO n FROM sector; require_count('Sectors',n,416);
 SELECT COUNT(*) INTO n FROM cell; require_count('Cells',n,2142);
 SELECT COUNT(*) INTO n FROM village; require_count('Villages',n,14816);
 SELECT COUNT(*) INTO n FROM village_review; require_count('Distinct-ID village review flags',n,14);
 -- Oracle reports WITH READ ONLY as a view-level O marker with NOT VALIDATED.
 -- It is not a table data-integrity constraint; real DML rejection is tested in 08.
 -- Keep the full metadata listing above, and validate every actual table constraint.
 SELECT COUNT(*) INTO n FROM user_constraints WHERE constraint_type IN ('P','U','R','C')
  AND (status<>'ENABLED' OR validated<>'VALIDATED');
 require_count('Disabled or unvalidated table constraints',n,0);
 SELECT COUNT(*) INTO n FROM user_constraints WHERE constraint_name LIKE 'SYS\_C%' ESCAPE '\';
 require_count('System-named constraints',n,0);
 SELECT COUNT(*) INTO n FROM user_tables WHERE tablespace_name<>'ABANY_DATA';
 require_count('Tables outside ABANY_DATA',n,0);
 SELECT COUNT(*) INTO n FROM user_indexes WHERE index_type<>'LOB' AND (tablespace_name<>'ABANY_IDX' OR status<>'VALID');
 -- Oracle-managed CLOB indexes reside with their LOB storage; not normal B-tree indexes.
 require_count('Invalid indexes or indexes outside ABANY_IDX',n,0);
 SELECT COUNT(*) INTO n FROM user_objects WHERE status<>'VALID'; require_count('Invalid objects',n,0);
 SELECT COUNT(*) INTO n FROM user_errors; require_count('Compilation errors',n,0);
 SELECT COUNT(*) INTO n FROM user_constraints fk WHERE fk.constraint_type='R'
 AND NOT EXISTS (SELECT 1 FROM user_indexes ix WHERE ix.table_name=fk.table_name
  AND NOT EXISTS (SELECT 1 FROM user_cons_columns fc WHERE fc.constraint_name=fk.constraint_name
   AND NOT EXISTS (SELECT 1 FROM user_ind_columns ic WHERE ic.index_name=ix.index_name
    AND ic.table_name=fk.table_name AND ic.column_position=fc.position AND ic.column_name=fc.column_name)));
 require_count('Foreign keys without a leading-column index',n,0);
 DBMS_OUTPUT.PUT_LINE('PASS: all schema, geography, constraint, index and compilation assertions passed');
END;
/
PROMPT === END OF READ-ONLY VALIDATION ===
SPOOL OFF

