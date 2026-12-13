-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Unified academic workflow, self-rollback; no real data or real-world duty instructions.
SET SERVEROUTPUT ON SIZE UNLIMITED
SET ECHO ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL screenshots/phase5_workflow_acceptance.txt
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME'),SYSTIMESTAMP FROM dual;
DECLARE
 c_admin CONSTANT VARCHAR2(40):='P5_WORKFLOW_TEST_ADMIN';
 c_sup CONSTANT VARCHAR2(40):='P5_WORKFLOW_TEST_SUP';
 c_source CONSTANT VARCHAR2(50):='P5_ROSTER_WORKFLOW_TEST';
 v_post NUMBER; v_other_post NUMBER; v_shift NUMBER; v_second_shift NUMBER; v_contact NUMBER;
 v_a NUMBER; v_b NUMBER; v_c NUMBER; v_ass NUMBER; v_repl NUMBER; v_n NUMBER; v_dummy NUMBER;
 v_created NUMBER; v_updated NUMBER; v_missing NUMBER; v_uncovered NUMBER; v_due NUMBER;
 v_replay CHAR(1); v_state VARCHAR2(20); v_doc CLOB; v_event CLOB; v_conflict CLOB;
 v_time TIMESTAMP WITH TIME ZONE:=SYSTIMESTAMP-NUMTODSINTERVAL(10,'MINUTE');
 v_future TIMESTAMP WITH TIME ZONE; v_start TIMESTAMP WITH TIME ZONE; v_end TIMESTAMP WITH TIME ZONE;
 v_cursor SYS_REFCURSOR; v_total NUMBER; v_fallback CHAR(1);
 r_post NUMBER; r_post_label VARCHAR2(150); r_contact NUMBER; r_label VARCHAR2(150); r_value VARCHAR2(100);
 r_channel VARCHAR2(20); r_verified TIMESTAMP WITH TIME ZONE; r_aliases VARCHAR2(4000); r_end TIMESTAMP WITH TIME ZONE;
 FUNCTION iso(p_time TIMESTAMP WITH TIME ZONE) RETURN VARCHAR2 IS
 BEGIN RETURN TO_CHAR(p_time,'YYYY-MM-DD"T"HH24:MI:SSTZH:TZM'); END;
 FUNCTION snapshot(p_id VARCHAR2,p_time TIMESTAMP WITH TIME ZONE,p_rows VARCHAR2) RETURN CLOB IS
 BEGIN RETURN TO_CLOB('{"source_code":"'||c_source||'","document_id":"'||p_id||'","effective_at":"'||iso(p_time)||'","officers":['||p_rows||']}'); END;
 FUNCTION event_json(p_id VARCHAR2,p_ref VARCHAR2,p_kind VARCHAR2,p_effective TIMESTAMP WITH TIME ZONE,p_occurred TIMESTAMP WITH TIME ZONE) RETURN CLOB IS
 BEGIN RETURN TO_CLOB('{"source_code":"'||c_source||'","event_id":"'||p_id||'","external_ref":"'||p_ref||'","event_kind":"'||p_kind||'","effective_at":"'||iso(p_effective)||'","occurred_at":"'||iso(p_occurred)||'"}'); END;
 PROCEDURE ok(p_ok BOOLEAN,p_msg VARCHAR2) IS
 BEGIN IF p_ok IS NULL OR NOT p_ok THEN RAISE_APPLICATION_ERROR(-20901,'FAIL: '||p_msg); END IF; DBMS_OUTPUT.PUT_LINE('PASS: '||p_msg); END;
 PROCEDURE lookup(p_count NUMBER,p_alias VARCHAR2 DEFAULT NULL) IS
  n NUMBER:=0;
 BEGIN
  pkg_abany_public.search_demo_duty('VILLAGE','village-11010102','P5_WORKFLOW_TEST_CLIENT',v_cursor,v_total,v_fallback);
  LOOP
   FETCH v_cursor INTO r_post,r_post_label,r_contact,r_label,r_value,r_channel,r_verified,r_aliases,r_end;
   EXIT WHEN v_cursor%NOTFOUND;
   n:=n+1;
   ok(p_alias IS NOT NULL AND r_aliases=p_alias AND r_value='NOT-A-REAL-NUMBER','Only expected synthetic verified alias and non-callable channel');
  END LOOP;
  CLOSE v_cursor;
  ok(n=p_count AND v_total=p_count AND v_fallback=CASE WHEN p_count=0 THEN 'Y' ELSE 'N' END,'Facade count, cursor and fallback agree');
 END;
