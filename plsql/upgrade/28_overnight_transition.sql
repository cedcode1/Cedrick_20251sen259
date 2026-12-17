-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
-- One-time transition for a live installation switched after midnight.
-- Slot 3 represents the remainder of the current night. Its approval time is
-- recorded when scheduled. It makes no claim about earlier duty or attendance.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
DECLARE
 v_now TIMESTAMP WITH TIME ZONE:=SYSTIMESTAMP;
 v_day DATE; v_mid TIMESTAMP WITH TIME ZONE; v_actor NUMBER; v_shift NUMBER;
 v_enabled CHAR(1); n NUMBER;
BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN
  RAISE_APPLICATION_ERROR(-20895,'Wrong PDB or schema.');
 END IF;
 SELECT operator_enabled INTO v_enabled FROM p5_oper_lock WHERE mutex_id=1;
 SELECT TRUNC(CAST(v_now AT TIME ZONE 'Africa/Kigali' AS DATE)) INTO v_day FROM dual;
 v_mid:=FROM_TZ(CAST(v_day AS TIMESTAMP),'Africa/Kigali');
 SELECT COUNT(*) INTO n FROM user_constraints WHERE constraint_name='CK_OP_AUTO_SLOT'
  AND search_condition_vc LIKE '%3%';
 IF n=0 THEN
  EXECUTE IMMEDIATE 'ALTER TABLE duty_shift DROP CONSTRAINT ck_op_auto_slot';
  EXECUTE IMMEDIATE 'ALTER TABLE duty_shift ADD CONSTRAINT ck_op_auto_slot CHECK ((auto_day IS NULL AND auto_slot IS NULL) OR (auto_day IS NOT NULL AND auto_day=TRUNC(auto_day) AND auto_slot IS NOT NULL AND auto_slot IN (1,2,3)))';
 END IF;
 IF v_enabled='Y' AND v_now<v_mid+NUMTODSINTERVAL(360,'MINUTE') THEN
  SELECT COUNT(*) INTO n FROM duty_shift WHERE auto_day IS NOT NULL
   AND shift_status='APPROVED' AND shift_start<=v_now AND shift_end>v_now;
  IF n=0 THEN
   SELECT user_id INTO v_actor FROM authority_user WHERE login_name='P5_WORKFLOW_ADMIN' AND active_flag='Y' AND user_role='ADMIN';
   INSERT INTO duty_shift(shift_start,shift_end,shift_status,auto_day,auto_slot)
    VALUES(v_mid-NUMTODSINTERVAL(360,'MINUTE'),v_mid+NUMTODSINTERVAL(360,'MINUTE'),'APPROVED',v_day,3)
    RETURNING shift_id INTO v_shift;
   INSERT INTO p5_plan_target(shift_id,post_id,created_by)
    SELECT v_shift,post_id,v_actor FROM patrol_post WHERE auto_cell_id IS NOT NULL AND enabled_flag='Y';
   INSERT INTO p5_workflow_audit(actor_login,action_kind,object_ref,detail)
    VALUES('P5_WORKFLOW_ADMIN','OVERNIGHT_TRANSITION',TO_CHAR(v_shift),
     'Remaining night scheduled from now. No earlier duty or attendance asserted.');
   DBMS_OUTPUT.PUT_LINE('Created transition night for remaining hours only.');
  END IF;
 END IF;
 COMMIT;
END;
/
