-- File: 02_invalid_and_boundary.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Invalid/edge cases for every new function and procedure
-- Oracle 21c | Execute as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- Real geographic data remains unchanged. Every officer/source/contact fixture is SYNTHETIC.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 190
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

SPOOL screenshots/phase5_invalid_results.txt
SELECT USER AS db_user,SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
DECLARE
 v_alias officer_reference.public_alias%TYPE:='Bad';
 v_id NUMBER; v_status duty_assignment.assignment_status%TYPE;
 v_number NUMBER; v_created PLS_INTEGER; v_skipped PLS_INTEGER;
 v_source personnel_source.source_code%TYPE:='P5_DEMO_INVALID';
 v_rows pkg_p5_personnel_intake.t_input_rows;
 PROCEDURE expect_error(p_actual NUMBER,p_expected NUMBER,p_label VARCHAR2) IS
 BEGIN
  IF p_actual<>p_expected THEN
    RAISE_APPLICATION_ERROR(-20911,p_label||': unexpected ORA '||p_actual||
      ' expected '||p_expected);
  END IF;
  DBMS_OUTPUT.PUT_LINE('PASS: '||p_label||' rejected with Oracle error '||p_actual);
 END;
BEGIN
 SAVEPOINT p5_invalid_start;
 INSERT INTO personnel_source(source_code,source_label)
 VALUES(v_source,'SYNTHETIC PHASE V NEGATIVE TEST');

 BEGIN
  pr_p5_enroll_one(v_source,'NO_VILLAGE',v_alias,'village-does-not-exist',
   'EV_BAD_VILLAGE',SYSTIMESTAMP,v_id);
  RAISE_APPLICATION_ERROR(-20912,'Invalid village incorrectly accepted');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE=-20912 THEN RAISE; END IF;
  expect_error(SQLCODE,-20809,'Invalid source village');
 END;

 BEGIN
  pkg_p5_personnel_intake.import_demo_batch(v_source,v_rows,v_created,v_skipped);
  RAISE_APPLICATION_ERROR(-20912,'Empty batch incorrectly accepted');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE=-20912 THEN RAISE; END IF;
  expect_error(SQLCODE,-20804,'Empty batch');
 END;

 BEGIN
  v_number:=fn_p5_officer_eligible(NULL);
  RAISE_APPLICATION_ERROR(-20912,'Missing officer ID incorrectly accepted');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE=-20912 THEN RAISE; END IF;
  expect_error(SQLCODE,-20820,'Missing officer ID');
 END;
 BEGIN
  v_number:=fn_p5_post_covers(NULL,'village-11010102');
  RAISE_APPLICATION_ERROR(-20912,'Missing post incorrectly accepted');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE=-20912 THEN RAISE; END IF;
  expect_error(SQLCODE,-20823,'Missing post ID');
 END;
 BEGIN
  v_number:=fn_p5_village_contact_count('village-unlisted');
  RAISE_APPLICATION_ERROR(-20912,'Unknown village incorrectly accepted');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE=-20912 THEN RAISE; END IF;
  expect_error(SQLCODE,-20827,'Unknown citizen-search location');
 END;
 BEGIN
  v_number:=fn_p5_shift_minutes_left(-9999999);
  RAISE_APPLICATION_ERROR(-20912,'Unknown shift incorrectly accepted');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE=-20912 THEN RAISE; END IF;
  expect_error(SQLCODE,-20830,'Unknown shift');
 END;
 BEGIN
  pr_p5_prepare_plan(-9999999,v_number,v_id);
  RAISE_APPLICATION_ERROR(-20912,'Unknown plan shift incorrectly accepted');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE=-20912 THEN RAISE; END IF;
  -- Base generator raised NO_DATA_FOUND; wrapper converts it to helpful message.
  expect_error(SQLCODE,-20841,'Unknown duty shift for plan');
 END;
 BEGIN
  pr_p5_confirm_attendance(-9999999,-1,'Y',v_status);
  RAISE_APPLICATION_ERROR(-20912,'Invalid supervisor incorrectly accepted');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE=-20912 THEN RAISE; END IF;
  expect_error(SQLCODE,-20501,'Unauthorized attendance supervisor');
 END;
 BEGIN
  pr_p5_release_duty(-9999999,-1,'SYNTHETIC release',v_status);
  RAISE_APPLICATION_ERROR(-20912,'Unauthorized release incorrectly accepted');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE=-20912 THEN RAISE; END IF;
  expect_error(SQLCODE,-20501,'Unauthorized emergency release');
 END;

 -- A future effective date must NOT make an officer eligible immediately.
 v_alias:='SYNTHETIC Future Officer';
 BEGIN
  pr_p5_enroll_one(v_source,'FUTURE_OFFICER',v_alias,'village-11010102',
   'EVENT_IN_FUTURE',SYSTIMESTAMP+NUMTODSINTERVAL(60,'MINUTE'),v_id);
  RAISE_APPLICATION_ERROR(-20912,'Future-dated officer incorrectly activated');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE=-20912 THEN RAISE; END IF;
  expect_error(SQLCODE,-20812,'Future-dated enrollment');
 END;

 -- Trigger covers a business rule not guaranteed by separate FKs:
 -- a personnel event cannot name a DIFFERENT source than its officer.
 v_alias:='SYNTHETIC Guard Officer';
 pr_p5_enroll_one(v_source,'GUARD_PERSON',v_alias,'village-11010102',
   'GUARD_ENROLLED',SYSTIMESTAMP,v_id);
 INSERT INTO personnel_source(source_code,source_label)
 VALUES('P5_DEMO_OTHER','SYNTHETIC SECOND SOURCE');
 BEGIN
  INSERT INTO personnel_event(source_code,external_event_id,officer_id,event_kind,
    effective_at,occurred_at,event_status)
   VALUES('P5_DEMO_OTHER','CROSS_SOURCE_BAD',v_id,'ENROLLED',
    SYSTIMESTAMP,SYSTIMESTAMP,'APPLIED');
  RAISE_APPLICATION_ERROR(-20912,'Cross-source trigger incorrectly accepted event');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE=-20912 THEN RAISE; END IF;
  expect_error(SQLCODE,-20880,'Cross-source personnel event trigger');
 END;

 ROLLBACK TO p5_invalid_start;
 DBMS_OUTPUT.PUT_LINE('PASS: all invalid/edge-case fixtures rolled back.');
EXCEPTION WHEN OTHERS THEN
 ROLLBACK TO p5_invalid_start;
 DBMS_OUTPUT.PUT_LINE('FAIL: '||SQLERRM);
 RAISE;
END;
/
ROLLBACK;
SPOOL OFF
