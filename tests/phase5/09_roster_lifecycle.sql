-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Run only on isolated academic PDB, after 00_run_order. Self-rollback.
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL screenshots/phase5_roster_lifecycle.txt
SELECT USER, SYS_CONTEXT('USERENV','CON_NAME'), SYSTIMESTAMP FROM dual;
DECLARE
 v_source VARCHAR2(50):='P5_ROSTER_TEST';
 v_t TIMESTAMP WITH TIME ZONE:=SYSTIMESTAMP-NUMTODSINTERVAL(5,'MINUTE');
 v_c NUMBER; v_u NUMBER; v_m NUMBER; v_r CHAR(1); v_doc CLOB; v_second CLOB;
 v_a NUMBER; v_b NUMBER; v_sup NUMBER; v_post NUMBER; v_shift NUMBER; v_ass NUMBER; v_repl NUMBER; v_n NUMBER;
 FUNCTION doc(p_id VARCHAR2,p_offset NUMBER,p_rows VARCHAR2) RETURN CLOB IS
 BEGIN
 RETURN TO_CLOB('{"source_code":"'||v_source||'","document_id":"'||p_id||'","effective_at":"'||TO_CHAR(v_t+NUMTODSINTERVAL(p_offset,'SECOND'),'YYYY-MM-DD"T"HH24:MI:SSTZH:TZM')||'","officers":['||p_rows||']}');
 END;
 PROCEDURE ok(p BOOLEAN,p_msg VARCHAR2) IS BEGIN
 IF p IS NULL OR NOT p THEN RAISE_APPLICATION_ERROR(-20901,'FAIL: '||p_msg); END IF;
 DBMS_OUTPUT.PUT_LINE('PASS: '||p_msg);
 END;
