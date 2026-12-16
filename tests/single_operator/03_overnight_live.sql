-- Read-only check on the populated PDB after the overnight migration.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
DECLARE
 n NUMBER; v_next TIMESTAMP WITH TIME ZONE;
BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN
  RAISE_APPLICATION_ERROR(-20895,'Wrong PDB or schema.');
 END IF;
 SELECT COUNT(*) INTO n FROM p5_oper_lock WHERE mutex_id=1 AND operator_enabled='Y'
  AND morning_start_min=360 AND evening_start_min=1080 AND evening_end_min=1800;
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20879,'Overnight policy not enabled'); END IF;
 SELECT FROM_TZ(CAST(TRUNC(CAST(SYSTIMESTAMP AT TIME ZONE 'Africa/Kigali' AS DATE)-6/24)+1 AS TIMESTAMP),
  'Africa/Kigali')+NUMTODSINTERVAL(360,'MINUTE') INTO v_next FROM dual;
 SELECT COUNT(*) INTO n FROM duty_shift WHERE auto_day IS NOT NULL AND auto_slot IN (1,2)
  AND shift_start>=v_next AND shift_status='APPROVED'
  AND (shift_end<>shift_start+NUMTODSINTERVAL(12,'HOUR')
   OR (auto_slot=1 AND (TO_CHAR(shift_start AT TIME ZONE 'Africa/Kigali','HH24:MI')<>'06:00'
                     OR TO_CHAR(shift_end AT TIME ZONE 'Africa/Kigali','HH24:MI')<>'18:00'))
   OR (auto_slot=2 AND (TO_CHAR(shift_start AT TIME ZONE 'Africa/Kigali','HH24:MI')<>'18:00'
                     OR TO_CHAR(shift_end AT TIME ZONE 'Africa/Kigali','HH24:MI')<>'06:00')));
 IF n<>0 THEN RAISE_APPLICATION_ERROR(-20879,'Incorrect future shift boundaries'); END IF;
 SELECT COUNT(*) INTO n FROM duty_assignment a JOIN duty_shift s ON s.shift_id=a.shift_id
  JOIN duty_assignment b ON b.officer_id=a.officer_id AND b.assignment_id<>a.assignment_id
  JOIN duty_shift t ON t.shift_id=b.shift_id
  WHERE s.auto_day IS NOT NULL AND t.auto_day IS NOT NULL
   AND a.assignment_status IN ('APPROVED','ACTIVE','PROPOSED') AND b.assignment_status IN ('APPROVED','ACTIVE','PROPOSED')
   AND s.shift_end> SYSTIMESTAMP AND (s.shift_end=t.shift_start OR t.shift_end=s.shift_start);
 IF n<>0 THEN RAISE_APPLICATION_ERROR(-20879,'Adjacent automatic duties share an officer'); END IF;
 SELECT COUNT(*) INTO n FROM duty_attendance a JOIN duty_assignment d ON d.assignment_id=a.assignment_id
  JOIN duty_shift s ON s.shift_id=d.shift_id WHERE s.auto_day IS NOT NULL;
 IF n<>0 THEN RAISE_APPLICATION_ERROR(-20879,'Unexpected automatic attendance'); END IF;
 SELECT COUNT(DISTINCT p.post_id) INTO n FROM vw_verified_duty_contacts v JOIN patrol_post p ON p.post_id=v.post_id
  WHERE p.auto_cell_id=v.cell_id;
 DBMS_OUTPUT.PUT_LINE('PASS overnight boundaries and adjacency. Current listed cells='||n);
END;
/
