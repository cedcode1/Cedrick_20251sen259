-- 09_cascade_tests.sql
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


-- Demonstrate all three Oracle delete rules with real IDs and rolled-back fixtures.
-- The CORE geography uses NO ACTION. Only review rows use CASCADE/SET NULL.
SPOOL screenshots/phase5_phaseiv_delete_rules_output.txt
SELECT USER AS connected_user, SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
 TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS captured_at FROM dual;
DECLARE
 v_cell VARCHAR2(250);
 v_existing_village VARCHAR2(100);
 n NUMBER;
BEGIN
 SELECT MIN(cell_id) INTO v_cell FROM cell;
 SELECT MIN(village_id) INTO v_existing_village FROM village;

 -- CASCADE on VILLAGE_REVIEW -> VILLAGE: remove only the synthetic fixture.
 SAVEPOINT test_cascade;
 INSERT INTO village(village_id,village_name,source_nep,cell_id)
 VALUES('village-phase4-cascade-test','Temporary test only','GE',v_cell);
 INSERT INTO village_review(village_id,review_reason,review_note)
 VALUES('village-phase4-cascade-test','MANUAL_REVIEW','Temporary cascade test');
 DELETE FROM village WHERE village_id='village-phase4-cascade-test';
 SELECT COUNT(*) INTO n FROM village_review WHERE village_id='village-phase4-cascade-test';
 IF n<>0 THEN RAISE_APPLICATION_ERROR(-20160,'CASCADE failed'); END IF;
 DBMS_OUTPUT.PUT_LINE('PASS CASCADE: deleting test village deleted dependent review.');
 ROLLBACK TO test_cascade;

 -- SET NULL on VILLAGE_REVIEW -> SOURCE_SNAPSHOT, review survives.
 SAVEPOINT test_setnull;
 INSERT INTO source_snapshot(snapshot_id,country,source_title,source_date,source_version,
 dataset_version,license,code_standard,original_filename,source_url,original_git_sha)
 VALUES('phase4-test-snapshot','Rwanda','Temporary test',DATE '2019-07-03',
 'test','test','CC-BY-4.0','test','phase4-test-source.json',
 'https://example.invalid/phase4-test',RPAD('f',40,'f'));
 INSERT INTO village_review(village_id,snapshot_id,review_reason,review_note)
 VALUES(v_existing_village,'phase4-test-snapshot','MANUAL_REVIEW','Temporary set-null test');
 DELETE FROM source_snapshot WHERE snapshot_id='phase4-test-snapshot';
 SELECT COUNT(*) INTO n FROM village_review
 WHERE village_id=v_existing_village AND review_reason='MANUAL_REVIEW' AND snapshot_id IS NULL;
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20161,'SET NULL failed'); END IF;
 DBMS_OUTPUT.PUT_LINE('PASS SET NULL: review kept; missing source reference became NULL.');
 ROLLBACK TO test_setnull;

 -- NO ACTION: use a synthetic cell and village, never a real source parent.
 SAVEPOINT test_restrict;
 INSERT INTO cell(cell_id,cell_name,sector_id)
 SELECT 'cell-phase4-noaction-test','Temporary constraint test',MIN(sector_id) FROM sector;
 INSERT INTO village(village_id,village_name,source_nep,cell_id)
 VALUES('village-phase4-noaction-test','Temporary constraint test','GE','cell-phase4-noaction-test');
 BEGIN
  DELETE FROM cell WHERE cell_id='cell-phase4-noaction-test';
  RAISE_APPLICATION_ERROR(-20162,'NO ACTION failed: deleted occupied cell');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE<>-2292 THEN RAISE; END IF;
  DBMS_OUTPUT.PUT_LINE('PASS NO ACTION: Oracle -2292 prevented deleting occupied cell. '||SQLERRM);
 END;
 ROLLBACK TO test_restrict;
 DBMS_OUTPUT.PUT_LINE('PASS: CASCADE, SET NULL and NO ACTION tested without changing real data.');
END;
/
ROLLBACK;
SPOOL OFF

