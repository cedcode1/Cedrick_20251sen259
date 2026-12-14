-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V hardening: independent supervisor decisions and atomic draft-target correction.
SET SERVEROUTPUT ON SIZE UNLIMITED
SET PAGESIZE 100
SET LINESIZE 190
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL screenshots/phase5_hardening_roles_targets.txt
SELECT USER connected_user,SYS_CONTEXT('USERENV','CON_NAME') pdb_name,SYSTIMESTAMP observed_at FROM dual;
DECLARE
 c_admin CONSTANT VARCHAR2(40):='P5_WORKFLOW_HARDEN_ADMIN';
 c_supervisor CONSTANT VARCHAR2(40):='P5_WORKFLOW_HARDEN_SUP';
 c_source CONSTANT VARCHAR2(50):='P5_ROSTER_HARDEN_TARGETS';
 c_reason CONSTANT VARCHAR2(80):='Corrected incorrectly selected synthetic post';
 v_source_doc CLOB;
 v_now TIMESTAMP WITH TIME ZONE:=SYSTIMESTAMP;
 v_first_post NUMBER; v_second_post NUMBER; v_shift NUMBER; v_contact NUMBER; v_count NUMBER;
 v_first_assignment NUMBER; v_second_assignment NUMBER;
 v_result NUMBER; v_created NUMBER; v_updated NUMBER; v_absent NUMBER; v_uncovered NUMBER;
 v_replay CHAR(1);
 FUNCTION iso(p_time TIMESTAMP WITH TIME ZONE) RETURN VARCHAR2 IS
 BEGIN
  RETURN TO_CHAR(p_time,'YYYY-MM-DD"T"HH24:MI:SSTZH:TZM');
 END;
 PROCEDURE expect_true(p_value BOOLEAN,p_label VARCHAR2) IS
 BEGIN
  IF p_value IS NULL OR NOT p_value THEN RAISE_APPLICATION_ERROR(-20901,'FAIL: '||p_label); END IF;
  DBMS_OUTPUT.PUT_LINE('PASS: '||p_label);
 END;