BEGIN
 SAVEPOINT roster_test;
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN RAISE_APPLICATION_ERROR(-20895,'Wrong PDB'); END IF;
 SELECT COUNT(*) INTO v_n FROM officer_reference;
 ok(v_n=0,'Use isolated academic PDB without existing operational officers');
 INSERT INTO personnel_source(source_code,source_label) VALUES(v_source,'SYNTHETIC roster fixture');
 v_doc:=doc('v1',0,'{"external_ref":"A","public_alias":"SYNTHETIC A","village_id":"village-11010102","status":"ACTIVE"},{"external_ref":"B","public_alias":"SYNTHETIC B","village_id":"village-11010103","status":"ACTIVE"}');
 pkg_p5_roster.replace_document(v_doc,'N',v_c,v_u,v_m,v_r);
 ok(v_c=2 AND v_r='N','First complete document creates two officers');
 pkg_p5_roster.replace_document(v_doc,'N',v_c,v_u,v_m,v_r);
 ok(v_r='Y' AND v_c=0,'Exact replay is a no-op');
 BEGIN
 pkg_p5_roster.replace_document(doc('v1',0,'{"external_ref":"A","public_alias":"SYNTHETIC A","village_id":"village-11010102","status":"ACTIVE"}'),'Y',v_c,v_u,v_m,v_r);
 RAISE_APPLICATION_ERROR(-20901,'Conflicting document accepted');
 EXCEPTION WHEN OTHERS THEN IF SQLCODE<>-20852 THEN RAISE; END IF; END;
 BEGIN
 pkg_p5_roster.replace_document(doc('dup',1,'{"external_ref":"A","public_alias":"SYNTHETIC A","village_id":"village-11010102","status":"ACTIVE"},{"external_ref":"A","public_alias":"SYNTHETIC A","village_id":"village-11010102","status":"ACTIVE"}'),'Y',v_c,v_u,v_m,v_r);
 RAISE_APPLICATION_ERROR(-20901,'Duplicate officer accepted');
 EXCEPTION WHEN OTHERS THEN IF SQLCODE<>-20855 THEN RAISE; END IF; END;
 BEGIN
 pkg_p5_roster.replace_document(doc('future',7200,'{"external_ref":"A","public_alias":"SYNTHETIC A","village_id":"village-11010102","status":"ACTIVE"}'),'Y',v_c,v_u,v_m,v_r);
 RAISE_APPLICATION_ERROR(-20901,'Future document accepted');
 EXCEPTION WHEN OTHERS THEN IF SQLCODE<>-20853 THEN RAISE; END IF; END;
 SELECT COUNT(*) INTO v_n FROM personnel_roster_document WHERE source_code=v_source;
 ok(v_n=1,'All rejected versions leave only original ledger row');

 SELECT officer_id INTO v_a FROM officer_reference WHERE source_code=v_source AND external_officer_ref='A';
 SELECT officer_id INTO v_b FROM officer_reference WHERE source_code=v_source AND external_officer_ref='B';
 INSERT INTO authority_user(login_name,user_role) VALUES('P5_ROSTER_TEST_SUP','SUPERVISOR') RETURNING user_id INTO v_sup;
 INSERT INTO patrol_post(post_label,home_village_id) VALUES('SYNTHETIC ROSTER POST','village-11010102') RETURNING post_id INTO v_post;
 INSERT INTO post_coverage(post_id,village_id) VALUES(v_post,'village-11010102');
 INSERT INTO duty_shift(shift_start,shift_end) VALUES(SYSTIMESTAMP-NUMTODSINTERVAL(10,'MINUTE'),SYSTIMESTAMP+NUMTODSINTERVAL(30,'MINUTE')) RETURNING shift_id INTO v_shift;
 INSERT INTO public_duty_contact(post_id,display_label,contact_value,channel_type,approved_flag,approved_by,approved_at)
 VALUES(v_post,'SYNTHETIC channel','NOT-A-REAL-NUMBER','SERVICE_PHONE','Y',v_sup,SYSTIMESTAMP);
 pkg_abanyerondo.auto_assign(v_shift,v_a,v_post,v_ass);
 pkg_abanyerondo.supervisor_approve(v_ass,v_sup);
 pkg_abanyerondo.confirm_arrival(v_ass,v_sup,'Y');
 SELECT COUNT(*) INTO v_n FROM vw_verified_duty_contacts WHERE assignment_id=v_ass;
 ok(v_n=1,'Verified roster officer available after attendance');
 v_second:=doc('v2',1,'{"external_ref":"B","public_alias":"SYNTHETIC B","village_id":"village-11010103","status":"ACTIVE"}');
 BEGIN
 pkg_p5_roster.replace_document(v_second,'N',v_c,v_u,v_m,v_r);
 RAISE_APPLICATION_ERROR(-20901,'Missing confirmation bypassed');
 EXCEPTION WHEN OTHERS THEN IF SQLCODE<>-20856 THEN RAISE; END IF; END;
 SELECT COUNT(*) INTO v_n FROM vw_verified_duty_contacts WHERE assignment_id=v_ass;
 ok(v_n=1,'Unconfirmed incomplete replacement preserves prior valid state');
 pkg_p5_roster.replace_document(v_second,'Y',v_c,v_u,v_m,v_r);
 ok(v_m=1 AND fn_p5_officer_eligible(v_a)=0,'Confirmed missing officer operationally held');
 SELECT COUNT(*) INTO v_n FROM officer_reference WHERE officer_id=v_a AND eligibility_status='ACTIVE' AND roster_present_flag='N';
 ok(v_n=1,'Absence is not invented employment dismissal');
 SELECT COUNT(*) INTO v_n FROM vw_verified_duty_contacts WHERE assignment_id=v_ass;
 ok(v_n=0,'Old verified duty disappears after roster replacement');
 pkg_p5_roster.propose_replacement(v_ass,v_sup,'Synthetic roster omission coverage review',v_repl);
 ok(v_repl IS NOT NULL,'Replacement proposed for cancelled duty');
 SELECT COUNT(*) INTO v_n FROM vw_verified_duty_contacts WHERE assignment_id=v_repl;
 ok(v_n=0,'Replacement hidden before independent approval and attendance');
 pkg_abanyerondo.supervisor_approve(v_repl,v_sup);
 pkg_abanyerondo.confirm_arrival(v_repl,v_sup,'Y');
 SELECT COUNT(*) INTO v_n FROM vw_verified_duty_contacts WHERE assignment_id=v_repl;
 ok(v_n=1,'Replacement visible after fresh independent confirmation');
 BEGIN
 pkg_p5_roster.replace_document(doc('older',0,'{"external_ref":"B","public_alias":"SYNTHETIC B","village_id":"village-11010103","status":"ACTIVE"}'),'Y',v_c,v_u,v_m,v_r);
 RAISE_APPLICATION_ERROR(-20901,'Out-of-order document accepted');
 EXCEPTION WHEN OTHERS THEN IF SQLCODE<>-20853 THEN RAISE; END IF; END;
 pkg_p5_roster.replace_document(doc('v3',2,'{"external_ref":"B","public_alias":"SYNTHETIC B","village_id":"village-11010103","status":"SUSPENDED"}'),'Y',v_c,v_u,v_m,v_r);
 SELECT COUNT(*) INTO v_n FROM vw_verified_duty_contacts WHERE assignment_id=v_repl;
 ok(v_n=0,'Official suspension in newer document revokes public result');
 pkg_p5_roster.propose_replacement(v_repl,v_sup,'Synthetic suspension, no eligible replacement',v_ass);
 ok(v_ass IS NULL,'No eligible replacement leaves coverage uncovered');
 ROLLBACK TO roster_test;
 SELECT COUNT(*) INTO v_n FROM personnel_roster_document WHERE source_code=v_source;
 ok(v_n=0,'Roster documents and fixtures rolled back');
EXCEPTION WHEN OTHERS THEN ROLLBACK TO roster_test; RAISE;
END;
/
ROLLBACK;
SPOOL OFF