BEGIN
 SAVEPOINT workflow_fixture;
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN RAISE_APPLICATION_ERROR(-20895,'Wrong PDB/schema'); END IF;
 SELECT COUNT(*) INTO v_n FROM officer_reference; ok(v_n=0,'Isolated demo has no existing officers');
 SELECT COUNT(*) INTO v_n FROM p5_plan_target; ok(v_n=0,'No previous workflow targets');
 SELECT COUNT(*) INTO v_n FROM vw_verified_duty_contacts; ok(v_n=0,'No previous verified contacts');
 INSERT INTO authority_user(login_name,user_role) VALUES(c_admin,'ADMIN');
 INSERT INTO authority_user(login_name,user_role) VALUES(c_sup,'SUPERVISOR');
 pkg_p5_workflow.configure(c_admin,'REST_MINUTES','20',NULL,v_dummy);
 pkg_p5_workflow.configure(c_admin,'SOURCE',c_source,NULL,v_dummy);
 pkg_p5_workflow.configure(c_admin,'POST','Workflow test','village-11010102',v_post);
 pkg_p5_workflow.configure(c_admin,'POST','Not targeted','village-11010103',v_other_post);
 pkg_p5_workflow.configure(c_admin,'COVERAGE',TO_CHAR(v_post),'village-11010102',v_dummy);
 pkg_p5_workflow.configure(c_admin,'COVERAGE',TO_CHAR(v_other_post),'village-11010103',v_dummy);
 pkg_p5_workflow.configure(c_admin,'CONTACT',TO_CHAR(v_post),'Non-callable channel',v_contact);
 pkg_p5_workflow.configure(c_sup,'CONTACT_APPROVE',TO_CHAR(v_contact),NULL,v_dummy);
 v_doc:=snapshot('v1',v_time,'{"external_ref":"A","public_alias":"SYNTHETIC A","village_id":"village-11010102","status":"ACTIVE"},{"external_ref":"B","public_alias":"SYNTHETIC B","village_id":"village-11010102","status":"ACTIVE"},{"external_ref":"C","public_alias":"SYNTHETIC C","village_id":"village-11010103","status":"ACTIVE"}');
 BEGIN
  pkg_p5_workflow.import_roster(c_sup,v_doc,'N','N',v_created,v_updated,v_missing,v_replay);
  RAISE_APPLICATION_ERROR(-20901,'Supervisor imported upstream document');
 EXCEPTION WHEN OTHERS THEN IF SQLCODE<>-20860 THEN RAISE; END IF; END;
 pkg_p5_workflow.import_roster(c_admin,v_doc,'N','Y',v_created,v_updated,v_missing,v_replay);
 SELECT COUNT(*) INTO v_n FROM officer_reference WHERE source_code=c_source;
 ok(v_created=3 AND v_n=0,'Preview returns reconciliation counts but persists nothing');
 pkg_p5_workflow.import_roster(c_admin,v_doc,'N','N',v_created,v_updated,v_missing,v_replay);
 ok(v_created=3,'Three synthetic officers imported');
 SELECT officer_id INTO v_a FROM officer_reference WHERE source_code=c_source AND external_officer_ref='A';
 SELECT officer_id INTO v_b FROM officer_reference WHERE source_code=c_source AND external_officer_ref='B';
 SELECT officer_id INTO v_c FROM officer_reference WHERE source_code=c_source AND external_officer_ref='C';
 lookup(0);
 v_start:=SYSTIMESTAMP-NUMTODSINTERVAL(5,'MINUTE'); v_end:=SYSTIMESTAMP+NUMTODSINTERVAL(40,'MINUTE');
 pkg_p5_workflow.create_shift(c_sup,iso(v_start),iso(v_end),v_shift);
 pkg_p5_workflow.configure(c_sup,'TARGET',TO_CHAR(v_shift),TO_CHAR(v_post),v_dummy);
 pkg_p5_workflow.reconcile(c_admin,v_shift,v_created,v_uncovered);
 ok(v_created=1 AND v_uncovered=0,'Reconcile creates exactly one targeted proposal');
 SELECT COUNT(*) INTO v_n FROM duty_assignment WHERE shift_id=v_shift AND post_id=v_other_post;
 ok(v_n=0,'Untargeted post not assigned automatically');
 SELECT assignment_id INTO v_ass FROM duty_assignment WHERE shift_id=v_shift AND post_id=v_post AND assignment_status='PROPOSED';
 lookup(0);
 pkg_p5_workflow.duty_action(c_sup,'OVERRIDE',v_ass,TO_CHAR(v_b),'Synthetic supervisor changes proposal',v_repl);
 SELECT COUNT(*) INTO v_n FROM duty_assignment WHERE assignment_id=v_ass AND assignment_status='CANCELLED';
 ok(v_n=1 AND v_repl IS NOT NULL,'Manual override cancels only prior proposal');
 pkg_p5_workflow.duty_action(c_sup,'APPROVE',v_repl,NULL,NULL,v_dummy);
 lookup(0);
 pkg_p5_workflow.duty_action(c_sup,'ARRIVAL',v_repl,'Y',NULL,v_dummy);
 lookup(1,'SYNTHETIC B');
 pkg_p5_workflow.create_shift(c_sup,iso(v_end+NUMTODSINTERVAL(5,'MINUTE')),iso(v_end+NUMTODSINTERVAL(65,'MINUTE')),v_second_shift);
 BEGIN
  pkg_abanyerondo.auto_assign(v_second_shift,v_b,v_other_post,v_dummy);
  RAISE_APPLICATION_ERROR(-20901,'Insufficient rest was accepted');
 EXCEPTION WHEN OTHERS THEN IF SQLCODE<>-20513 THEN RAISE; END IF; END;
 DBMS_OUTPUT.PUT_LINE('PASS: Configured rest interval blocks a too-close assignment');
 v_future:=SYSTIMESTAMP+NUMTODSINTERVAL(6,'SECOND');
 v_event:=event_json('suspend-b','B','SUSPENDED',v_future,SYSTIMESTAMP-NUMTODSINTERVAL(1,'SECOND'));
 pkg_p5_workflow.submit_event(c_admin,v_event,v_state);
 ok(v_state='PENDING','Future-effective official change queued, not applied early');
 pkg_p5_workflow.apply_due(c_admin,v_due);
 ok(v_due=0,'Due processor does not apply future event');
 lookup(1,'SYNTHETIC B');
 DBMS_SESSION.SLEEP(7);
 lookup(0);
 DBMS_OUTPUT.PUT_LINE('PASS: due pending event blocks public duty even before worker processes it');
 pkg_p5_workflow.apply_due(c_admin,v_due);
 ok(v_due=1,'Future change processed when effective');
 lookup(0);
 pkg_p5_workflow.submit_event(c_admin,v_event,v_state);
 ok(v_state='APPLIED','Identical event replay is idempotent');
 v_conflict:=event_json('suspend-b','C','DISMISSED',v_future,SYSTIMESTAMP-NUMTODSINTERVAL(1,'SECOND'));
 pkg_p5_workflow.submit_event(c_admin,v_conflict,v_state);
 ok(v_state='CONFLICT','Conflicting event ID rejected and original retained');
 pkg_p5_workflow.reconcile(c_admin,v_shift,v_created,v_uncovered);
 ok(v_created=1 AND v_uncovered=0,'Official suspension triggers replacement proposal in existing target');
 SELECT assignment_id INTO v_ass FROM duty_assignment WHERE shift_id=v_shift AND officer_id=v_c AND assignment_status='PROPOSED';
 lookup(0);
 pkg_p5_workflow.duty_action(c_sup,'APPROVE',v_ass,NULL,NULL,v_dummy);
 pkg_p5_workflow.duty_action(c_sup,'ARRIVAL',v_ass,'Y',NULL,v_dummy);
 lookup(1,'SYNTHETIC C');
 pkg_p5_workflow.duty_action(c_sup,'RELEASE',v_ass,NULL,'Synthetic officer unable to continue',v_dummy);
 lookup(0);
 pkg_p5_workflow.reconcile(c_admin,v_shift,v_created,v_uncovered);
 ok(v_created=0 AND v_uncovered=1,'No eligible replacement: durable target remains uncovered, no invented availability');
 SELECT COUNT(*) INTO v_n FROM p5_plan_target WHERE shift_id=v_shift AND post_id=v_post;
 ok(v_n=1,'Uncovered coverage intent persists for later reassessment');
 DBMS_SESSION.SLEEP(2);
 v_doc:=snapshot('v2',SYSTIMESTAMP,'');
 BEGIN
  pkg_p5_workflow.import_roster(c_admin,v_doc,'N','N',v_created,v_updated,v_missing,v_replay);
  RAISE_APPLICATION_ERROR(-20901,'Unconfirmed empty snapshot accepted');
 EXCEPTION WHEN OTHERS THEN IF SQLCODE<>-20854 THEN RAISE; END IF; END;
 pkg_p5_workflow.import_roster(c_admin,v_doc,'Y','N',v_created,v_updated,v_missing,v_replay);
 ok(v_missing=3,'Explicitly confirmed empty authoritative snapshot holds every officer');
 SELECT COUNT(*) INTO v_n FROM officer_reference WHERE source_code=c_source AND roster_present_flag='N';
 ok(v_n=3,'Roster hold retains employment records');
 SELECT COUNT(*) INTO v_n FROM officer_reference WHERE officer_id=v_a AND eligibility_status='ACTIVE';
 ok(v_n=1,'Missing from roster does not invent dismissal');
 lookup(0);
 ROLLBACK TO workflow_fixture;
 SELECT COUNT(*) INTO v_n FROM personnel_source WHERE source_code=c_source;
 ok(v_n=0,'Whole fixture and policy changes rolled back');
EXCEPTION WHEN OTHERS THEN
 IF v_cursor%ISOPEN THEN CLOSE v_cursor; END IF;
 ROLLBACK TO workflow_fixture; RAISE;
END;
/
ROLLBACK;
SPOOL OFF