BEGIN
 SAVEPOINT p5_roles_targets_test;
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN
  RAISE_APPLICATION_ERROR(-20895,'Wrong PDB/schema');
 END IF;
 INSERT INTO authority_user(login_name,user_role) VALUES(c_admin,'ADMIN');
 INSERT INTO authority_user(login_name,user_role) VALUES(c_supervisor,'SUPERVISOR');
 pkg_p5_workflow.configure(c_admin,'SOURCE',c_source,NULL,v_result);
 pkg_p5_workflow.configure(c_admin,'POST','Hardening target test A','village-11010102',v_first_post);
 pkg_p5_workflow.configure(c_admin,'POST','Hardening target test B','village-11010102',v_second_post);
 pkg_p5_workflow.configure(c_admin,'COVERAGE',TO_CHAR(v_first_post),'village-11010102',v_result);
 pkg_p5_workflow.configure(c_admin,'COVERAGE',TO_CHAR(v_second_post),'village-11010102',v_result);
 pkg_p5_workflow.configure(c_admin,'CONTACT',TO_CHAR(v_second_post),'Synthetic test channel',v_contact);
 v_source_doc:=TO_CLOB('{"source_code":"'||c_source||'","document_id":"roles-targets-v1",'||
  '"effective_at":"'||iso(v_now-NUMTODSINTERVAL(10,'SECOND'))||'","officers":['||
  '{"external_ref":"A","public_alias":"SYNTHETIC TARGET A","village_id":"village-11010102","status":"ACTIVE"},'||
  '{"external_ref":"B","public_alias":"SYNTHETIC TARGET B","village_id":"village-11010102","status":"ACTIVE"}]}');
 pkg_p5_workflow.import_roster(c_admin,v_source_doc,'N','N',v_created,v_updated,v_absent,v_replay);
 pkg_p5_workflow.create_shift(c_supervisor,iso(v_now-NUMTODSINTERVAL(1,'MINUTE')),
  iso(v_now+NUMTODSINTERVAL(30,'MINUTE')),v_shift);
 pkg_p5_workflow.configure(c_supervisor,'TARGET',TO_CHAR(v_shift),TO_CHAR(v_first_post),v_result);
 pkg_p5_workflow.configure(c_supervisor,'TARGET',TO_CHAR(v_shift),TO_CHAR(v_second_post),v_result);
 pkg_p5_workflow.reconcile(c_admin,v_shift,v_created,v_uncovered);
 expect_true(v_created=2,'Recovery admin can propose both targeted duties');
 SELECT assignment_id INTO v_first_assignment FROM duty_assignment
  WHERE shift_id=v_shift AND post_id=v_first_post AND assignment_status='PROPOSED';
 SELECT assignment_id INTO v_second_assignment FROM duty_assignment
  WHERE shift_id=v_shift AND post_id=v_second_post AND assignment_status='PROPOSED';
 BEGIN
  pkg_p5_workflow.duty_action(c_admin,'APPROVE',v_second_assignment,NULL,NULL,v_result);
  RAISE_APPLICATION_ERROR(-20901,'FAIL: Integration admin approved a valid proposal');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE<>-20860 THEN RAISE; END IF;
  DBMS_OUTPUT.PUT_LINE('PASS: Admin denied on valid proposal with -20860');
 END;
 BEGIN
  pkg_p5_workflow.configure(c_admin,'CONTACT_APPROVE',TO_CHAR(v_contact),NULL,v_result);
  RAISE_APPLICATION_ERROR(-20901,'FAIL: Integration admin approved a valid public contact');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE<>-20860 THEN RAISE; END IF;
  DBMS_OUTPUT.PUT_LINE('PASS: Admin denied on valid public contact with -20860');
 END;
 BEGIN
  pkg_p5_workflow.configure(c_supervisor,'SOURCE_DISABLE',c_source,NULL,v_result);
  RAISE_APPLICATION_ERROR(-20901,'FAIL: Duty supervisor disabled official source');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE<>-20860 THEN RAISE; END IF;
  DBMS_OUTPUT.PUT_LINE('PASS: Supervisor denied source disable with -20860');
 END;
 BEGIN
  pkg_p5_workflow.configure(c_supervisor,'TARGET_REMOVE',TO_CHAR(v_shift),TO_CHAR(v_first_post),v_result);
  RAISE_APPLICATION_ERROR(-20901,'FAIL: Missing reason accepted');
 EXCEPTION WHEN OTHERS THEN IF SQLCODE<>-20861 THEN RAISE; END IF; END;
 SELECT COUNT(*) INTO v_count FROM duty_assignment WHERE assignment_id=v_first_assignment AND assignment_status='PROPOSED';
 expect_true(v_count=1,'Failed target removal preserves its complete proposal');
 pkg_p5_workflow.configure(c_supervisor,'TARGET_REMOVE',TO_CHAR(v_shift),TO_CHAR(v_first_post),v_result,c_reason);
 SELECT COUNT(*) INTO v_count FROM p5_plan_target WHERE shift_id=v_shift AND post_id=v_first_post;
 expect_true(v_count=0,'Draft target removed');
 SELECT COUNT(*) INTO v_count FROM duty_assignment
  WHERE assignment_id=v_first_assignment AND assignment_status='CANCELLED' AND change_reason=c_reason;
 expect_true(v_count=1,'Target removal atomically cancels the unconfirmed proposal with the supplied reason');
 SELECT COUNT(*) INTO v_count FROM duty_change_log
  WHERE assignment_id=v_first_assignment AND old_status='PROPOSED' AND new_status='CANCELLED' AND change_reason=c_reason;
 expect_true(v_count=1,'Proposal cancellation has actor, transition and reason in audit history');
 pkg_p5_workflow.reconcile(c_admin,v_shift,v_created,v_uncovered);
 SELECT COUNT(*) INTO v_count FROM duty_assignment WHERE shift_id=v_shift AND post_id=v_first_post;
 expect_true(v_created=0 AND v_count=1,'Worker does not recreate the removed target or its proposal');
 pkg_p5_workflow.configure(c_supervisor,'TARGET',TO_CHAR(v_shift),TO_CHAR(v_first_post),v_result);
 pkg_p5_workflow.configure(c_supervisor,'TARGET_REMOVE',TO_CHAR(v_shift),TO_CHAR(v_first_post),v_result,c_reason);
 DBMS_OUTPUT.PUT_LINE('PASS: Empty draft target can be removed');
 pkg_p5_workflow.configure(c_supervisor,'CONTACT_APPROVE',TO_CHAR(v_contact),NULL,v_result);
 pkg_p5_workflow.duty_action(c_supervisor,'APPROVE',v_second_assignment,NULL,NULL,v_result);
 BEGIN
  pkg_p5_workflow.duty_action(c_admin,'ARRIVAL',v_second_assignment,'Y',NULL,v_result);
  RAISE_APPLICATION_ERROR(-20901,'FAIL: Integration admin recorded valid attendance');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE<>-20860 THEN RAISE; END IF;
  DBMS_OUTPUT.PUT_LINE('PASS: Admin denied on valid attendance with -20860');
 END;
 BEGIN
  pkg_p5_workflow.configure(c_supervisor,'TARGET_REMOVE',TO_CHAR(v_shift),TO_CHAR(v_second_post),v_result,c_reason);
  RAISE_APPLICATION_ERROR(-20901,'FAIL: Approved target was removed');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE<>-20861 THEN RAISE; END IF;
  DBMS_OUTPUT.PUT_LINE('PASS: Approved target is protected');
 END;
 pkg_p5_workflow.duty_action(c_supervisor,'ARRIVAL',v_second_assignment,'Y',NULL,v_result);
 SELECT COUNT(*) INTO v_count FROM duty_assignment WHERE assignment_id=v_second_assignment AND assignment_status='ACTIVE';
 expect_true(v_count=1,'Sibling target retains its original proposal and can be independently verified');
 BEGIN
  pkg_p5_workflow.configure(c_supervisor,'TARGET_REMOVE',TO_CHAR(v_shift),TO_CHAR(v_second_post),v_result,c_reason);
  RAISE_APPLICATION_ERROR(-20901,'FAIL: Active target removed');
 EXCEPTION WHEN OTHERS THEN IF SQLCODE<>-20861 THEN RAISE; END IF; END;
 DBMS_OUTPUT.PUT_LINE('PASS: Active assignment remains protected');
 ROLLBACK TO p5_roles_targets_test;
 SELECT COUNT(*) INTO v_count FROM personnel_source WHERE source_code=c_source;
 expect_true(v_count=0,'All role and target fixtures rolled back');
EXCEPTION WHEN OTHERS THEN
 ROLLBACK TO p5_roles_targets_test;
 RAISE;
END;
/
SPOOL OFF
