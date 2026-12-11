-- File: 01_normal_and_citizen_acceptance.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Normal cases and citizen-first acceptance, self-rollback
-- Oracle 21c | Execute as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- Real geographic data remains unchanged. Every officer/source/contact fixture is SYNTHETIC.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 190
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

SPOOL screenshots/phase5_normal_results.txt
SELECT USER AS db_user,SYS_CONTEXT('USERENV','CON_NAME') AS pdb,
 TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS captured_at FROM dual;
DECLARE
 v_batch pkg_p5_personnel_intake.t_input_rows;
 v_source personnel_source.source_code%TYPE:='P5_DEMO_NORMAL';
 v_alias officer_reference.public_alias%TYPE:='   SYNTHETIC Officer A   ';
 v_officer_a NUMBER; v_officer_b NUMBER; v_officer_c NUMBER;
 v_imported PLS_INTEGER; v_skipped PLS_INTEGER;
 v_supervisor NUMBER; v_post NUMBER; v_shift NUMBER; v_assignment NUMBER;
 v_created NUMBER; v_uncovered NUMBER; v_status duty_assignment.assignment_status%TYPE;
 v_rows NUMBER; v_is_public NUMBER; v_minutes NUMBER;
 PROCEDURE assert_true(p_success BOOLEAN,p_message VARCHAR2) IS
 BEGIN
  IF p_success IS NULL OR NOT p_success THEN
    RAISE_APPLICATION_ERROR(-20901,'FAILED: '||p_message);
  END IF;
  DBMS_OUTPUT.PUT_LINE('PASS: '||p_message);
 END;
