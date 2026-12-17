-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
-- Apply with both web services stopped and a verified backup. Preserve past shifts.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
DECLARE
 v_a NUMBER; v_b NUMBER; v_c NUMBER; v_enabled CHAR(1); v_actor NUMBER;
 v_cut TIMESTAMP WITH TIME ZONE; n NUMBER;
BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN
  RAISE_APPLICATION_ERROR(-20895,'Wrong PDB or schema.');
 END IF;
 SELECT morning_start_min,evening_start_min,evening_end_min,operator_enabled
  INTO v_a,v_b,v_c,v_enabled FROM p5_oper_lock WHERE mutex_id=1;
 IF v_a=360 AND v_b=1080 AND v_c=1800 THEN RETURN; END IF;
 IF NOT (v_a=360 AND v_b=840 AND v_c=1320) THEN
  RAISE_APPLICATION_ERROR(-20895,'Unexpected existing schedule. Review before migration.');
 END IF;
 SELECT FROM_TZ(CAST(TRUNC(CAST(SYSTIMESTAMP AT TIME ZONE 'Africa/Kigali' AS DATE)-6/24)+1 AS TIMESTAMP),
   'Africa/Kigali')+NUMTODSINTERVAL(360,'MINUTE') INTO v_cut FROM dual;
 SELECT COUNT(*) INTO n FROM duty_attendance a JOIN duty_assignment d ON d.assignment_id=a.assignment_id
  JOIN duty_shift s ON s.shift_id=d.shift_id WHERE s.auto_day IS NOT NULL AND s.shift_start>=v_cut;
 IF n<>0 THEN RAISE_APPLICATION_ERROR(-20895,'Future attendance exists. Review before migration.'); END IF;
 IF v_enabled='Y' THEN
  SELECT user_id INTO v_actor FROM authority_user WHERE login_name='P5_WORKFLOW_ADMIN' AND active_flag='Y' AND user_role='ADMIN';
 END IF;
 EXECUTE IMMEDIATE 'ALTER TABLE p5_oper_lock DROP CONSTRAINT ck_op_windows';
 IF v_enabled='Y' THEN
  FOR r IN (SELECT d.assignment_id,d.assignment_status FROM duty_assignment d JOIN duty_shift s ON s.shift_id=d.shift_id
    WHERE s.auto_day IS NOT NULL AND s.shift_start>=v_cut AND d.assignment_status IN ('PROPOSED','APPROVED','ACTIVE')) LOOP
   UPDATE duty_assignment SET assignment_status='RELEASED',released_at=SYSTIMESTAMP,
    change_reason='Future duty replaced by overnight schedule' WHERE assignment_id=r.assignment_id;
   INSERT INTO duty_change_log(assignment_id,changed_by,old_status,new_status,change_reason)
    VALUES(r.assignment_id,v_actor,r.assignment_status,'RELEASED','Future duty replaced by overnight schedule');
  END LOOP;
  FOR r IN (SELECT shift_id,auto_day,auto_slot FROM duty_shift WHERE auto_day IS NOT NULL AND shift_start>=v_cut) LOOP
   INSERT INTO p5_workflow_audit(actor_login,action_kind,object_ref,detail)
    VALUES('P5_WORKFLOW_ADMIN','OVERNIGHT_CUTOVER',TO_CHAR(r.shift_id),
     'Cancelled future slot '||TO_CHAR(r.auto_day,'YYYY-MM-DD')||'/'||r.auto_slot||'; retained for history');
   UPDATE duty_shift SET shift_status='CANCELLED',auto_day=NULL,auto_slot=NULL WHERE shift_id=r.shift_id;
  END LOOP;
 END IF;
 UPDATE p5_oper_lock SET morning_start_min=360,evening_start_min=1080,evening_end_min=1800 WHERE mutex_id=1;
 INSERT INTO p5_workflow_audit(actor_login,action_kind,detail)
  VALUES('P5_WORKFLOW_ADMIN','OVERNIGHT_POLICY','06:00-18:00 and 18:00-06:00 Kigali; future slots rebuilt');
 COMMIT;
 EXECUTE IMMEDIATE 'ALTER TABLE p5_oper_lock ADD CONSTRAINT ck_op_windows CHECK(morning_start_min=360 AND evening_start_min=1080 AND evening_end_min=1800)';
 DBMS_OUTPUT.PUT_LINE('Overnight schedule configured. Restart operator to build future slots.');
END;
/
