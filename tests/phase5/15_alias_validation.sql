-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V hardening: reject blank aliases before duplicate handling and bulk DML.
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL screenshots/phase5_hardening_aliases.txt
SELECT USER connected_user,SYS_CONTEXT('USERENV','CON_NAME') pdb_name,SYSTIMESTAMP observed_at FROM dual;
DECLARE
 c_source CONSTANT VARCHAR2(50):='P5_DEMO_HARDEN_ALIAS';
 v_rows pkg_p5_personnel_intake.t_input_rows;
 v_created PLS_INTEGER; v_skipped PLS_INTEGER; v_count NUMBER;
 PROCEDURE rejected(p_alias VARCHAR2,p_ref VARCHAR2,p_label VARCHAR2) IS
 BEGIN
  v_rows(1).external_ref:=p_ref;
  v_rows(1).public_alias:=p_alias;
  pkg_p5_personnel_intake.import_demo_batch(c_source,v_rows,v_created,v_skipped);
  RAISE_APPLICATION_ERROR(-20901,'FAIL: Invalid alias was accepted: '||p_label);
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE<>-20807 THEN
   RAISE_APPLICATION_ERROR(-20901,'FAIL: '||p_label||' expected -20807, observed '||SQLCODE,TRUE);
  END IF;
  DBMS_OUTPUT.PUT_LINE('PASS: '||p_label||' returned -20807');
 END;
BEGIN
 SAVEPOINT p5_alias_test;
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN
  RAISE_APPLICATION_ERROR(-20895,'Wrong PDB/schema');
 END IF;
 INSERT INTO personnel_source(source_code,source_label) VALUES(c_source,'SYNTHETIC alias checks');
 v_rows(1).external_ref:='EXISTING';
 v_rows(1).external_event_id:='ALIAS_BASELINE';
 v_rows(1).public_alias:='SYNTHETIC valid';
 v_rows(1).village_id:='village-11010102';
 v_rows(1).effective_at:=SYSTIMESTAMP-NUMTODSINTERVAL(1,'SECOND');
 pkg_p5_personnel_intake.import_demo_batch(c_source,v_rows,v_created,v_skipped);
 IF v_created<>1 OR v_skipped<>0 THEN RAISE_APPLICATION_ERROR(-20901,'FAIL: Valid seed import'); END IF;
 v_rows(1).external_event_id:='ALIAS_NEGATIVE';
 rejected(NULL,'NEW_NULL','New NULL alias');
 rejected('','NEW_EMPTY','New empty alias');
 rejected('     ','NEW_SPACE','New space-only alias');
 rejected(CHR(9)||CHR(10),'NEW_CONTROL_SPACE','New tab and newline alias');
 rejected(NULL,'EXISTING','Existing reference with NULL alias');
 rejected(CHR(9)||'  ','EXISTING','Existing reference with whitespace alias');
 rejected('AB','NEW_SHORT','Existing minimum alias length');
 v_rows(1).external_ref:='NORMALIZED';
 v_rows(1).external_event_id:='ALIAS_NORMALIZED';
 v_rows(1).public_alias:='  SYNTHETIC normalized  ';
 pkg_p5_personnel_intake.import_demo_batch(c_source,v_rows,v_created,v_skipped);
 SELECT COUNT(*) INTO v_count FROM officer_reference WHERE source_code=c_source AND public_alias='SYNTHETIC normalized';
 IF v_count<>1 THEN RAISE_APPLICATION_ERROR(-20901,'FAIL: Valid normalized alias'); END IF;
 pkg_p5_personnel_intake.import_demo_batch(c_source,v_rows,v_created,v_skipped);
 IF v_created<>0 OR v_skipped<>1 THEN RAISE_APPLICATION_ERROR(-20901,'FAIL: Valid replay changed'); END IF;
 v_rows(1).external_ref:='MIXED_VALID';
 v_rows(1).external_event_id:='MIXED_VALID_EVENT';
 v_rows(2):=v_rows(1);
 v_rows(2).external_ref:='MIXED_BAD';
 v_rows(2).external_event_id:='MIXED_BAD_EVENT';
 v_rows(2).public_alias:=NULL;
 BEGIN
  pkg_p5_personnel_intake.import_demo_batch(c_source,v_rows,v_created,v_skipped);
  RAISE_APPLICATION_ERROR(-20901,'FAIL: Mixed invalid batch accepted');
 EXCEPTION WHEN OTHERS THEN IF SQLCODE<>-20807 THEN RAISE; END IF; END;
 SELECT COUNT(*) INTO v_count FROM officer_reference WHERE source_code=c_source AND external_officer_ref LIKE 'MIXED%';
 IF v_count<>0 THEN RAISE_APPLICATION_ERROR(-20901,'FAIL: Mixed batch left partial officers'); END IF;
 DBMS_OUTPUT.PUT_LINE('PASS: Valid normalization, replay and mixed-batch atomic rejection');
 SELECT COUNT(*) INTO v_count FROM officer_reference WHERE source_code=c_source;
 IF v_count<>2 THEN RAISE_APPLICATION_ERROR(-20901,'FAIL: Invalid rows affected the roster'); END IF;
 DBMS_OUTPUT.PUT_LINE('PASS: Valid existing row unchanged by all rejected inputs');
 ROLLBACK TO p5_alias_test;
EXCEPTION WHEN OTHERS THEN
 ROLLBACK TO p5_alias_test;
 RAISE;
END;
/
SPOOL OFF
