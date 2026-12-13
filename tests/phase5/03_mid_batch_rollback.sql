-- File: 03_mid_batch_rollback.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Prove a failed FORALL event insert leaves no partial officers
-- Oracle 21c | Execute as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- Real geographic data remains unchanged. Every officer/source/contact fixture is SYNTHETIC.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 190
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

SPOOL screenshots/phase5_rollback_proof.txt
SELECT USER AS db_user,SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
DECLARE
 v_source personnel_source.source_code%TYPE:='P5_DEMO_ATOMIC';
 v_input pkg_p5_personnel_intake.t_input_rows;
 v_created PLS_INTEGER; v_skipped PLS_INTEGER;
 v_count NUMBER;
 PROCEDURE assert_true(p_ok BOOLEAN,p_label VARCHAR2) IS
 BEGIN
  IF p_ok IS NULL OR NOT p_ok THEN
   RAISE_APPLICATION_ERROR(-20921,'FAIL: '||p_label);
  END IF;
  DBMS_OUTPUT.PUT_LINE('PASS: '||p_label);
 END;
BEGIN
 SAVEPOINT p5_total_demo;
 INSERT INTO personnel_source(source_code,source_label)
 VALUES(v_source,'SYNTHETIC PHASE V TRANSACTION TEST');

 v_input(1).external_ref:='P5_ORIGINAL';
 v_input(1).public_alias:='SYNTHETIC SEED';
 v_input(1).village_id:='village-11010102';
 v_input(1).external_event_id:='EVENT_SEEDED';
 v_input(1).effective_at:=SYSTIMESTAMP;
 pkg_p5_personnel_intake.import_demo_batch(v_source,v_input,v_created,v_skipped);
 assert_true(v_created=1,'Baseline enrollment committed to current uncommitted transaction');

 v_input.DELETE;
 v_input(1).external_ref:='P5_SHOULD_ROLLBACK_1';
 v_input(1).public_alias:='SYNTHETIC ROLLBACK A';
 v_input(1).village_id:='village-11010102';
 v_input(1).external_event_id:='EVENT_FRESH';
 v_input(1).effective_at:=SYSTIMESTAMP;
 v_input(2).external_ref:='P5_SHOULD_ROLLBACK_2';
 v_input(2).public_alias:='SYNTHETIC ROLLBACK B';
 v_input(2).village_id:='village-11010102';
 v_input(2).external_event_id:='EVENT_SEEDED'; -- unique conflict AFTER officer FORALL
 v_input(2).effective_at:=SYSTIMESTAMP;

 BEGIN
  pkg_p5_personnel_intake.import_demo_batch(v_source,v_input,v_created,v_skipped);
  RAISE_APPLICATION_ERROR(-20922,'Failed import unexpectedly succeeded');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE=-20922 THEN RAISE; END IF;
  assert_true(SQLCODE=-20811,'Mid-batch event collision raised controlled error -20811');
 END;

 SELECT COUNT(*) INTO v_count FROM officer_reference WHERE source_code=v_source
  AND external_officer_ref LIKE 'P5_SHOULD_ROLLBACK%';
 assert_true(v_count=0,'No partially enrolled officers from failed batch');
 SELECT COUNT(*) INTO v_count FROM personnel_event WHERE source_code=v_source
  AND external_event_id='EVENT_FRESH';
 assert_true(v_count=0,'No partial event from failed batch');
 SELECT COUNT(*) INTO v_count FROM officer_reference WHERE source_code=v_source;
 assert_true(v_count=1,'Pre-existing source officer survived package SAVEPOINT rollback');
 ROLLBACK TO p5_total_demo;
 SELECT COUNT(*) INTO v_count FROM officer_reference WHERE source_code=v_source;
 assert_true(v_count=0,'Caller ROLLBACK removed all synthetic fixtures');
 DBMS_OUTPUT.PUT_LINE('ALL PHASE V ATOMICITY TESTS PASSED.');
EXCEPTION WHEN OTHERS THEN
 ROLLBACK TO p5_total_demo;
 DBMS_OUTPUT.PUT_LINE('FAIL + cleanup: '||SQLERRM);
 RAISE;
END;
/
ROLLBACK;
SPOOL OFF
