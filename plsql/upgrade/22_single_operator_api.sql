-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO | Owner-approved single operator; scheduled duty is NOT attendance.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
CREATE OR REPLACE PACKAGE pkg_abany_operator AUTHID DEFINER AS
 PROCEDURE setup(p_morning NUMBER,p_evening NUMBER,p_end NUMBER,p_posts OUT NUMBER);
 PROCEDURE sync_coverage(p_posts OUT NUMBER);
 PROCEDURE run_schedule(p_created OUT NUMBER,p_pending OUT NUMBER,p_uncovered OUT NUMBER);
 PROCEDURE report_availability(p_officer NUMBER,p_unavailable CHAR,p_reason VARCHAR2);
 PROCEDURE find_staff(p_cell VARCHAR2,p_query VARCHAR2,p_offset NUMBER,p_rows OUT SYS_REFCURSOR,p_total OUT NUMBER);
 PROCEDURE summary(p_rows OUT SYS_REFCURSOR);
 PROCEDURE verify_practice_renewal(p_payload CLOB);
END pkg_abany_operator;
/
SHOW ERRORS
CREATE OR REPLACE PACKAGE BODY pkg_abany_operator AS
 c_actor CONSTANT VARCHAR2(30):='P5_WORKFLOW_ADMIN';
 FUNCTION operator_id RETURN NUMBER IS n NUMBER; BEGIN
  IF SYS_CONTEXT('USERENV','SESSION_USER') NOT IN ('ABANY_AUTH_ADMIN','CEDRICK_ADMIN') THEN RAISE_APPLICATION_ERROR(-20860,'Authorized operator required.'); END IF;
  SELECT user_id INTO n FROM authority_user WHERE login_name=c_actor AND user_role='ADMIN' AND active_flag='Y';
  RETURN n;
 EXCEPTION WHEN NO_DATA_FOUND THEN RAISE_APPLICATION_ERROR(-20860,'Active operator account required.');
 END;
 PROCEDURE lock_ops IS n NUMBER; BEGIN SELECT mutex_id INTO n FROM p5_oper_lock WHERE mutex_id=1 FOR UPDATE; END;
 PROCEDURE audit(p_action VARCHAR2,p_ref VARCHAR2,p_reason VARCHAR2) IS BEGIN
  INSERT INTO p5_workflow_audit(actor_login,action_kind,object_ref,detail) VALUES(c_actor,p_action,p_ref,SUBSTR(p_reason,1,400));
 END;
 PROCEDURE history(p_id NUMBER,p_actor NUMBER,p_old VARCHAR2,p_new VARCHAR2,p_reason VARCHAR2) IS BEGIN
  INSERT INTO duty_change_log(assignment_id,changed_by,old_status,new_status,change_reason) VALUES(p_id,p_actor,p_old,p_new,SUBSTR(p_reason,1,400));
 END;
 -- Cell coverage is prepared in set operations, not by the operator village by village.
 PROCEDURE make_posts(p_actor NUMBER,p_posts OUT NUMBER) IS BEGIN
  INSERT INTO patrol_post(post_label,home_village_id,auto_cell_id)
  SELECT 'SYNTHETIC WORKFLOW CELL '||x.cell_id,x.home_village,x.cell_id
  FROM (SELECT v.cell_id,MIN(v.village_id) home_village FROM officer_reference o
   JOIN personnel_source src ON src.source_code=o.source_code JOIN village v ON v.village_id=o.current_village_id
   WHERE SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(src.source_label) LIKE 'SYNTHETIC%' AND o.roster_present_flag='Y'
   GROUP BY v.cell_id) x
  WHERE NOT EXISTS(SELECT 1 FROM patrol_post p WHERE p.auto_cell_id=x.cell_id);
  p_posts:=SQL%ROWCOUNT;
  INSERT INTO post_coverage(post_id,village_id)
   SELECT p.post_id,v.village_id FROM patrol_post p JOIN village v ON v.cell_id=p.auto_cell_id
   WHERE p.auto_cell_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM post_coverage c WHERE c.post_id=p.post_id AND c.village_id=v.village_id);
  INSERT INTO public_duty_contact(post_id,display_label,contact_value,channel_type,approved_flag,approved_by,approved_at)
   SELECT p.post_id,'SYNTHETIC '||c.cell_name||' practice duty contact','NOT-A-REAL-NUMBER','SERVICE_PHONE','Y',p_actor,SYSTIMESTAMP
   FROM patrol_post p JOIN cell c ON c.cell_id=p.auto_cell_id
   WHERE NOT EXISTS(SELECT 1 FROM public_duty_contact x WHERE x.post_id=p.post_id);
 END;
 PROCEDURE setup(p_morning NUMBER,p_evening NUMBER,p_end NUMBER,p_posts OUT NUMBER) IS
  v_actor NUMBER; n NUMBER; v_enabled CHAR(1); a NUMBER; b NUMBER; c NUMBER;
 BEGIN
  SAVEPOINT op_setup; v_actor:=operator_id; lock_ops;
  IF p_morning IS NULL OR p_evening IS NULL OR p_end IS NULL OR p_morning<>TRUNC(p_morning) OR p_evening<>TRUNC(p_evening) OR p_end<>TRUNC(p_end)
   OR p_morning<>360 OR p_evening<>1080 OR p_end<>1800 THEN
   RAISE_APPLICATION_ERROR(-20871,'Use 06:00–18:00 and 18:00–06:00 Kigali time.'); END IF;
  SELECT operator_enabled,morning_start_min,evening_start_min,evening_end_min INTO v_enabled,a,b,c FROM p5_oper_lock WHERE mutex_id=1;
  IF v_enabled='Y' AND (a<>p_morning OR b<>p_evening OR c<>p_end) THEN RAISE_APPLICATION_ERROR(-20871,'Duty hours are already set. Keep the approved windows for this delivery.'); END IF;
  SELECT COUNT(*) INTO n FROM duty_assignment da JOIN duty_shift sh ON sh.shift_id=da.shift_id
   WHERE sh.auto_day IS NULL AND sh.shift_status<>'CANCELLED' AND sh.shift_end>SYSTIMESTAMP AND da.assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
  IF n>0 THEN RAISE_APPLICATION_ERROR(-20871,'Existing open manual duties must finish before automatic scheduling starts.'); END IF;
  SELECT COUNT(*) INTO n FROM officer_reference o JOIN personnel_source src ON src.source_code=o.source_code
   WHERE SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(src.source_label) LIKE 'SYNTHETIC%' AND o.roster_present_flag='Y';
  IF n=0 THEN RAISE_APPLICATION_ERROR(-20871,'Import a staff file first.'); END IF;
  make_posts(v_actor,p_posts);
  UPDATE p5_oper_lock SET operator_enabled='Y',morning_start_min=p_morning,evening_start_min=p_evening,evening_end_min=p_end WHERE mutex_id=1;
  audit('OPERATOR_SETUP',NULL,'Recurring schedule enabled; no physical attendance inferred. New cells='||p_posts);
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO op_setup; RAISE;
 END;
 PROCEDURE sync_coverage(p_posts OUT NUMBER) IS v_actor NUMBER; v_enabled CHAR(1);
 BEGIN
  SAVEPOINT op_sync; v_actor:=operator_id; lock_ops;
  SELECT operator_enabled INTO v_enabled FROM p5_oper_lock WHERE mutex_id=1;
  p_posts:=0; IF v_enabled='Y' THEN make_posts(v_actor,p_posts); END IF;
  IF p_posts>0 THEN audit('OPERATOR_COVERAGE',NULL,'New staffed cells='||p_posts); END IF;
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO op_sync; RAISE;
 END;
 PROCEDURE run_schedule(p_created OUT NUMBER,p_pending OUT NUMBER,p_uncovered OUT NUMBER) IS
  v_actor NUMBER; v_enabled CHAR(1); a NUMBER; b NUMBER; c NUMBER; n NUMBER; v_day DATE; v_shift NUMBER;
  v_now TIMESTAMP WITH TIME ZONE:=SYSTIMESTAMP; v_start TIMESTAMP WITH TIME ZONE; v_end TIMESTAMP WITH TIME ZONE;
  v_assignment NUMBER; v_code NUMBER; v_mid TIMESTAMP WITH TIME ZONE;
 BEGIN
  SAVEPOINT op_tick; v_actor:=operator_id; lock_ops;
  p_created:=0; p_pending:=0; p_uncovered:=0;
  SELECT operator_enabled,morning_start_min,evening_start_min,evening_end_min INTO v_enabled,a,b,c FROM p5_oper_lock WHERE mutex_id=1;
  IF v_enabled<>'Y' THEN RETURN; END IF;
  -- The night slot belongs to the day on which it starts at 18:00.
  SELECT TRUNC(CAST(v_now AT TIME ZONE 'Africa/Kigali' AS DATE)-6/24) INTO v_day FROM dual;
  FOR day_offset IN 0..1 LOOP
   v_mid:=FROM_TZ(CAST(v_day+day_offset AS TIMESTAMP),'Africa/Kigali');
   FOR slot IN 1..2 LOOP
    v_start:=v_mid+NUMTODSINTERVAL(CASE WHEN slot=1 THEN a ELSE b END,'MINUTE');
    v_end:=v_mid+NUMTODSINTERVAL(CASE WHEN slot=1 THEN b ELSE c END,'MINUTE');
    IF v_end<=v_now THEN CONTINUE; END IF;
    BEGIN
     SELECT shift_id INTO v_shift FROM duty_shift WHERE auto_day=v_day+day_offset AND auto_slot=slot;
    EXCEPTION WHEN NO_DATA_FOUND THEN
     INSERT INTO duty_shift(shift_start,shift_end,shift_status,auto_day,auto_slot)
      VALUES(v_start,v_end,'APPROVED',v_day+day_offset,slot) RETURNING shift_id INTO v_shift;
     audit('AUTO_SHIFT',TO_CHAR(v_shift),'Recurring schedule; not attendance confirmation');
    END;
    SELECT COUNT(*) INTO n FROM patrol_post p WHERE p.auto_cell_id IS NOT NULL AND p.enabled_flag='Y'
     AND NOT EXISTS(SELECT 1 FROM p5_plan_target t WHERE t.shift_id=v_shift AND t.post_id=p.post_id);
    IF n>0 THEN
     INSERT INTO p5_plan_target(shift_id,post_id,created_by)
      SELECT v_shift,p.post_id,v_actor FROM patrol_post p JOIN duty_shift sh ON sh.shift_id=v_shift AND sh.shift_status<>'CANCELLED'
      WHERE p.auto_cell_id IS NOT NULL AND p.enabled_flag='Y'
       AND NOT EXISTS(SELECT 1 FROM p5_plan_target t WHERE t.shift_id=v_shift AND t.post_id=p.post_id);
    END IF;
   END LOOP;
  END LOOP;
  FOR r IN (SELECT da.assignment_id,da.assignment_status,da.shift_id,da.post_id,
    CASE WHEN sh.shift_end<=v_now THEN 'COMPLETED' ELSE 'CANCELLED' END next_status
   FROM duty_assignment da JOIN duty_shift sh ON sh.shift_id=da.shift_id JOIN patrol_post p ON p.post_id=da.post_id
   JOIN officer_reference o ON o.officer_id=da.officer_id JOIN village ov ON ov.village_id=o.current_village_id
   WHERE sh.auto_day IS NOT NULL AND da.assignment_status IN ('PROPOSED','APPROVED','ACTIVE')
    AND (sh.shift_end<=v_now OR sh.shift_status='CANCELLED' OR p.enabled_flag<>'Y' OR ov.cell_id<>p.auto_cell_id
        OR fn_p5_officer_eligible(o.officer_id)=0)) LOOP
   UPDATE duty_assignment SET assignment_status=r.next_status,released_at=SYSTIMESTAMP,change_reason='Scheduled duty ended or became ineligible' WHERE assignment_id=r.assignment_id;
   history(r.assignment_id,v_actor,r.assignment_status,r.next_status,'Scheduled duty ended or became ineligible; no attendance inferred');
   IF r.next_status='CANCELLED' THEN UPDATE p5_plan_target SET last_attempt_at=NULL WHERE shift_id=r.shift_id AND post_id=r.post_id; END IF;
  END LOOP;
  -- Bounded fair queue; do not let an unavailable cell prevent planning all other cells.
  FOR t IN (SELECT t.shift_id,t.post_id,p.auto_cell_id
   FROM p5_plan_target t JOIN duty_shift sh ON sh.shift_id=t.shift_id JOIN patrol_post p ON p.post_id=t.post_id
   WHERE sh.auto_day IS NOT NULL AND sh.shift_status='APPROVED' AND sh.shift_end>v_now AND p.enabled_flag='Y'
    AND NOT EXISTS(SELECT 1 FROM duty_assignment da WHERE da.shift_id=t.shift_id AND da.post_id=t.post_id AND da.assignment_status IN ('APPROVED','ACTIVE','PROPOSED'))
   ORDER BY CASE WHEN sh.shift_start<=v_now AND (t.last_attempt_at IS NULL OR EXISTS(
     SELECT 1 FROM duty_assignment old_da WHERE old_da.shift_id=t.shift_id AND old_da.post_id=t.post_id AND old_da.released_at>t.last_attempt_at)) THEN 0
     WHEN t.last_attempt_at IS NULL THEN 1 ELSE 2 END,t.last_attempt_at NULLS FIRST,sh.shift_start,t.post_id
   FETCH FIRST 100 ROWS ONLY) LOOP
   v_assignment:=NULL;
   FOR o IN (SELECT o.officer_id FROM officer_reference o JOIN village ov ON ov.village_id=o.current_village_id JOIN personnel_source src ON src.source_code=o.source_code
    WHERE ov.cell_id=t.auto_cell_id AND SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(src.source_label) LIKE 'SYNTHETIC%'
     AND o.eligibility_status='ACTIVE' AND o.roster_present_flag='Y' AND o.reported_unavailable_at IS NULL
     AND (o.pending_effective_at IS NULL OR o.pending_effective_at>SYSTIMESTAMP)
     AND o.last_event_at<=SYSTIMESTAMP AND o.last_synced_at<=SYSTIMESTAMP AND src.last_success_at<=SYSTIMESTAMP
     AND src.enabled_flag='Y' AND src.last_success_at IS NOT NULL
     AND src.last_success_at>=SYSTIMESTAMP-NUMTODSINTERVAL(src.max_age_minutes,'MINUTE')
     AND o.last_synced_at>=SYSTIMESTAMP-NUMTODSINTERVAL(src.max_age_minutes,'MINUTE')
     AND NOT EXISTS(SELECT 1 FROM duty_assignment da WHERE da.shift_id=t.shift_id AND da.officer_id=o.officer_id)
     AND NOT EXISTS(SELECT 1 FROM duty_assignment da JOIN duty_shift other_shift ON other_shift.shift_id=da.shift_id
       JOIN duty_shift target_shift ON target_shift.shift_id=t.shift_id
       WHERE da.officer_id=o.officer_id AND other_shift.auto_day=target_shift.auto_day AND other_shift.auto_slot<>target_shift.auto_slot
        AND da.approved_at IS NOT NULL AND (da.assignment_status IN ('PROPOSED','APPROVED','ACTIVE')
          OR other_shift.shift_start<=COALESCE(da.released_at,SYSTIMESTAMP)))
    AND NOT EXISTS(SELECT 1 FROM duty_assignment da JOIN duty_shift other_shift ON other_shift.shift_id=da.shift_id
      JOIN duty_shift target_shift ON target_shift.shift_id=t.shift_id
      WHERE da.officer_id=o.officer_id AND other_shift.auto_day IS NOT NULL AND da.approved_at IS NOT NULL
       AND (da.assignment_status IN ('PROPOSED','APPROVED','ACTIVE')
        OR other_shift.shift_start<=COALESCE(da.released_at,SYSTIMESTAMP))
       AND (other_shift.shift_end=target_shift.shift_start OR other_shift.shift_start=target_shift.shift_end))
    ORDER BY (SELECT COUNT(*) FROM duty_assignment h WHERE h.officer_id=o.officer_id AND h.approved_at IS NOT NULL),o.officer_id) LOOP
    BEGIN
     pkg_abanyerondo.auto_assign(t.shift_id,o.officer_id,t.post_id,v_assignment);
    EXCEPTION WHEN OTHERS THEN
     v_code:=SQLCODE;
     IF v_code NOT IN (-20502,-20503,-20504,-20505,-20506,-20512,-20513,-20541,-1) THEN RAISE; END IF;
     v_assignment:=NULL;
    END;
    IF v_assignment IS NOT NULL THEN
     UPDATE duty_assignment SET assignment_status='APPROVED',approved_by=v_actor,approved_at=SYSTIMESTAMP,
      change_reason='Automatically scheduled under operator policy; attendance not verified' WHERE assignment_id=v_assignment;
     history(v_assignment,v_actor,'PROPOSED','APPROVED','Automatic scheduled assignment; no physical attendance asserted');
     p_created:=p_created+1; EXIT;
    END IF;
   END LOOP;
   UPDATE p5_plan_target SET last_attempt_at=SYSTIMESTAMP WHERE shift_id=t.shift_id AND post_id=t.post_id;
  END LOOP;
  SELECT COUNT(*) INTO p_pending FROM p5_plan_target t JOIN duty_shift sh ON sh.shift_id=t.shift_id JOIN patrol_post p ON p.post_id=t.post_id
   WHERE sh.auto_day IS NOT NULL AND sh.shift_status='APPROVED' AND sh.shift_end>v_now AND p.enabled_flag='Y' AND t.last_attempt_at IS NULL;
  SELECT COUNT(*) INTO p_uncovered FROM p5_plan_target t JOIN duty_shift sh ON sh.shift_id=t.shift_id JOIN patrol_post p ON p.post_id=t.post_id
   WHERE sh.auto_day IS NOT NULL AND sh.shift_status='APPROVED' AND sh.shift_start<=v_now AND sh.shift_end>v_now AND p.enabled_flag='Y'
    AND NOT EXISTS(SELECT 1 FROM duty_assignment da WHERE da.shift_id=t.shift_id AND da.post_id=t.post_id AND da.assignment_status='APPROVED');
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO op_tick; RAISE;
 END;
 PROCEDURE report_availability(p_officer NUMBER,p_unavailable CHAR,p_reason VARCHAR2) IS v_actor NUMBER; v_held TIMESTAMP WITH TIME ZONE;
 BEGIN
  SAVEPOINT op_report; v_actor:=operator_id; lock_ops;
  IF p_unavailable IS NULL OR p_unavailable NOT IN ('Y','N') OR p_reason IS NULL OR LENGTH(TRIM(p_reason))<5 OR LENGTH(p_reason)>400 THEN
   RAISE_APPLICATION_ERROR(-20871,'A meaningful reason for the availability change is required.'); END IF;
  SELECT o.reported_unavailable_at INTO v_held FROM officer_reference o JOIN personnel_source s ON s.source_code=o.source_code
   WHERE o.officer_id=p_officer AND SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(s.source_label) LIKE 'SYNTHETIC%' FOR UPDATE OF o.reported_unavailable_at;
  IF p_unavailable='Y' THEN
   IF v_held IS NOT NULL THEN RAISE_APPLICATION_ERROR(-20871,'Officer is already marked unavailable.'); END IF;
   UPDATE officer_reference SET reported_unavailable_at=SYSTIMESTAMP,reported_unavailable_reason=TRIM(p_reason) WHERE officer_id=p_officer;
   FOR r IN (SELECT assignment_id,assignment_status,shift_id,post_id FROM duty_assignment WHERE officer_id=p_officer AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE')) LOOP
    UPDATE duty_assignment SET assignment_status='RELEASED',released_at=SYSTIMESTAMP,change_reason=TRIM(p_reason) WHERE assignment_id=r.assignment_id;
    history(r.assignment_id,v_actor,r.assignment_status,'RELEASED','Reported unavailable: '||TRIM(p_reason));
    UPDATE p5_plan_target SET last_attempt_at=NULL WHERE shift_id=r.shift_id AND post_id=r.post_id;
   END LOOP;
   audit('REPORTED_UNAVAILABLE',TO_CHAR(p_officer),TRIM(p_reason));
  ELSE
   IF v_held IS NULL THEN RAISE_APPLICATION_ERROR(-20871,'Officer has no availability hold to restore.'); END IF;
   UPDATE officer_reference SET reported_unavailable_at=NULL,reported_unavailable_reason=NULL WHERE officer_id=p_officer;
   audit('REPORTED_RESTORED',TO_CHAR(p_officer),TRIM(p_reason)||'; official eligibility unchanged');
  END IF;
 EXCEPTION WHEN NO_DATA_FOUND THEN ROLLBACK TO op_report; RAISE_APPLICATION_ERROR(-20871,'Choose a known synthetic officer.');
 WHEN OTHERS THEN ROLLBACK TO op_report; RAISE;
 END;
 PROCEDURE find_staff(p_cell VARCHAR2,p_query VARCHAR2,p_offset NUMBER,p_rows OUT SYS_REFCURSOR,p_total OUT NUMBER) IS
  v_actor NUMBER; n NUMBER; v_query VARCHAR2(100);
 BEGIN
  v_actor:=operator_id;
  IF p_offset IS NULL OR p_offset<0 OR p_offset<>TRUNC(p_offset) OR p_offset>100000 OR LENGTH(p_query)>100 THEN RAISE_APPLICATION_ERROR(-20871,'Invalid staff search.'); END IF;
  v_query:=UPPER(TRIM(p_query));
  SELECT COUNT(*) INTO n FROM cell WHERE cell_id=p_cell;
  IF n<>1 THEN RAISE_APPLICATION_ERROR(-20871,'Choose a cell first.'); END IF;
  SELECT COUNT(*) INTO p_total FROM officer_reference o JOIN village v ON v.village_id=o.current_village_id JOIN personnel_source src ON src.source_code=o.source_code
   WHERE v.cell_id=p_cell AND SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(src.source_label) LIKE 'SYNTHETIC%'
    AND (v_query IS NULL OR INSTR(UPPER(o.public_alias),v_query)>0 OR INSTR(UPPER(o.external_officer_ref),v_query)>0);
  OPEN p_rows FOR SELECT o.officer_id,o.public_alias,o.external_officer_ref,v.village_name,o.eligibility_status,o.roster_present_flag,o.reported_unavailable_at,o.reported_unavailable_reason,
   CASE WHEN o.reported_unavailable_at IS NOT NULL THEN 'REPORTED_UNAVAILABLE'
    WHEN fn_p5_officer_eligible(o.officer_id)=0 THEN 'NOT_ELIGIBLE'
    WHEN EXISTS(SELECT 1 FROM duty_assignment da JOIN duty_shift sh ON sh.shift_id=da.shift_id
      WHERE da.officer_id=o.officer_id AND sh.auto_day IS NOT NULL AND sh.shift_status='APPROVED'
      AND da.assignment_status='APPROVED' AND sh.shift_start<=SYSTIMESTAMP AND sh.shift_end>SYSTIMESTAMP) THEN 'SCHEDULED'
    ELSE 'NOT_SCHEDULED_NOW' END duty_state
   FROM officer_reference o JOIN village v ON v.village_id=o.current_village_id JOIN personnel_source src ON src.source_code=o.source_code
   WHERE v.cell_id=p_cell AND SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(src.source_label) LIKE 'SYNTHETIC%'
    AND (v_query IS NULL OR INSTR(UPPER(o.public_alias),v_query)>0 OR INSTR(UPPER(o.external_officer_ref),v_query)>0)
   ORDER BY o.public_alias,o.officer_id OFFSET p_offset ROWS FETCH NEXT 100 ROWS ONLY;
 END;
 PROCEDURE summary(p_rows OUT SYS_REFCURSOR) IS v_actor NUMBER; BEGIN
  v_actor:=operator_id;
  OPEN p_rows FOR SELECT l.operator_enabled,l.morning_start_min,l.evening_start_min,l.evening_end_min,
   (SELECT COUNT(*) FROM officer_reference o WHERE SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND o.roster_present_flag='Y') staff_count,
   (SELECT COUNT(*) FROM officer_reference o WHERE SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND o.reported_unavailable_at IS NOT NULL) held_count,
   (SELECT COUNT(*) FROM personnel_source s WHERE SUBSTR(s.source_code,1,10)='P5_ROSTER_' AND (s.enabled_flag<>'Y' OR s.last_success_at IS NULL OR s.last_success_at<SYSTIMESTAMP-NUMTODSINTERVAL(s.max_age_minutes,'MINUTE'))) stale_sources,
   (SELECT COUNT(*) FROM patrol_post p WHERE p.auto_cell_id IS NOT NULL AND p.enabled_flag='Y') cell_count,
   (SELECT COUNT(DISTINCT v.post_id) FROM vw_verified_duty_contacts v JOIN patrol_post p ON p.post_id=v.post_id WHERE p.auto_cell_id IS NOT NULL) listed_cells,
   (SELECT COUNT(*) FROM p5_plan_target t JOIN duty_shift sh ON sh.shift_id=t.shift_id JOIN patrol_post p ON p.post_id=t.post_id
    WHERE sh.auto_day IS NOT NULL AND sh.shift_status='APPROVED' AND sh.shift_start<=SYSTIMESTAMP AND sh.shift_end>SYSTIMESTAMP AND p.enabled_flag='Y') current_cells
   FROM p5_oper_lock l WHERE l.mutex_id=1;
 END;
 -- Explicit synthetic renewal only. No officer status, transfer, missing member or pending official event may be overwritten.
 PROCEDURE verify_practice_renewal(p_payload CLOB) IS v_actor NUMBER; obj JSON_OBJECT_T; v_source VARCHAR2(50); n NUMBER; expected NUMBER; matched NUMBER;
 BEGIN
  v_actor:=operator_id; lock_ops; obj:=JSON_OBJECT_T.parse(p_payload); v_source:=obj.get_string('source_code');
  IF v_source IS NULL OR NOT REGEXP_LIKE(v_source,'^P5_ROSTER_NAT26_[0-9]{3}$') THEN RAISE_APPLICATION_ERROR(-20871,'Practice renewal is limited to the national synthetic roster.'); END IF;
  SELECT COUNT(*) INTO n FROM p5_feed_event WHERE source_code=v_source;
  IF n>0 THEN RAISE_APPLICATION_ERROR(-20871,'This practice source has official-style changes; upload a current signed file instead.'); END IF;
  SELECT COUNT(*) INTO expected FROM JSON_TABLE(p_payload,'$.officers[*]' COLUMNS(external_key VARCHAR2(100) PATH '$.external_ref'));
  SELECT COUNT(*) INTO n FROM officer_reference WHERE source_code=v_source;
  SELECT COUNT(*) INTO matched FROM JSON_TABLE(p_payload,'$.officers[*]' COLUMNS(
   external_key VARCHAR2(100) PATH '$.external_ref',alias_text VARCHAR2(100) PATH '$.public_alias',village_key VARCHAR2(100) PATH '$.village_id',status_code VARCHAR2(20) PATH '$.status')) j
   JOIN officer_reference o ON o.source_code=v_source AND o.external_officer_ref=j.external_key
    AND o.public_alias=j.alias_text AND o.current_village_id=j.village_key AND o.eligibility_status=j.status_code AND o.roster_present_flag='Y'
    AND o.pending_effective_at IS NULL;
  IF expected=0 OR n<>expected OR matched<>expected THEN RAISE_APPLICATION_ERROR(-20871,'Practice roster no longer matches saved official fields. Upload current signed records.'); END IF;
 END;
END pkg_abany_operator;
/
SHOW ERRORS
GRANT EXECUTE ON pkg_abany_operator TO abany_auth_admin;
DECLARE n NUMBER; BEGIN
 SELECT COUNT(*) INTO n FROM user_objects WHERE object_name='PKG_ABANY_OPERATOR' AND object_type IN ('PACKAGE','PACKAGE BODY') AND status='VALID';
 IF n<>2 THEN RAISE_APPLICATION_ERROR(-20895,'Operator API failed compilation. Inspect USER_ERRORS.'); END IF;
END;
/
