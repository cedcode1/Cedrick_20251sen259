-- 08_constraint_tests.sql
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


-- Run only AFTER real data load. All deliberately invalid DML is rolled back.
SPOOL screenshots/phase5_phaseiv_constraint_tests_output.txt
SELECT USER AS connected_user, SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
 TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS captured_at FROM dual;
DECLARE
 n NUMBER;
 PROCEDURE expect_failure(label_text VARCHAR2, sql_text VARCHAR2, expected_code NUMBER) IS
 BEGIN
   SAVEPOINT test_one;
   BEGIN
     EXECUTE IMMEDIATE sql_text;
     RAISE_APPLICATION_ERROR(-20150,'TEST FAILED: invalid statement succeeded for '||label_text);
   EXCEPTION WHEN OTHERS THEN
     IF SQLCODE<>expected_code THEN
       DBMS_OUTPUT.PUT_LINE('UNEXPECTED ERROR: '||label_text||' '||SQLERRM);
       RAISE;
     END IF;
     DBMS_OUTPUT.PUT_LINE('PASS: '||label_text||' -> Oracle '||SQLCODE||' '||SQLERRM);
   END;
   ROLLBACK TO test_one;
 END;
BEGIN
 expect_failure('PRIMARY KEY',
 'INSERT INTO province(province_id,province_name,snapshot_id) SELECT province_id,province_name,snapshot_id FROM province WHERE ROWNUM=1',-1);
 expect_failure('FOREIGN KEY',
 'INSERT INTO district(district_id,district_name,province_id) VALUES(''phase4_invalid_district'',''Fake'',''missing_province_999'')',-2291);
 expect_failure('NOT NULL',
 'INSERT INTO province(province_id,province_name,snapshot_id) SELECT NULL,province_name,snapshot_id FROM province WHERE ROWNUM=1',-1400);
 expect_failure('UNIQUE',
 'INSERT INTO source_snapshot(snapshot_id,country,source_title,source_date,source_version,dataset_version,license,code_standard,original_filename,source_url,original_git_sha) SELECT ''phase4_fake'',country,source_title,source_date,source_version,dataset_version,license,code_standard,original_filename,source_url,original_git_sha FROM source_snapshot WHERE ROWNUM=1',-1);
 expect_failure('CHECK',
 'INSERT INTO village_review(village_id,review_reason,review_status,review_note) SELECT MIN(village_id),''MANUAL_REVIEW'',''NOT_A_VALID_STATUS'',''test'' FROM village',-2290);
 expect_failure('READ ONLY VIEW',
 'UPDATE vw_public_villages SET village_name=''forbidden'' WHERE 1=0',-42399);
 SAVEPOINT default_test;
 INSERT INTO village_review(village_id,review_reason,review_note)
 SELECT MIN(village_id),'MANUAL_REVIEW','Check DEFAULT on review_status, created_at and review_id' FROM village;
 SELECT COUNT(*) INTO n FROM village_review
  WHERE review_reason='MANUAL_REVIEW' AND review_status='OPEN'
  AND created_at IS NOT NULL AND review_id IS NOT NULL;
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20151,'DEFAULT failed'); END IF;
 DBMS_OUTPUT.PUT_LINE('PASS: DEFAULT populated OPEN, timestamp and sequence ID.');
 ROLLBACK TO default_test;
 DBMS_OUTPUT.PUT_LINE('PASS: all negative tests rolled back; real rows preserved.');
END;
/
ROLLBACK;
PROMPT === CONSTRAINT STATES ===
SELECT table_name,constraint_name,constraint_type,status,validated
 FROM user_constraints
 WHERE table_name IN ('SOURCE_SNAPSHOT','PROVINCE','DISTRICT','SECTOR',
 'CELL','VILLAGE','VILLAGE_REVIEW')
 ORDER BY table_name,constraint_type,constraint_name;
SPOOL OFF

