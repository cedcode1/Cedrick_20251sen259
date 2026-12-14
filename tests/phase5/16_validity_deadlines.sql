-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- C04 exact Oracle deadline inputs, legacy cursor compatibility and rollback.
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL screenshots/phase5_hardening_validity.txt
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME'),SYSTIMESTAMP FROM dual;
DECLARE
 v_officer NUMBER; v_supervisor NUMBER; v_post NUMBER; v_shift NUMBER; v_ass NUMBER;
 v_alias VARCHAR2(100):='SYNTHETIC validity';
 v_deadline TIMESTAMP WITH TIME ZONE; v_actual TIMESTAMP WITH TIME ZONE;
 PROCEDURE check_deadline(p_label VARCHAR2) IS BEGIN
  SELECT MIN(known_valid_until) INTO v_actual FROM vw_verified_duty_contacts WHERE assignment_id=v_ass;
  IF v_actual IS NULL OR v_actual<>v_deadline THEN RAISE_APPLICATION_ERROR(-20901,'FAIL deadline '||p_label); END IF;
  DBMS_OUTPUT.PUT_LINE('PASS: Exact Oracle earliest deadline = '||p_label);
 END;
BEGIN
 SAVEPOINT validity_fixture;
 INSERT INTO personnel_source(source_code,source_label,last_success_at,max_age_minutes) VALUES('P5_DEMO_C04_BOUND','SYNTHETIC deadline test',SYSTIMESTAMP,1440);
 pr_p5_enroll_one('P5_DEMO_C04_BOUND','A',v_alias,'village-11010102','A_START',SYSTIMESTAMP,v_officer);
 INSERT INTO authority_user(login_name,user_role) VALUES('P5_DEMO_VALID_SUP','SUPERVISOR') RETURNING user_id INTO v_supervisor;
 INSERT INTO patrol_post(post_label,home_village_id) VALUES('SYNTHETIC deadline test','village-11010102') RETURNING post_id INTO v_post;
 INSERT INTO post_coverage(post_id,village_id) VALUES(v_post,'village-11010102');
 INSERT INTO duty_shift(shift_start,shift_end) VALUES(SYSTIMESTAMP-NUMTODSINTERVAL(10,'MINUTE'),SYSTIMESTAMP+NUMTODSINTERVAL(60,'MINUTE')) RETURNING shift_id INTO v_shift;
 pkg_abanyerondo.auto_assign(v_shift,v_officer,v_post,v_ass);
 pkg_abanyerondo.supervisor_approve(v_ass,v_supervisor);
 pkg_abanyerondo.confirm_arrival(v_ass,v_supervisor,'Y');
 INSERT INTO public_duty_contact(post_id,display_label,contact_value,channel_type,approved_flag,approved_by,approved_at) VALUES(v_post,'SYNTHETIC validity','NOT-A-REAL-NUMBER','SERVICE_PHONE','Y',v_supervisor,SYSTIMESTAMP);
 SELECT shift_end INTO v_deadline FROM duty_shift WHERE shift_id=v_shift;
 check_deadline('shift end');
 SAVEPOINT deadline_case;
 v_deadline:=SYSTIMESTAMP+NUMTODSINTERVAL(30,'SECOND');
 UPDATE public_duty_contact SET valid_until=v_deadline WHERE post_id=v_post;
 check_deadline('contact expiry under 60 seconds');
 ROLLBACK TO deadline_case;
 v_deadline:=SYSTIMESTAMP+NUMTODSINTERVAL(30,'SECOND');
 UPDATE personnel_source SET max_age_minutes=1,last_success_at=v_deadline-NUMTODSINTERVAL(1,'MINUTE') WHERE source_code='P5_DEMO_C04_BOUND';
 check_deadline('source freshness');
 ROLLBACK TO deadline_case;
 v_deadline:=SYSTIMESTAMP+NUMTODSINTERVAL(30,'SECOND');
 UPDATE personnel_source SET max_age_minutes=1 WHERE source_code='P5_DEMO_C04_BOUND';
 UPDATE officer_reference SET last_synced_at=v_deadline-NUMTODSINTERVAL(1,'MINUTE') WHERE officer_id=v_officer;
 check_deadline('officer freshness');
 ROLLBACK TO deadline_case;
 v_deadline:=SYSTIMESTAMP+NUMTODSINTERVAL(30,'SECOND');
 UPDATE officer_reference SET pending_effective_at=v_deadline WHERE officer_id=v_officer;
 check_deadline('pending event effective time');
 UPDATE officer_reference SET pending_effective_at=SYSTIMESTAMP-NUMTODSINTERVAL(1,'SECOND') WHERE officer_id=v_officer;
 IF fn_p5_village_contact_count('village-11010102')<>0 THEN RAISE_APPLICATION_ERROR(-20901,'FAIL due contact remains visible'); END IF;
 DBMS_OUTPUT.PUT_LINE('PASS: Due cutoff is hidden on revalidation');
 ROLLBACK TO validity_fixture;
EXCEPTION WHEN OTHERS THEN ROLLBACK TO validity_fixture; RAISE;
END;
/
SPOOL OFF
