-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- C03: synthetic recorded intervals, rollback-only boundary and cancellation regression.
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL screenshots/phase5_hardening_rest.txt
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME'),SYSTIMESTAMP FROM dual;
DECLARE
 v_officer NUMBER; v_supervisor NUMBER; v_post NUMBER; v_old_shift NUMBER; v_old_assignment NUMBER; v_new_shift NUMBER; v_assignment NUMBER;
 v_alias VARCHAR2(100):='SYNTHETIC rest officer';
 v_now TIMESTAMP WITH TIME ZONE:=SYSTIMESTAMP;
 v_midnight TIMESTAMP WITH TIME ZONE:=FROM_TZ(CAST(TRUNC(SYSDATE)+1 AS TIMESTAMP),SESSIONTIMEZONE);
 PROCEDURE scenario(p_label VARCHAR2,p_status VARCHAR2,p_shift_status VARCHAR2,p_present CHAR,p_departed CHAR,p_offset NUMBER,p_blocked BOOLEAN) IS
  v_code NUMBER:=0;
 BEGIN
  SAVEPOINT rest_case;
  INSERT INTO duty_shift(shift_start,shift_end,shift_status) VALUES(v_now-NUMTODSINTERVAL(2,'HOUR'),
   CASE WHEN p_status='COMPLETED' THEN v_now-NUMTODSINTERVAL(29,'MINUTE') ELSE v_now+NUMTODSINTERVAL(1,'HOUR') END,p_shift_status) RETURNING shift_id INTO v_old_shift;
  INSERT INTO duty_assignment(shift_id,officer_id,post_id,assignment_status,activated_at,released_at)
   VALUES(v_old_shift,v_officer,v_post,p_status,CASE WHEN p_present='Y' THEN v_now-NUMTODSINTERVAL(90,'MINUTE') END,
   CASE WHEN p_departed='Y' THEN v_now-NUMTODSINTERVAL(29,'MINUTE') END) RETURNING assignment_id INTO v_old_assignment;
  IF p_present='Y' THEN
   INSERT INTO duty_attendance(assignment_id,supervisor_id,attendance_status,confirmed_at) VALUES(v_old_assignment,v_supervisor,'PRESENT',v_now-NUMTODSINTERVAL(90,'MINUTE'));
  ELSE
   INSERT INTO duty_attendance(assignment_id,supervisor_id,attendance_status) VALUES(v_old_assignment,v_supervisor,'ABSENT');
  END IF;
  INSERT INTO duty_shift(shift_start,shift_end) VALUES(v_now+NUMTODSINTERVAL(p_offset,'MINUTE'),v_now+NUMTODSINTERVAL(p_offset+60,'MINUTE')) RETURNING shift_id INTO v_new_shift;
  BEGIN pkg_abanyerondo.auto_assign(v_new_shift,v_officer,v_post,v_assignment);
  EXCEPTION WHEN OTHERS THEN v_code:=SQLCODE; END;
  IF (p_blocked AND v_code<>-20513) OR (NOT p_blocked AND v_code<>0) THEN
   RAISE_APPLICATION_ERROR(-20901,'FAIL '||p_label||' expected blocked='||CASE WHEN p_blocked THEN 'Y' ELSE 'N' END||' actual='||v_code);
  END IF;
  DBMS_OUTPUT.PUT_LINE('PASS: '||p_label||' actual code='||v_code);
  ROLLBACK TO rest_case;
 END;
BEGIN
 SAVEPOINT rest_fixture;
 INSERT INTO personnel_source(source_code,source_label,last_success_at) VALUES('P5_DEMO_REST_C03','SYNTHETIC rest regression',v_now);
 pr_p5_enroll_one('P5_DEMO_REST_C03','REST',v_alias,'village-11010102','REST_START',v_now,v_officer);
 INSERT INTO authority_user(login_name,user_role) VALUES('P5_DEMO_REST_SUP','SUPERVISOR') RETURNING user_id INTO v_supervisor;
 INSERT INTO patrol_post(post_label,home_village_id) VALUES('SYNTHETIC rest regression','village-11010102') RETURNING post_id INTO v_post;
 INSERT INTO post_coverage(post_id,village_id) VALUES(v_post,'village-11010102');
 UPDATE p5_oper_lock SET min_rest_minutes=30 WHERE mutex_id=1;
 scenario('Cancellation after confirmed attendance','CANCELLED','CANCELLED','Y','Y',0,TRUE);
 scenario('Cancellation before attendance','CANCELLED','CANCELLED','N','Y',0,FALSE);
 scenario('Normal completed work rest','COMPLETED','APPROVED','Y','N',0,TRUE);
 scenario('Emergency release short rest','RELEASED','APPROVED','Y','Y',0,TRUE);
 scenario('Absent officer has no worked interval','RELEASED','APPROVED','N','Y',0,FALSE);
 scenario('Authoritative cancellation retains work','CANCELLED','APPROVED','Y','Y',0,TRUE);
 scenario('Exact rest boundary after release','RELEASED','APPROVED','Y','Y',1,FALSE);
 scenario('Uncertain departure reserves scheduled end','CANCELLED','CANCELLED','Y','N',1,TRUE);
 scenario('Open planned duty overlaps','PROPOSED','DRAFT','N','N',0,TRUE);
 INSERT INTO duty_shift(shift_start,shift_end) VALUES(v_midnight-NUMTODSINTERVAL(30,'MINUTE'),v_midnight+NUMTODSINTERVAL(30,'MINUTE')) RETURNING shift_id INTO v_old_shift;
 pkg_abanyerondo.auto_assign(v_old_shift,v_officer,v_post,v_old_assignment);
 INSERT INTO duty_shift(shift_start,shift_end) VALUES(v_midnight+NUMTODSINTERVAL(15,'MINUTE'),v_midnight+NUMTODSINTERVAL(90,'MINUTE')) RETURNING shift_id INTO v_new_shift;
 BEGIN
  pkg_abanyerondo.auto_assign(v_new_shift,v_officer,v_post,v_assignment);
  RAISE_APPLICATION_ERROR(-20901,'FAIL: Overnight overlap accepted');
 EXCEPTION WHEN OTHERS THEN IF SQLCODE<>-20513 THEN RAISE; END IF; END;
 DBMS_OUTPUT.PUT_LINE('PASS: Overnight timestamp overlap protection');
 ROLLBACK TO rest_fixture;
 DBMS_OUTPUT.PUT_LINE('PASS: All rest fixtures and policy changes rolled back');
EXCEPTION WHEN OTHERS THEN ROLLBACK TO rest_fixture; RAISE;
END;
/
SPOOL OFF