BEGIN
 IF SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN
  RAISE_APPLICATION_ERROR(-20900,'Wrong PDB; stop.');
 END IF;
 SAVEPOINT p5_normal_fixture;

 INSERT INTO personnel_source(source_code,source_label,max_age_minutes)
 VALUES(v_source,'SYNTHETIC PHASE V TEST SOURCE',1440);

 pr_p5_enroll_one(v_source,'TEST_A',v_alias,'village-11010102',
  'EVENT_A',SYSTIMESTAMP-NUMTODSINTERVAL(1,'HOUR'),v_officer_a);
 assert_true(v_alias='SYNTHETIC Officer A','IN OUT alias is normalized');
 assert_true(v_officer_a IS NOT NULL,'OUT officer ID returned');
 assert_true(fn_p5_officer_eligible(v_officer_a)=1,'New source-synced officer eligible');
 assert_true(fn_p5_village_contact_count('village-11010102')=0,
  'Imported officers alone create NO public duty contacts');

 -- Bulk insert two more source-controlled demo records.
 v_batch(1).external_ref:='TEST_B';
 v_batch(1).public_alias:='SYNTHETIC Officer B';
 v_batch(1).village_id:='village-11010103';
 v_batch(1).external_event_id:='EVENT_B';
 v_batch(1).effective_at:=SYSTIMESTAMP;
 v_batch(2).external_ref:='TEST_C';
 v_batch(2).public_alias:='SYNTHETIC Officer C';
 v_batch(2).village_id:='village-11010102';
 v_batch(2).external_event_id:='EVENT_C';
 v_batch(2).effective_at:=SYSTIMESTAMP;
 pkg_p5_personnel_intake.import_demo_batch(v_source,v_batch,v_imported,v_skipped);
 assert_true(v_imported=2 AND v_skipped=0,'BULK COLLECT/FORALL batch imported exactly 2 officers');

 pkg_p5_personnel_intake.import_demo_batch(v_source,v_batch,v_imported,v_skipped);
 assert_true(v_imported=0 AND v_skipped=2,'Repeated batch is idempotent; existing officers unchanged');
 SELECT officer_id INTO v_officer_b FROM officer_reference
 WHERE source_code=v_source AND external_officer_ref='TEST_B';
 SELECT officer_id INTO v_officer_c FROM officer_reference
 WHERE source_code=v_source AND external_officer_ref='TEST_C';
 assert_true(fn_p5_officer_eligible(v_officer_b)=1,'Second imported officer eligible');
 UPDATE personnel_source SET last_success_at=SYSTIMESTAMP-NUMTODSINTERVAL(1500,'MINUTE')
 WHERE source_code=v_source;
 assert_true(fn_p5_officer_eligible(v_officer_b)=0,
  'STALE external source must not establish eligibility');
 UPDATE personnel_source SET last_success_at=SYSTIMESTAMP WHERE source_code=v_source;
 assert_true(fn_p5_officer_eligible(v_officer_b)=1,'Fresh verified source restores eligibility');

 INSERT INTO authority_user(login_name,user_role)
 VALUES('P5_DEMO_SUPERVISOR','SUPERVISOR') RETURNING user_id INTO v_supervisor;
 INSERT INTO patrol_post(post_label,home_village_id)
 VALUES('SYNTHETIC PHASE V POST - NOT REAL','village-11010102')
 RETURNING post_id INTO v_post;
 INSERT INTO post_coverage(post_id,village_id) VALUES(v_post,'village-11010102');
 assert_true(fn_p5_post_covers(v_post,'village-11010102')=1,
  'Post coverage returns 1 for covered village');
 assert_true(fn_p5_post_covers(v_post,'village-11010103')=0,
  'Post coverage returns 0 for uncovered village');

 INSERT INTO duty_shift(shift_start,shift_end)
 VALUES(SYSTIMESTAMP-NUMTODSINTERVAL(10,'MINUTE'),
        SYSTIMESTAMP+NUMTODSINTERVAL(65,'MINUTE'))
 RETURNING shift_id INTO v_shift;
 v_minutes:=fn_p5_shift_minutes_left(v_shift);
 assert_true(v_minutes>0 AND v_minutes<=66,'Shift minutes remaining calculated');

 INSERT INTO public_duty_contact(post_id,display_label,contact_value,channel_type)
 VALUES(v_post,'SYNTHETIC TEST CHANNEL','NOT-A-REAL-NUMBER','SERVICE_PHONE');

 -- The existing generator operates across enabled covered posts in the PDB:
 -- inspect the specific demo post instead of assuming other posts do not exist.
 pr_p5_prepare_plan(v_shift,v_created,v_uncovered);
 assert_true(v_created>=1,'Automatic plan proposed at least one eligible assignment');
 SELECT assignment_id INTO v_assignment FROM duty_assignment
 WHERE shift_id=v_shift AND post_id=v_post AND assignment_status='PROPOSED';
 assert_true(fn_p5_village_contact_count('village-11010102')=0,
  'PROPOSED (not arrived) is hidden from citizen lookup');

 pkg_abanyerondo.supervisor_approve(v_assignment,v_supervisor);
 assert_true(fn_p5_village_contact_count('village-11010102')=0,
  'APPROVED without attendance remains hidden');

 pr_p5_confirm_attendance(v_assignment,v_supervisor,'Y',v_status);
 assert_true(v_status='ACTIVE','Attendance confirmed and output state ACTIVE');
 assert_true(fn_p5_village_contact_count('village-11010102')=0,
  'Attendance alone cannot publish unapproved contact');

 UPDATE public_duty_contact SET approved_flag='Y',
  approved_by=v_supervisor,approved_at=SYSTIMESTAMP
 WHERE post_id=v_post;
 v_is_public:=fn_p5_village_contact_count('village-11010102');
 assert_true(v_is_public=1,'Verified active duty + approved contact becomes visible');

 pr_p5_release_duty(v_assignment,v_supervisor,
   'SYNTHETIC officer emergency release',v_status);
 assert_true(v_status='RELEASED','Emergency release returns RELEASED state');
 INSERT INTO duty_shift(shift_start,shift_end)
 VALUES(SYSTIMESTAMP+NUMTODSINTERVAL(20,'MINUTE'),
        SYSTIMESTAMP+NUMTODSINTERVAL(60,'MINUTE'))
 RETURNING shift_id INTO v_shift;
 assert_true(fn_p5_shift_minutes_left(v_shift)=0,'Future shift has zero active minutes remaining');
 INSERT INTO duty_shift(shift_start,shift_end)
 VALUES(SYSTIMESTAMP-NUMTODSINTERVAL(70,'MINUTE'),
        SYSTIMESTAMP-NUMTODSINTERVAL(10,'MINUTE'))
 RETURNING shift_id INTO v_shift;
 assert_true(fn_p5_shift_minutes_left(v_shift)=0,'Expired shift has zero active minutes remaining');
 assert_true(fn_p5_village_contact_count('village-11010102')=0,
  'Released assignment instantly hidden from citizen search');

 SELECT COUNT(*) INTO v_rows FROM personnel_event
 WHERE source_code=v_source AND event_kind='ENROLLED';
 assert_true(v_rows=3,'All three enrollment events retained within transaction');
 ROLLBACK TO p5_normal_fixture;
 SELECT COUNT(*) INTO v_rows FROM officer_reference WHERE source_code=v_source;
 assert_true(v_rows=0,'All synthetic officer fixtures rolled back');
 DBMS_OUTPUT.PUT_LINE('ALL PHASE V NORMAL/CITIZEN TESTS PASSED (observed in this Oracle session).');
EXCEPTION WHEN OTHERS THEN
 ROLLBACK TO p5_normal_fixture;
 DBMS_OUTPUT.PUT_LINE('FAIL + ROLLBACK: '||SQLERRM);
 RAISE;
END;
/
ROLLBACK;
SPOOL OFF
