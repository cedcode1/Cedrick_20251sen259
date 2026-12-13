-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- One controlled academic workflow for the local authenticated authority adapter.
-- No real roster, real phone, GPS, official dispatch, or automatic supervisor approval.
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
CREATE OR REPLACE PACKAGE pkg_p5_workflow AUTHID DEFINER AS
 PROCEDURE configure(p_actor IN VARCHAR2,p_action IN VARCHAR2,p_a IN VARCHAR2,p_b IN VARCHAR2,p_result OUT NUMBER);
 PROCEDURE create_shift(p_actor IN VARCHAR2,p_start IN VARCHAR2,p_end IN VARCHAR2,p_result OUT NUMBER);
 PROCEDURE duty_action(p_actor IN VARCHAR2,p_action IN VARCHAR2,p_assignment IN NUMBER,p_value IN VARCHAR2,p_reason IN VARCHAR2,p_result OUT NUMBER);
 PROCEDURE import_roster(p_actor IN VARCHAR2,p_payload IN CLOB,p_allow_missing IN CHAR,p_preview IN CHAR,
  p_created OUT NUMBER,p_updated OUT NUMBER,p_absent OUT NUMBER,p_replay OUT CHAR);
 PROCEDURE submit_event(p_actor IN VARCHAR2,p_payload IN CLOB,p_state OUT VARCHAR2);
 PROCEDURE apply_due(p_actor IN VARCHAR2,p_count OUT NUMBER);
 PROCEDURE reconcile(p_actor IN VARCHAR2,p_shift IN NUMBER,p_created OUT NUMBER,p_uncovered OUT NUMBER);
 PROCEDURE list_data(p_actor IN VARCHAR2,p_kind IN VARCHAR2,p_rows OUT SYS_REFCURSOR);
END pkg_p5_workflow;
/
SHOW ERRORS PACKAGE pkg_p5_workflow
CREATE OR REPLACE PACKAGE BODY pkg_p5_workflow AS
 PROCEDURE lock_ops IS v_id NUMBER; BEGIN
  SELECT mutex_id INTO v_id FROM p5_oper_lock WHERE mutex_id=1 FOR UPDATE;
 END;
 FUNCTION actor(p_login VARCHAR2,p_admin CHAR DEFAULT 'N') RETURN NUMBER IS v_id NUMBER; v_session VARCHAR2(128); BEGIN
  v_session:=SYS_CONTEXT('USERENV','SESSION_USER');
  IF v_session='ABANY_AUTH_SUP' AND p_admin='Y' THEN RAISE_APPLICATION_ERROR(-20860,'Administrator session required.'); END IF;
  IF v_session<>'CEDRICK_ADMIN' AND NOT (v_session='ABANY_AUTH_ADMIN' AND p_login='P5_WORKFLOW_ADMIN')
   AND NOT (v_session='ABANY_AUTH_SUP' AND p_login='P5_WORKFLOW_SUPERVISOR') THEN
   RAISE_APPLICATION_ERROR(-20860,'Authority identity does not match database session.');
  END IF;
  SELECT user_id INTO v_id FROM authority_user
   WHERE login_name=p_login AND SUBSTR(login_name,1,12)='P5_WORKFLOW_' AND active_flag='Y'
    AND (user_role='ADMIN' OR (p_admin='N' AND user_role='SUPERVISOR'));
  RETURN v_id;
 EXCEPTION WHEN NO_DATA_FOUND THEN RAISE_APPLICATION_ERROR(-20860,'Active academic authority account required.');
 END;
 PROCEDURE log_action(p_actor VARCHAR2,p_action VARCHAR2,p_ref VARCHAR2,p_detail VARCHAR2) IS BEGIN
  INSERT INTO p5_workflow_audit(actor_login,action_kind,object_ref,detail)
   VALUES(p_actor,p_action,p_ref,SUBSTR(p_detail,1,400));
 END;
 FUNCTION num(p_value VARCHAR2) RETURN NUMBER IS BEGIN
  IF p_value IS NULL OR NOT REGEXP_LIKE(p_value,'^[0-9]{1,12}$') OR TO_NUMBER(p_value)<1 THEN
   RAISE_APPLICATION_ERROR(-20861,'Positive numeric ID required.');
  END IF;
  RETURN TO_NUMBER(p_value);
 END;
 FUNCTION stamp(p_value VARCHAR2) RETURN TIMESTAMP WITH TIME ZONE IS BEGIN
  IF p_value IS NULL OR NOT REGEXP_LIKE(p_value,'^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}[+-][0-9]{2}:[0-9]{2}$') THEN
   RAISE_APPLICATION_ERROR(-20861,'Use ISO timestamp with explicit offset.');
  END IF;
  RETURN TO_TIMESTAMP_TZ(p_value,'FXYYYY-MM-DD"T"HH24:MI:SSTZH:TZM');
 END;
 PROCEDURE require_post(p_id NUMBER) IS n NUMBER; BEGIN
  SELECT COUNT(*) INTO n FROM patrol_post WHERE post_id=p_id AND SUBSTR(post_label,1,19)='SYNTHETIC WORKFLOW ';
  IF n<>1 THEN RAISE_APPLICATION_ERROR(-20862,'Select a synthetic workflow post.'); END IF;
 END;
 PROCEDURE require_source(p_source VARCHAR2) IS n NUMBER; BEGIN
  SELECT COUNT(*) INTO n FROM personnel_source WHERE source_code=p_source AND SUBSTR(source_code,1,10)='P5_ROSTER_'
   AND UPPER(source_label) LIKE 'SYNTHETIC%' AND enabled_flag='Y';
  IF n<>1 THEN RAISE_APPLICATION_ERROR(-20863,'Registered enabled synthetic roster source required.'); END IF;
 END;
 FUNCTION str(p_obj JSON_OBJECT_T,p_key VARCHAR2,p_optional CHAR DEFAULT 'N') RETURN VARCHAR2 IS
  v_elem JSON_ELEMENT_T; v_text VARCHAR2(32767);
 BEGIN
  IF NOT p_obj.has(p_key) THEN
   IF p_optional='Y' THEN RETURN NULL; END IF;
   RAISE_APPLICATION_ERROR(-20864,'Missing field: '||p_key);
  END IF;
  v_elem:=p_obj.get(p_key);
  IF v_elem IS NULL OR NOT v_elem.is_string THEN RAISE_APPLICATION_ERROR(-20864,'String field required: '||p_key); END IF;
  v_text:=p_obj.get_string(p_key);
  IF v_text IS NULL OR TRIM(v_text)<>v_text THEN RAISE_APPLICATION_ERROR(-20864,'Nonempty trimmed field required: '||p_key); END IF;
  RETURN v_text;
 END;
 PROCEDURE configure(p_actor IN VARCHAR2,p_action IN VARCHAR2,p_a IN VARCHAR2,p_b IN VARCHAR2,p_result OUT NUMBER) IS
  v_actor NUMBER; v_id NUMBER; v_shift_id NUMBER; v_n NUMBER; v_state VARCHAR2(15); v_expiry TIMESTAMP WITH TIME ZONE;
 BEGIN
  SAVEPOINT workflow_config;
  lock_ops;
  v_actor:=actor(p_actor,CASE WHEN p_action IN ('SOURCE','SOURCE_DISABLE','SOURCE_ENABLE','REST_MINUTES','POST','POST_DISABLE','POST_ENABLE','COVERAGE','COVERAGE_REMOVE','CONTACT') THEN 'Y' ELSE 'N' END);
  p_result:=NULL;
  CASE p_action
   WHEN 'SOURCE' THEN
    IF p_a IS NULL OR NOT REGEXP_LIKE(p_a,'^P5_ROSTER_[A-Z0-9_]{1,40}$') THEN RAISE_APPLICATION_ERROR(-20861,'Synthetic roster source code required.'); END IF;
    INSERT INTO personnel_source(source_code,source_label) VALUES(p_a,'SYNTHETIC workflow source');
   WHEN 'SOURCE_DISABLE' THEN
    require_source(p_a);
    UPDATE personnel_source SET enabled_flag='N',last_success_at=NULL WHERE source_code=p_a;
    UPDATE duty_assignment SET assignment_status='CANCELLED',released_at=SYSTIMESTAMP,change_reason='Synthetic source disabled'
     WHERE officer_id IN (SELECT officer_id FROM officer_reference WHERE source_code=p_a) AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
   WHEN 'SOURCE_ENABLE' THEN
    UPDATE personnel_source SET enabled_flag='Y',last_success_at=NULL WHERE source_code=p_a AND SUBSTR(source_code,1,10)='P5_ROSTER_' AND UPPER(source_label) LIKE 'SYNTHETIC%' AND enabled_flag='N';
    IF SQL%ROWCOUNT<>1 THEN RAISE_APPLICATION_ERROR(-20863,'Disabled synthetic source required.'); END IF;
   WHEN 'REST_MINUTES' THEN
    IF p_a IS NULL OR NOT REGEXP_LIKE(p_a,'^[0-9]{1,4}    IF p_a IS NULL OR LENGTH(p_a)>130 OR LENGTH(TRIM(p_a))<3 THEN RAISE_APPLICATION_ERROR(-20861,'Post label required.'); END IF;
    INSERT INTO patrol_post(post_label,home_village_id) VALUES('SYNTHETIC WORKFLOW '||TRIM(p_a),p_b) RETURNING post_id INTO p_result;
   WHEN 'POST_DISABLE' THEN
    v_id:=num(p_a); require_post(v_id);
    UPDATE patrol_post SET enabled_flag='N' WHERE post_id=v_id;
    UPDATE duty_assignment SET assignment_status='CANCELLED',released_at=SYSTIMESTAMP,change_reason='Synthetic post disabled' WHERE post_id=v_id AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
   WHEN 'POST_ENABLE' THEN
    v_id:=num(p_a); require_post(v_id); UPDATE patrol_post SET enabled_flag='Y' WHERE post_id=v_id;
   WHEN 'COVERAGE' THEN
    v_id:=num(p_a); require_post(v_id);
    INSERT INTO post_coverage(post_id,village_id)
    SELECT p.post_id,v.village_id FROM patrol_post p JOIN village pv ON pv.village_id=p.home_village_id
     JOIN cell pc ON pc.cell_id=pv.cell_id JOIN village v ON v.village_id=p_b JOIN cell vc ON vc.cell_id=v.cell_id
     WHERE p.post_id=v_id AND pc.sector_id=vc.sector_id;
    IF SQL%ROWCOUNT<>1 THEN RAISE_APPLICATION_ERROR(-20862,'Coverage must be in the configured sector.'); END IF;
   WHEN 'COVERAGE_REMOVE' THEN
    v_id:=num(p_a); require_post(v_id);
    DELETE FROM post_coverage WHERE post_id=v_id AND village_id=p_b;
    IF SQL%ROWCOUNT<>1 THEN RAISE_APPLICATION_ERROR(-20862,'Coverage not found.'); END IF;
    SELECT COUNT(*) INTO v_n FROM post_coverage WHERE post_id=v_id;
    IF v_n=0 THEN UPDATE duty_assignment SET assignment_status='CANCELLED',released_at=SYSTIMESTAMP,change_reason='All post coverage removed' WHERE post_id=v_id AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE'); END IF;
   WHEN 'SHIFT_CANCEL' THEN
    v_id:=num(p_a);
    UPDATE duty_shift SET shift_status='CANCELLED' WHERE shift_id=v_id AND shift_end>SYSTIMESTAMP AND shift_status<>'CANCELLED'
     AND EXISTS (SELECT 1 FROM p5_workflow_audit l WHERE l.action_kind='CREATE_SHIFT' AND l.object_ref=TO_CHAR(v_id));
    IF SQL%ROWCOUNT<>1 THEN RAISE_APPLICATION_ERROR(-20861,'Open workflow shift required.'); END IF;
    UPDATE duty_assignment SET assignment_status='CANCELLED',released_at=SYSTIMESTAMP,change_reason='Workflow shift cancelled' WHERE shift_id=v_id AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
   WHEN 'TARGET' THEN
    v_id:=num(p_b); v_shift_id:=num(p_a); require_post(v_id);
    SELECT shift_status INTO v_state FROM duty_shift WHERE shift_id=v_shift_id AND shift_end>SYSTIMESTAMP
     AND EXISTS(SELECT 1 FROM p5_workflow_audit l WHERE l.action_kind='CREATE_SHIFT' AND l.object_ref=TO_CHAR(v_shift_id)) FOR UPDATE;
    IF v_state<>'DRAFT' THEN RAISE_APPLICATION_ERROR(-20861,'Set targets before approving the shift.'); END IF;
    SELECT COUNT(*) INTO v_n FROM post_coverage WHERE post_id=v_id;
    IF v_n=0 THEN RAISE_APPLICATION_ERROR(-20862,'Configure village coverage first.'); END IF;
    INSERT INTO p5_plan_target(shift_id,post_id,created_by) VALUES(v_shift_id,v_id,v_actor);
   WHEN 'TARGET_REMOVE' THEN
    v_id:=num(p_b); v_shift_id:=num(p_a); require_post(v_id);
    SELECT shift_status INTO v_state FROM duty_shift WHERE shift_id=v_shift_id AND shift_end>SYSTIMESTAMP FOR UPDATE;
    IF v_state<>'DRAFT' THEN RAISE_APPLICATION_ERROR(-20861,'Only draft targets can be removed.'); END IF;
    SELECT COUNT(*) INTO v_n FROM duty_assignment WHERE shift_id=v_shift_id AND post_id=v_id AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
    IF v_n>0 THEN RAISE_APPLICATION_ERROR(-20861,'Cancel or override the proposal before removing its target.'); END IF;
    DELETE FROM p5_plan_target WHERE shift_id=v_shift_id AND post_id=v_id;
    IF SQL%ROWCOUNT<>1 THEN RAISE_APPLICATION_ERROR(-20861,'Target not found.'); END IF;
   WHEN 'CONTACT' THEN
    v_id:=num(p_a); require_post(v_id);
    IF p_b IS NULL OR LENGTH(p_b)>130 THEN RAISE_APPLICATION_ERROR(-20861,'Synthetic contact label required.'); END IF;
    INSERT INTO public_duty_contact(post_id,display_label,contact_value,channel_type)
     VALUES(v_id,'SYNTHETIC '||p_b,'NOT-A-REAL-NUMBER','SERVICE_PHONE') RETURNING contact_id INTO p_result;
   WHEN 'CONTACT_APPROVE' THEN
    v_id:=num(p_a);
    SELECT post_id INTO v_n FROM public_duty_contact WHERE contact_id=v_id AND contact_value='NOT-A-REAL-NUMBER'; require_post(v_n);
    UPDATE public_duty_contact SET approved_flag='Y',approved_by=v_actor,approved_at=SYSTIMESTAMP WHERE contact_id=v_id;
   WHEN 'CONTACT_EXPIRY' THEN
    v_id:=num(p_a);
    SELECT post_id INTO v_n FROM public_duty_contact WHERE contact_id=v_id AND contact_value='NOT-A-REAL-NUMBER'; require_post(v_n);
    v_expiry:=stamp(p_b);
    UPDATE public_duty_contact SET valid_until=v_expiry WHERE contact_id=v_id;
   WHEN 'CONTACT_REVOKE' THEN
    v_id:=num(p_a);
    SELECT post_id INTO v_n FROM public_duty_contact WHERE contact_id=v_id AND contact_value='NOT-A-REAL-NUMBER'; require_post(v_n);
    UPDATE public_duty_contact SET approved_flag='N',approved_by=v_actor,approved_at=SYSTIMESTAMP WHERE contact_id=v_id;
   ELSE RAISE_APPLICATION_ERROR(-20861,'Unknown configuration action.');
  END CASE;
  log_action(p_actor,p_action,COALESCE(TO_CHAR(p_result),p_a),'Academic workflow configuration');
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO workflow_config; RAISE;
 END;
 PROCEDURE create_shift(p_actor IN VARCHAR2,p_start IN VARCHAR2,p_end IN VARCHAR2,p_result OUT NUMBER) IS
  v_actor NUMBER; v_start TIMESTAMP WITH TIME ZONE; v_end TIMESTAMP WITH TIME ZONE;
 BEGIN
  SAVEPOINT workflow_shift; lock_ops; v_actor:=actor(p_actor); v_start:=stamp(p_start); v_end:=stamp(p_end);
  IF v_end<=v_start OR v_end<=SYSTIMESTAMP THEN RAISE_APPLICATION_ERROR(-20861,'Shift end must be later than start and current time.'); END IF;
  INSERT INTO duty_shift(shift_start,shift_end) VALUES(v_start,v_end) RETURNING shift_id INTO p_result;
  log_action(p_actor,'CREATE_SHIFT',TO_CHAR(p_result),'Explicit operator-defined interval; no automatic publication');
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO workflow_shift; RAISE;
 END;
 PROCEDURE duty_action(p_actor IN VARCHAR2,p_action IN VARCHAR2,p_assignment IN NUMBER,p_value IN VARCHAR2,p_reason IN VARCHAR2,p_result OUT NUMBER) IS
  v_actor NUMBER; v_post NUMBER; v_shift NUMBER; v_state VARCHAR2(20); v_count NUMBER; v_old NUMBER; v_new NUMBER;
 BEGIN
  SAVEPOINT workflow_action; lock_ops; v_actor:=actor(p_actor); p_result:=NULL;
  SELECT a.post_id,a.shift_id,a.assignment_status,a.officer_id INTO v_post,v_shift,v_state,v_old
   FROM duty_assignment a JOIN p5_plan_target t ON t.shift_id=a.shift_id AND t.post_id=a.post_id
   JOIN officer_reference o ON o.officer_id=a.officer_id WHERE a.assignment_id=p_assignment
    AND SUBSTR(o.source_code,1,10)='P5_ROSTER_' FOR UPDATE OF a.assignment_status;
  require_post(v_post);
  CASE p_action
   WHEN 'APPROVE' THEN pkg_abanyerondo.supervisor_approve(p_assignment,v_actor);
   WHEN 'ARRIVAL' THEN pkg_abanyerondo.confirm_arrival(p_assignment,v_actor,p_value);
   WHEN 'RELEASE' THEN pkg_abanyerondo.emergency_release(p_assignment,v_actor,p_reason);
   WHEN 'OVERRIDE' THEN
    IF v_state NOT IN ('PROPOSED','RELEASED','CANCELLED') OR p_reason IS NULL OR LENGTH(TRIM(p_reason))<5 THEN
     RAISE_APPLICATION_ERROR(-20865,'Override proposal or released duty only; confirmed departure must be recorded first.');
    END IF;
    v_new:=num(p_value);
    SELECT COUNT(*) INTO v_count FROM officer_reference o JOIN personnel_source s ON s.source_code=o.source_code
     WHERE o.officer_id=v_new AND o.officer_id<>v_old AND SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(s.source_label) LIKE 'SYNTHETIC%';
    IF v_count<>1 THEN RAISE_APPLICATION_ERROR(-20865,'Select another synthetic roster officer.'); END IF;
    -- Discard only unconfirmed proposal, never undo a confirmed departure.
    IF v_state='PROPOSED' THEN
     UPDATE duty_assignment SET assignment_status='CANCELLED',released_at=SYSTIMESTAMP,change_reason=p_reason WHERE assignment_id=p_assignment;
     INSERT INTO duty_change_log(assignment_id,changed_by,old_status,new_status,change_reason)
      VALUES(p_assignment,v_actor,'PROPOSED','CANCELLED',p_reason);
    END IF;
    pkg_abanyerondo.auto_assign(v_shift,v_new,v_post,p_result);
    UPDATE duty_assignment SET assignment_origin='MANUAL',change_reason=p_reason WHERE assignment_id=p_result;
    INSERT INTO duty_change_log(assignment_id,changed_by,old_status,new_status,change_reason)
     VALUES(p_result,v_actor,'PROPOSED','PROPOSED',p_reason);
   ELSE RAISE_APPLICATION_ERROR(-20861,'Unknown duty action.');
  END CASE;
  log_action(p_actor,p_action,TO_CHAR(p_assignment),COALESCE(p_reason,'Operator action; replacement: '||TO_CHAR(p_result)));
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO workflow_action; RAISE;
 END;
 PROCEDURE import_roster(p_actor IN VARCHAR2,p_payload IN CLOB,p_allow_missing IN CHAR,p_preview IN CHAR,
  p_created OUT NUMBER,p_updated OUT NUMBER,p_absent OUT NUMBER,p_replay OUT CHAR) IS v_actor NUMBER;
 BEGIN
  SAVEPOINT workflow_import; lock_ops; v_actor:=actor(p_actor,'Y');
  IF p_preview IS NULL OR p_preview NOT IN ('Y','N') THEN RAISE_APPLICATION_ERROR(-20861,'Preview flag required.'); END IF;
  pkg_p5_roster.replace_document(p_payload,p_allow_missing,p_created,p_updated,p_absent,p_replay);
  IF p_preview='Y' THEN ROLLBACK TO workflow_import;
  ELSE log_action(p_actor,'ROSTER_IMPORT',NULL,'Created='||p_created||'; updated='||p_updated||'; absent='||p_absent||'; replay='||p_replay); END IF;
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO workflow_import; RAISE;
 END;
 PROCEDURE apply_one(p_source VARCHAR2,p_id VARCHAR2) IS
  v_payload CLOB; v_obj JSON_OBJECT_T; v_ref VARCHAR2(100); v_kind VARCHAR2(25); v_state VARCHAR2(15);
  v_effective TIMESTAMP WITH TIME ZONE; v_occurred TIMESTAMP WITH TIME ZONE;
  v_officer NUMBER; v_prev TIMESTAMP WITH TIME ZONE; v_old_sync TIMESTAMP WITH TIME ZONE;
  v_status VARCHAR2(20); v_village VARCHAR2(100); v_alias VARCHAR2(100); v_present CHAR(1);
  v_source_time TIMESTAMP WITH TIME ZONE; v_snapshot_time TIMESTAMP WITH TIME ZONE; v_max NUMBER; v_event VARCHAR2(100); v_n NUMBER;
 BEGIN
  SELECT payload,external_ref,event_kind,state,effective_at,occurred_at
   INTO v_payload,v_ref,v_kind,v_state,v_effective,v_occurred FROM p5_feed_event
   WHERE source_code=p_source AND message_id=p_id FOR UPDATE;
  IF v_state<>'PENDING' OR v_effective>SYSTIMESTAMP THEN RETURN; END IF;
  SELECT COUNT(*) INTO v_n FROM personnel_source WHERE source_code=p_source AND enabled_flag='Y' AND UPPER(source_label) LIKE 'SYNTHETIC%';
  IF v_n<>1 THEN
   UPDATE p5_feed_event SET state='QUARANTINED',detail='Source disabled before effective time' WHERE source_code=p_source AND message_id=p_id; RETURN;
  END IF;
  SELECT last_success_at,max_age_minutes INTO v_source_time,v_max FROM personnel_source WHERE source_code=p_source FOR UPDATE;
  SELECT MAX(effective_at) INTO v_snapshot_time FROM personnel_roster_document WHERE source_code=p_source;
  IF v_snapshot_time IS NOT NULL AND v_effective<=v_snapshot_time THEN
   UPDATE p5_feed_event SET state='STALE',detail='Superseded by complete authoritative snapshot' WHERE source_code=p_source AND message_id=p_id; RETURN;
  END IF;
  v_obj:=JSON_OBJECT_T.parse(v_payload);
  BEGIN
   SELECT officer_id,last_event_at,last_synced_at,eligibility_status,current_village_id,public_alias,roster_present_flag
    INTO v_officer,v_prev,v_old_sync,v_status,v_village,v_alias,v_present FROM officer_reference
    WHERE source_code=p_source AND external_officer_ref=v_ref FOR UPDATE;
  EXCEPTION WHEN NO_DATA_FOUND THEN v_officer:=NULL;
  END;
  IF v_officer IS NOT NULL AND v_effective<=v_prev THEN
   UPDATE p5_feed_event SET state=CASE WHEN v_effective=v_prev THEN 'QUARANTINED' ELSE 'STALE' END,detail='Not newer than current authoritative officer state'
    WHERE source_code=p_source AND message_id=p_id; RETURN;
  END IF;
  IF v_officer IS NULL AND v_kind<>'ENROLLED' THEN
   UPDATE p5_feed_event SET state='QUARANTINED',detail='Unknown officer; require official enrollment or snapshot'
    WHERE source_code=p_source AND message_id=p_id; RETURN;
  END IF;
  IF v_kind='ENROLLED' AND v_officer IS NOT NULL AND v_present='Y' THEN
   UPDATE p5_feed_event SET state='QUARANTINED',detail='Existing roster member requires an explicit status or transfer event' WHERE source_code=p_source AND message_id=p_id; RETURN;
  END IF;
  IF v_kind='ENROLLED' THEN
   v_alias:=str(v_obj,'public_alias'); v_village:=str(v_obj,'village_id'); v_status:='ACTIVE'; v_present:='Y';
  ELSIF v_kind='TRANSFERRED' THEN v_village:=str(v_obj,'village_id');
  ELSIF v_kind='REINSTATED' THEN v_status:='ACTIVE';
  ELSE v_status:=v_kind;
  END IF;
  IF v_officer IS NULL THEN
   INSERT INTO officer_reference(source_code,external_officer_ref,public_alias,current_village_id,eligibility_status,last_event_at,last_synced_at,roster_present_flag)
    VALUES(p_source,v_ref,v_alias,v_village,v_status,v_effective,v_effective,v_present) RETURNING officer_id INTO v_officer;
  ELSE
   -- A status/geography update or freshness lapse never silently reactivates old attendance.
   IF v_kind IN ('TRANSFERRED','SUSPENDED','DISMISSED','ENROLLED','REINSTATED') OR v_source_time IS NULL
      OR v_source_time<SYSTIMESTAMP-NUMTODSINTERVAL(v_max,'MINUTE')
      OR v_old_sync<SYSTIMESTAMP-NUMTODSINTERVAL(v_max,'MINUTE') THEN
    UPDATE duty_assignment SET assignment_status='CANCELLED',released_at=SYSTIMESTAMP,change_reason='Synthetic external event: '||v_kind
     WHERE officer_id=v_officer AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
   END IF;
   UPDATE officer_reference SET eligibility_status=v_status,current_village_id=v_village,public_alias=v_alias,
    roster_present_flag=v_present,last_event_at=v_effective,last_synced_at=v_effective WHERE officer_id=v_officer;
  END IF;
  SELECT 'P5EVT:'||RAWTOHEX(STANDARD_HASH(p_id,'SHA256')) INTO v_event FROM dual;
  INSERT INTO personnel_event(source_code,external_event_id,officer_id,event_kind,effective_at,occurred_at,event_status,new_village_id,event_note)
   VALUES(p_source,v_event,v_officer,v_kind,v_effective,v_occurred,'APPLIED',v_village,'Synthetic signed-adapter event '||p_id);
  UPDATE personnel_source SET last_success_at=CASE WHEN last_success_at IS NULL OR last_success_at<v_effective THEN v_effective ELSE last_success_at END
   WHERE source_code=p_source;
  UPDATE p5_feed_event SET state='APPLIED',detail='Authoritative change applied; coverage reassessed separately' WHERE source_code=p_source AND message_id=p_id;
 END;
 PROCEDURE submit_event(p_actor IN VARCHAR2,p_payload IN CLOB,p_state OUT VARCHAR2) IS
  v_actor NUMBER; v_obj JSON_OBJECT_T; v_source VARCHAR2(50); v_id VARCHAR2(100); v_ref VARCHAR2(100);
  v_kind VARCHAR2(25); v_effective TIMESTAMP WITH TIME ZONE; v_occurred TIMESTAMP WITH TIME ZONE; v_old CLOB;
  v_village VARCHAR2(100); v_alias VARCHAR2(100); v_n NUMBER;
 BEGIN
  SAVEPOINT workflow_event; lock_ops; v_actor:=actor(p_actor,'Y');
  IF p_payload IS NULL OR DBMS_LOB.GETLENGTH(p_payload)>1000000 THEN RAISE_APPLICATION_ERROR(-20864,'Invalid event document size.'); END IF;
  SELECT COUNT(*) INTO v_n FROM dual WHERE p_payload IS JSON (STRICT WITH UNIQUE KEYS);
  IF v_n<>1 THEN RAISE_APPLICATION_ERROR(-20864,'Strict event JSON required.'); END IF;
  v_obj:=JSON_OBJECT_T.parse(p_payload);
  v_source:=str(v_obj,'source_code'); v_id:=str(v_obj,'event_id'); v_ref:=str(v_obj,'external_ref'); v_kind:=str(v_obj,'event_kind');
  v_effective:=stamp(str(v_obj,'effective_at')); v_occurred:=stamp(str(v_obj,'occurred_at'));
  require_source(v_source);
  IF NOT REGEXP_LIKE(v_id,'^[A-Za-z0-9_-]{1,100}$') OR NOT REGEXP_LIKE(v_ref,'^[A-Za-z0-9_-]{1,100}$')
     OR v_kind NOT IN ('ENROLLED','TRANSFERRED','SUSPENDED','DISMISSED','REINSTATED') OR v_occurred>SYSTIMESTAMP
     OR v_effective> SYSTIMESTAMP+NUMTODSINTERVAL(365,'DAY') THEN RAISE_APPLICATION_ERROR(-20864,'Invalid event identity, kind or time.'); END IF;
  IF v_kind IN ('ENROLLED','TRANSFERRED') THEN
   v_village:=str(v_obj,'village_id');
   SELECT COUNT(*) INTO v_n FROM village WHERE village_id=v_village;
   IF v_n<>1 THEN RAISE_APPLICATION_ERROR(-20864,'Unknown authoritative village.'); END IF;
  END IF;
  IF v_kind='ENROLLED' THEN
   v_alias:=str(v_obj,'public_alias');
   IF SUBSTR(v_alias,1,10)<>'SYNTHETIC ' THEN RAISE_APPLICATION_ERROR(-20864,'Synthetic alias required.'); END IF;
  END IF;
  IF v_obj.get_size<>CASE WHEN v_kind='ENROLLED' THEN 8 WHEN v_kind='TRANSFERRED' THEN 7 ELSE 6 END THEN
   RAISE_APPLICATION_ERROR(-20864,'Unexpected event fields.'); END IF;
  BEGIN
   SELECT payload,state INTO v_old,p_state FROM p5_feed_event WHERE source_code=v_source AND message_id=v_id;
   IF DBMS_LOB.COMPARE(v_old,p_payload)<>0 THEN
    p_state:='CONFLICT'; log_action(p_actor,'EVENT_CONFLICT',v_source||':'||v_id,'Conflicting payload rejected; original retained');
   END IF;
   RETURN;
  EXCEPTION WHEN NO_DATA_FOUND THEN NULL; END;
  INSERT INTO p5_feed_event(source_code,message_id,external_ref,event_kind,effective_at,occurred_at,payload,received_by)
   VALUES(v_source,v_id,v_ref,v_kind,v_effective,v_occurred,p_payload,p_actor);
  apply_one(v_source,v_id);
  SELECT state INTO p_state FROM p5_feed_event WHERE source_code=v_source AND message_id=v_id;
  log_action(p_actor,'EVENT_RECEIVED',v_source||':'||v_id,p_state);
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO workflow_event; RAISE;
 END;
 PROCEDURE apply_due(p_actor IN VARCHAR2,p_count OUT NUMBER) IS v_actor NUMBER; BEGIN
  SAVEPOINT workflow_due; lock_ops; v_actor:=actor(p_actor,'Y'); p_count:=0;
  FOR e IN (SELECT source_code,message_id FROM p5_feed_event WHERE state='PENDING' AND effective_at<=SYSTIMESTAMP ORDER BY effective_at,received_at,message_id) LOOP
   SAVEPOINT workflow_due_item;
   BEGIN
    apply_one(e.source_code,e.message_id); p_count:=p_count+1;
   EXCEPTION WHEN OTHERS THEN
    ROLLBACK TO workflow_due_item;
    log_action(p_actor,'EVENT_RETRY',e.source_code||':'||e.message_id,'Unexpected Oracle failure; remains pending, SQLCODE='||SQLCODE);
   END;
  END LOOP;
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO workflow_due; RAISE;
 END;
 PROCEDURE reconcile(p_actor IN VARCHAR2,p_shift IN NUMBER,p_created OUT NUMBER,p_uncovered OUT NUMBER) IS
  v_actor NUMBER; v_n NUMBER; v_ass NUMBER; v_code NUMBER; v_valid NUMBER;
 BEGIN
  SAVEPOINT workflow_reconcile; lock_ops; v_actor:=actor(p_actor); p_created:=0; p_uncovered:=0;
  FOR t IN (SELECT t.shift_id,t.post_id,s.shift_start,s.shift_end,s.shift_status,p.enabled_flag
   FROM p5_plan_target t JOIN duty_shift s ON s.shift_id=t.shift_id JOIN patrol_post p ON p.post_id=t.post_id
   WHERE p_shift IS NULL OR t.shift_id=p_shift ORDER BY s.shift_start,t.shift_id,t.post_id) LOOP
   require_post(t.post_id);
   FOR a IN (SELECT a.assignment_id,a.officer_id,a.assignment_status FROM duty_assignment a
    WHERE a.shift_id=t.shift_id AND a.post_id=t.post_id AND a.assignment_status IN ('PROPOSED','APPROVED','ACTIVE')) LOOP
    v_valid:=0;
    IF t.shift_status<>'CANCELLED' AND t.shift_end>SYSTIMESTAMP AND t.enabled_flag='Y' THEN
     SELECT COUNT(*) INTO v_valid FROM officer_reference o JOIN personnel_source src ON src.source_code=o.source_code
      JOIN village ov ON ov.village_id=o.current_village_id JOIN cell oc ON oc.cell_id=ov.cell_id
      JOIN patrol_post pp ON pp.post_id=t.post_id JOIN village pv ON pv.village_id=pp.home_village_id JOIN cell pc ON pc.cell_id=pv.cell_id
      WHERE o.officer_id=a.officer_id AND SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(src.source_label) LIKE 'SYNTHETIC%'
       AND oc.sector_id=pc.sector_id AND fn_p5_officer_eligible(o.officer_id)=1
       AND EXISTS (SELECT 1 FROM post_coverage cov JOIN village cv ON cv.village_id=cov.village_id JOIN cell cc ON cc.cell_id=cv.cell_id WHERE cov.post_id=t.post_id AND cc.sector_id=pc.sector_id);
    END IF;
    IF v_valid=0 THEN
     UPDATE duty_assignment SET assignment_status=CASE WHEN t.shift_end<=SYSTIMESTAMP AND a.assignment_status='ACTIVE' THEN 'COMPLETED' ELSE 'CANCELLED' END,
      released_at=SYSTIMESTAMP,change_reason='Workflow reassessment: expired or invalid eligibility/coverage'
      WHERE assignment_id=a.assignment_id;
     log_action(p_actor,'RECONCILE_CLOSE',TO_CHAR(a.assignment_id),'Expired or invalid eligibility/coverage; no attendance invented');
    END IF;
   END LOOP;
   IF t.shift_status='CANCELLED' OR t.shift_end<=SYSTIMESTAMP OR t.enabled_flag<>'Y' THEN CONTINUE; END IF;
   SELECT COUNT(*) INTO v_n FROM duty_assignment WHERE shift_id=t.shift_id AND post_id=t.post_id AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
   IF v_n>0 THEN CONTINUE; END IF;
   v_ass:=NULL;
   FOR o IN (SELECT o.officer_id FROM officer_reference o JOIN personnel_source s ON s.source_code=o.source_code
    WHERE SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(s.source_label) LIKE 'SYNTHETIC%' AND fn_p5_officer_eligible(o.officer_id)=1
     AND NOT EXISTS(SELECT 1 FROM duty_assignment a WHERE a.shift_id=t.shift_id AND a.officer_id=o.officer_id)
    ORDER BY (SELECT COUNT(*) FROM duty_assignment hist WHERE hist.officer_id=o.officer_id AND hist.assignment_status IN ('PROPOSED','APPROVED','ACTIVE','COMPLETED')),o.officer_id) LOOP
    BEGIN
     pkg_abanyerondo.auto_assign(t.shift_id,o.officer_id,t.post_id,v_ass);
     log_action(p_actor,'AUTO_PROPOSE',TO_CHAR(v_ass),'Reconciliation proposal; approval and arrival required');
     p_created:=p_created+1; EXIT;
    EXCEPTION WHEN OTHERS THEN
     v_code:=SQLCODE;
     IF v_code NOT IN (-20502,-20503,-20504,-20505,-20506,-20512,-20513,-20541,-1) THEN RAISE; END IF;
     v_ass:=NULL;
    END;
   END LOOP;
   IF v_ass IS NULL THEN p_uncovered:=p_uncovered+1; END IF;
  END LOOP;
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO workflow_reconcile; RAISE;
 END;
 PROCEDURE list_data(p_actor IN VARCHAR2,p_kind IN VARCHAR2,p_rows OUT SYS_REFCURSOR) IS v_actor NUMBER;
 BEGIN
  v_actor:=actor(p_actor,CASE WHEN p_kind IN ('EVENTS','AUDIT','DOCUMENTS') THEN 'Y' ELSE 'N' END);
  CASE p_kind
   WHEN 'POLICY' THEN OPEN p_rows FOR SELECT min_rest_minutes FROM p5_oper_lock WHERE mutex_id=1;
   WHEN 'SOURCES' THEN OPEN p_rows FOR SELECT source_code,last_success_at,max_age_minutes,enabled_flag FROM personnel_source WHERE SUBSTR(source_code,1,10)='P5_ROSTER_' AND UPPER(source_label) LIKE 'SYNTHETIC%' ORDER BY source_code;
   WHEN 'POSTS' THEN OPEN p_rows FOR SELECT post_id,post_label,home_village_id,enabled_flag FROM patrol_post WHERE SUBSTR(post_label,1,19)='SYNTHETIC WORKFLOW ' ORDER BY post_id;
   WHEN 'SHIFTS' THEN OPEN p_rows FOR SELECT shift_id,shift_start,shift_end,shift_status FROM duty_shift WHERE EXISTS(SELECT 1 FROM p5_workflow_audit l WHERE l.action_kind='CREATE_SHIFT' AND l.object_ref=TO_CHAR(duty_shift.shift_id)) ORDER BY shift_start DESC FETCH FIRST 100 ROWS ONLY;
   WHEN 'TARGETS' THEN OPEN p_rows FOR SELECT t.shift_id,t.post_id,p.post_label,s.shift_start,s.shift_end,
    CASE WHEN s.shift_status='CANCELLED' OR s.shift_end<=SYSTIMESTAMP THEN 'CLOSED'
     WHEN p.enabled_flag<>'Y' THEN 'DISABLED'
     WHEN EXISTS(SELECT 1 FROM vw_verified_duty_contacts v JOIN duty_assignment a ON a.assignment_id=v.assignment_id WHERE a.shift_id=t.shift_id AND v.post_id=t.post_id) THEN 'VERIFIED_CONTACT'
     WHEN EXISTS(SELECT 1 FROM duty_assignment a WHERE a.shift_id=t.shift_id AND a.post_id=t.post_id AND a.assignment_status='ACTIVE') THEN 'ACTIVE_NOT_PUBLIC'
     WHEN EXISTS(SELECT 1 FROM duty_assignment a WHERE a.shift_id=t.shift_id AND a.post_id=t.post_id AND a.assignment_status='APPROVED') THEN 'AWAITING_ATTENDANCE'
     WHEN EXISTS(SELECT 1 FROM duty_assignment a WHERE a.shift_id=t.shift_id AND a.post_id=t.post_id AND a.assignment_status='PROPOSED') THEN 'PROPOSED'
     ELSE 'UNCOVERED' END AS coverage_status
    FROM p5_plan_target t JOIN duty_shift s ON s.shift_id=t.shift_id JOIN patrol_post p ON p.post_id=t.post_id ORDER BY s.shift_start DESC,t.post_id FETCH FIRST 200 ROWS ONLY;
   WHEN 'ASSIGNMENTS' THEN OPEN p_rows FOR SELECT a.assignment_id,a.shift_id,a.post_id,o.officer_id,o.public_alias,a.assignment_status,a.change_reason FROM duty_assignment a JOIN p5_plan_target t ON t.shift_id=a.shift_id AND t.post_id=a.post_id JOIN officer_reference o ON o.officer_id=a.officer_id WHERE SUBSTR(o.source_code,1,10)='P5_ROSTER_' ORDER BY a.assignment_id DESC FETCH FIRST 200 ROWS ONLY;
   WHEN 'CONTACTS' THEN OPEN p_rows FOR SELECT c.contact_id,c.post_id,c.display_label,c.approved_flag FROM public_duty_contact c JOIN patrol_post p ON p.post_id=c.post_id WHERE SUBSTR(p.post_label,1,19)='SYNTHETIC WORKFLOW ' AND c.contact_value='NOT-A-REAL-NUMBER' ORDER BY c.contact_id DESC;
   WHEN 'OFFICERS' THEN OPEN p_rows FOR SELECT o.officer_id,o.source_code,o.public_alias,o.eligibility_status,o.roster_present_flag,fn_p5_officer_eligible(o.officer_id) eligible FROM officer_reference o JOIN personnel_source s ON s.source_code=o.source_code WHERE SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(s.source_label) LIKE 'SYNTHETIC%' ORDER BY o.officer_id FETCH FIRST 500 ROWS ONLY;
   WHEN 'DOCUMENTS' THEN OPEN p_rows FOR SELECT source_code,document_id,effective_at,officer_count,absent_count,imported_at FROM personnel_roster_document ORDER BY imported_at DESC FETCH FIRST 200 ROWS ONLY;
   WHEN 'EVENTS' THEN OPEN p_rows FOR SELECT source_code,message_id,external_ref,event_kind,effective_at,state,detail FROM p5_feed_event ORDER BY received_at DESC FETCH FIRST 200 ROWS ONLY;
   WHEN 'AUDIT' THEN OPEN p_rows FOR SELECT actor_login,action_kind,object_ref,detail,recorded_at FROM p5_workflow_audit ORDER BY audit_id DESC FETCH FIRST 200 ROWS ONLY;
   ELSE RAISE_APPLICATION_ERROR(-20861,'Unknown report.');
  END CASE;
 EXCEPTION WHEN OTHERS THEN RAISE;
 END;
END pkg_p5_workflow;
/
SHOW ERRORS PACKAGE BODY pkg_p5_workflow
DECLARE n NUMBER; BEGIN
 SELECT COUNT(*) INTO n FROM user_objects WHERE object_name='PKG_P5_WORKFLOW' AND status='VALID' AND object_type IN ('PACKAGE','PACKAGE BODY');
 IF n<>2 THEN RAISE_APPLICATION_ERROR(-20895,'Workflow API failed compilation; inspect USER_ERRORS.'); END IF;
END;
/
) THEN RAISE_APPLICATION_ERROR(-20861,'Rest minutes must be a whole number.'); END IF;
    v_id:=TO_NUMBER(p_a);
    IF v_id>1440 THEN RAISE_APPLICATION_ERROR(-20861,'Academic rest setting must be 0 to 1440 minutes.'); END IF;
    SELECT COUNT(*) INTO v_n FROM duty_assignment a JOIN duty_shift s ON s.shift_id=a.shift_id WHERE a.assignment_status IN ('PROPOSED','APPROVED','ACTIVE') AND s.shift_end>SYSTIMESTAMP;
    IF v_n>0 THEN RAISE_APPLICATION_ERROR(-20861,'Set rest policy before planning open duties.'); END IF;
    UPDATE p5_oper_lock SET min_rest_minutes=v_id WHERE mutex_id=1;
   WHEN 'POST' THEN
    IF p_a IS NULL OR LENGTH(p_a)>130 OR LENGTH(TRIM(p_a))<3 THEN RAISE_APPLICATION_ERROR(-20861,'Post label required.'); END IF;
    INSERT INTO patrol_post(post_label,home_village_id) VALUES('SYNTHETIC WORKFLOW '||TRIM(p_a),p_b) RETURNING post_id INTO p_result;
   WHEN 'POST_DISABLE' THEN
    v_id:=num(p_a); require_post(v_id);
    UPDATE patrol_post SET enabled_flag='N' WHERE post_id=v_id;
    UPDATE duty_assignment SET assignment_status='CANCELLED',released_at=SYSTIMESTAMP,change_reason='Synthetic post disabled' WHERE post_id=v_id AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
   WHEN 'POST_ENABLE' THEN
    v_id:=num(p_a); require_post(v_id); UPDATE patrol_post SET enabled_flag='Y' WHERE post_id=v_id;
   WHEN 'COVERAGE' THEN
    v_id:=num(p_a); require_post(v_id);
    INSERT INTO post_coverage(post_id,village_id)
    SELECT p.post_id,v.village_id FROM patrol_post p JOIN village pv ON pv.village_id=p.home_village_id
     JOIN cell pc ON pc.cell_id=pv.cell_id JOIN village v ON v.village_id=p_b JOIN cell vc ON vc.cell_id=v.cell_id
     WHERE p.post_id=v_id AND pc.sector_id=vc.sector_id;
    IF SQL%ROWCOUNT<>1 THEN RAISE_APPLICATION_ERROR(-20862,'Coverage must be in the configured sector.'); END IF;
   WHEN 'COVERAGE_REMOVE' THEN
    v_id:=num(p_a); require_post(v_id);
    DELETE FROM post_coverage WHERE post_id=v_id AND village_id=p_b;
    IF SQL%ROWCOUNT<>1 THEN RAISE_APPLICATION_ERROR(-20862,'Coverage not found.'); END IF;
    SELECT COUNT(*) INTO v_n FROM post_coverage WHERE post_id=v_id;
    IF v_n=0 THEN UPDATE duty_assignment SET assignment_status='CANCELLED',released_at=SYSTIMESTAMP,change_reason='All post coverage removed' WHERE post_id=v_id AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE'); END IF;
   WHEN 'SHIFT_CANCEL' THEN
    v_id:=num(p_a);
    UPDATE duty_shift SET shift_status='CANCELLED' WHERE shift_id=v_id AND shift_end>SYSTIMESTAMP AND shift_status<>'CANCELLED'
     AND EXISTS (SELECT 1 FROM p5_workflow_audit l WHERE l.action_kind='CREATE_SHIFT' AND l.object_ref=TO_CHAR(v_id));
    IF SQL%ROWCOUNT<>1 THEN RAISE_APPLICATION_ERROR(-20861,'Open workflow shift required.'); END IF;
    UPDATE duty_assignment SET assignment_status='CANCELLED',released_at=SYSTIMESTAMP,change_reason='Workflow shift cancelled' WHERE shift_id=v_id AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
   WHEN 'TARGET' THEN
    v_id:=num(p_b); v_shift_id:=num(p_a); require_post(v_id);
    SELECT shift_status INTO v_state FROM duty_shift WHERE shift_id=v_shift_id AND shift_end>SYSTIMESTAMP
     AND EXISTS(SELECT 1 FROM p5_workflow_audit l WHERE l.action_kind='CREATE_SHIFT' AND l.object_ref=TO_CHAR(v_shift_id)) FOR UPDATE;
    IF v_state<>'DRAFT' THEN RAISE_APPLICATION_ERROR(-20861,'Set targets before approving the shift.'); END IF;
    SELECT COUNT(*) INTO v_n FROM post_coverage WHERE post_id=v_id;
    IF v_n=0 THEN RAISE_APPLICATION_ERROR(-20862,'Configure village coverage first.'); END IF;
    INSERT INTO p5_plan_target(shift_id,post_id,created_by) VALUES(v_shift_id,v_id,v_actor);
   WHEN 'TARGET_REMOVE' THEN
    v_id:=num(p_b); v_shift_id:=num(p_a); require_post(v_id);
    SELECT shift_status INTO v_state FROM duty_shift WHERE shift_id=v_shift_id AND shift_end>SYSTIMESTAMP FOR UPDATE;
    IF v_state<>'DRAFT' THEN RAISE_APPLICATION_ERROR(-20861,'Only draft targets can be removed.'); END IF;
    SELECT COUNT(*) INTO v_n FROM duty_assignment WHERE shift_id=v_shift_id AND post_id=v_id AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
    IF v_n>0 THEN RAISE_APPLICATION_ERROR(-20861,'Cancel or override the proposal before removing its target.'); END IF;
    DELETE FROM p5_plan_target WHERE shift_id=v_shift_id AND post_id=v_id;
    IF SQL%ROWCOUNT<>1 THEN RAISE_APPLICATION_ERROR(-20861,'Target not found.'); END IF;
   WHEN 'CONTACT' THEN
    v_id:=num(p_a); require_post(v_id);
    IF p_b IS NULL OR LENGTH(p_b)>130 THEN RAISE_APPLICATION_ERROR(-20861,'Synthetic contact label required.'); END IF;
    INSERT INTO public_duty_contact(post_id,display_label,contact_value,channel_type)
     VALUES(v_id,'SYNTHETIC '||p_b,'NOT-A-REAL-NUMBER','SERVICE_PHONE') RETURNING contact_id INTO p_result;
   WHEN 'CONTACT_APPROVE' THEN
    v_id:=num(p_a);
    SELECT post_id INTO v_n FROM public_duty_contact WHERE contact_id=v_id AND contact_value='NOT-A-REAL-NUMBER'; require_post(v_n);
    UPDATE public_duty_contact SET approved_flag='Y',approved_by=v_actor,approved_at=SYSTIMESTAMP WHERE contact_id=v_id;
   WHEN 'CONTACT_EXPIRY' THEN
    v_id:=num(p_a);
    SELECT post_id INTO v_n FROM public_duty_contact WHERE contact_id=v_id AND contact_value='NOT-A-REAL-NUMBER'; require_post(v_n);
    v_expiry:=stamp(p_b);
    UPDATE public_duty_contact SET valid_until=v_expiry WHERE contact_id=v_id;
   WHEN 'CONTACT_REVOKE' THEN
    v_id:=num(p_a);
    SELECT post_id INTO v_n FROM public_duty_contact WHERE contact_id=v_id AND contact_value='NOT-A-REAL-NUMBER'; require_post(v_n);
    UPDATE public_duty_contact SET approved_flag='N',approved_by=v_actor,approved_at=SYSTIMESTAMP WHERE contact_id=v_id;
   ELSE RAISE_APPLICATION_ERROR(-20861,'Unknown configuration action.');
  END CASE;
  log_action(p_actor,p_action,COALESCE(TO_CHAR(p_result),p_a),'Academic workflow configuration');
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO workflow_config; RAISE;
 END;
 PROCEDURE create_shift(p_actor IN VARCHAR2,p_start IN VARCHAR2,p_end IN VARCHAR2,p_result OUT NUMBER) IS
  v_actor NUMBER; v_start TIMESTAMP WITH TIME ZONE; v_end TIMESTAMP WITH TIME ZONE;
 BEGIN
  SAVEPOINT workflow_shift; lock_ops; v_actor:=actor(p_actor); v_start:=stamp(p_start); v_end:=stamp(p_end);
  IF v_end<=v_start OR v_end<=SYSTIMESTAMP THEN RAISE_APPLICATION_ERROR(-20861,'Shift end must be later than start and current time.'); END IF;
  INSERT INTO duty_shift(shift_start,shift_end) VALUES(v_start,v_end) RETURNING shift_id INTO p_result;
  log_action(p_actor,'CREATE_SHIFT',TO_CHAR(p_result),'Explicit operator-defined interval; no automatic publication');
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO workflow_shift; RAISE;
 END;
 PROCEDURE duty_action(p_actor IN VARCHAR2,p_action IN VARCHAR2,p_assignment IN NUMBER,p_value IN VARCHAR2,p_reason IN VARCHAR2,p_result OUT NUMBER) IS
  v_actor NUMBER; v_post NUMBER; v_shift NUMBER; v_state VARCHAR2(20); v_count NUMBER; v_old NUMBER; v_new NUMBER;
 BEGIN
  SAVEPOINT workflow_action; lock_ops; v_actor:=actor(p_actor); p_result:=NULL;
  SELECT a.post_id,a.shift_id,a.assignment_status,a.officer_id INTO v_post,v_shift,v_state,v_old
   FROM duty_assignment a JOIN p5_plan_target t ON t.shift_id=a.shift_id AND t.post_id=a.post_id
   JOIN officer_reference o ON o.officer_id=a.officer_id WHERE a.assignment_id=p_assignment
    AND SUBSTR(o.source_code,1,10)='P5_ROSTER_' FOR UPDATE OF a.assignment_status;
  require_post(v_post);
  CASE p_action
   WHEN 'APPROVE' THEN pkg_abanyerondo.supervisor_approve(p_assignment,v_actor);
   WHEN 'ARRIVAL' THEN pkg_abanyerondo.confirm_arrival(p_assignment,v_actor,p_value);
   WHEN 'RELEASE' THEN pkg_abanyerondo.emergency_release(p_assignment,v_actor,p_reason);
   WHEN 'OVERRIDE' THEN
    IF v_state NOT IN ('PROPOSED','RELEASED','CANCELLED') OR p_reason IS NULL OR LENGTH(TRIM(p_reason))<5 THEN
     RAISE_APPLICATION_ERROR(-20865,'Override proposal or released duty only; confirmed departure must be recorded first.');
    END IF;
    v_new:=num(p_value);
    SELECT COUNT(*) INTO v_count FROM officer_reference o JOIN personnel_source s ON s.source_code=o.source_code
     WHERE o.officer_id=v_new AND o.officer_id<>v_old AND SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(s.source_label) LIKE 'SYNTHETIC%';
    IF v_count<>1 THEN RAISE_APPLICATION_ERROR(-20865,'Select another synthetic roster officer.'); END IF;
    -- Discard only unconfirmed proposal, never undo a confirmed departure.
    IF v_state='PROPOSED' THEN
     UPDATE duty_assignment SET assignment_status='CANCELLED',released_at=SYSTIMESTAMP,change_reason=p_reason WHERE assignment_id=p_assignment;
     INSERT INTO duty_change_log(assignment_id,changed_by,old_status,new_status,change_reason)
      VALUES(p_assignment,v_actor,'PROPOSED','CANCELLED',p_reason);
    END IF;
    pkg_abanyerondo.auto_assign(v_shift,v_new,v_post,p_result);
    UPDATE duty_assignment SET assignment_origin='MANUAL',change_reason=p_reason WHERE assignment_id=p_result;
    INSERT INTO duty_change_log(assignment_id,changed_by,old_status,new_status,change_reason)
     VALUES(p_result,v_actor,'PROPOSED','PROPOSED',p_reason);
   ELSE RAISE_APPLICATION_ERROR(-20861,'Unknown duty action.');
  END CASE;
  log_action(p_actor,p_action,TO_CHAR(p_assignment),COALESCE(p_reason,'Operator action; replacement: '||TO_CHAR(p_result)));
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO workflow_action; RAISE;
 END;
 PROCEDURE import_roster(p_actor IN VARCHAR2,p_payload IN CLOB,p_allow_missing IN CHAR,p_preview IN CHAR,
  p_created OUT NUMBER,p_updated OUT NUMBER,p_absent OUT NUMBER,p_replay OUT CHAR) IS v_actor NUMBER;
 BEGIN
  SAVEPOINT workflow_import; lock_ops; v_actor:=actor(p_actor,'Y');
  IF p_preview IS NULL OR p_preview NOT IN ('Y','N') THEN RAISE_APPLICATION_ERROR(-20861,'Preview flag required.'); END IF;
  pkg_p5_roster.replace_document(p_payload,p_allow_missing,p_created,p_updated,p_absent,p_replay);
  IF p_preview='Y' THEN ROLLBACK TO workflow_import;
  ELSE log_action(p_actor,'ROSTER_IMPORT',NULL,'Created='||p_created||'; updated='||p_updated||'; absent='||p_absent||'; replay='||p_replay); END IF;
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO workflow_import; RAISE;
 END;
 PROCEDURE apply_one(p_source VARCHAR2,p_id VARCHAR2) IS
  v_payload CLOB; v_obj JSON_OBJECT_T; v_ref VARCHAR2(100); v_kind VARCHAR2(25); v_state VARCHAR2(15);
  v_effective TIMESTAMP WITH TIME ZONE; v_occurred TIMESTAMP WITH TIME ZONE;
  v_officer NUMBER; v_prev TIMESTAMP WITH TIME ZONE; v_old_sync TIMESTAMP WITH TIME ZONE;
  v_status VARCHAR2(20); v_village VARCHAR2(100); v_alias VARCHAR2(100); v_present CHAR(1);
  v_source_time TIMESTAMP WITH TIME ZONE; v_snapshot_time TIMESTAMP WITH TIME ZONE; v_max NUMBER; v_event VARCHAR2(100); v_n NUMBER;
 BEGIN
  SELECT payload,external_ref,event_kind,state,effective_at,occurred_at
   INTO v_payload,v_ref,v_kind,v_state,v_effective,v_occurred FROM p5_feed_event
   WHERE source_code=p_source AND message_id=p_id FOR UPDATE;
  IF v_state<>'PENDING' OR v_effective>SYSTIMESTAMP THEN RETURN; END IF;
  SELECT COUNT(*) INTO v_n FROM personnel_source WHERE source_code=p_source AND enabled_flag='Y' AND UPPER(source_label) LIKE 'SYNTHETIC%';
  IF v_n<>1 THEN
   UPDATE p5_feed_event SET state='QUARANTINED',detail='Source disabled before effective time' WHERE source_code=p_source AND message_id=p_id; RETURN;
  END IF;
  SELECT last_success_at,max_age_minutes INTO v_source_time,v_max FROM personnel_source WHERE source_code=p_source FOR UPDATE;
  SELECT MAX(effective_at) INTO v_snapshot_time FROM personnel_roster_document WHERE source_code=p_source;
  IF v_snapshot_time IS NOT NULL AND v_effective<=v_snapshot_time THEN
   UPDATE p5_feed_event SET state='STALE',detail='Superseded by complete authoritative snapshot' WHERE source_code=p_source AND message_id=p_id; RETURN;
  END IF;
  v_obj:=JSON_OBJECT_T.parse(v_payload);
  BEGIN
   SELECT officer_id,last_event_at,last_synced_at,eligibility_status,current_village_id,public_alias,roster_present_flag
    INTO v_officer,v_prev,v_old_sync,v_status,v_village,v_alias,v_present FROM officer_reference
    WHERE source_code=p_source AND external_officer_ref=v_ref FOR UPDATE;
  EXCEPTION WHEN NO_DATA_FOUND THEN v_officer:=NULL;
  END;
  IF v_officer IS NOT NULL AND v_effective<=v_prev THEN
   UPDATE p5_feed_event SET state='STALE',detail='Not newer than current authoritative officer state'
    WHERE source_code=p_source AND message_id=p_id; RETURN;
  END IF;
  IF v_officer IS NULL AND v_kind<>'ENROLLED' THEN
   UPDATE p5_feed_event SET state='QUARANTINED',detail='Unknown officer; require official enrollment or snapshot'
    WHERE source_code=p_source AND message_id=p_id; RETURN;
  END IF;
  IF v_kind='ENROLLED' AND v_officer IS NOT NULL AND v_present='Y' THEN
   UPDATE p5_feed_event SET state='QUARANTINED',detail='Existing roster member requires an explicit status or transfer event' WHERE source_code=p_source AND message_id=p_id; RETURN;
  END IF;
  IF v_kind='ENROLLED' THEN
   v_alias:=str(v_obj,'public_alias'); v_village:=str(v_obj,'village_id'); v_status:='ACTIVE'; v_present:='Y';
  ELSIF v_kind='TRANSFERRED' THEN v_village:=str(v_obj,'village_id');
  ELSIF v_kind='REINSTATED' THEN v_status:='ACTIVE';
  ELSE v_status:=v_kind;
  END IF;
  IF v_officer IS NULL THEN
   INSERT INTO officer_reference(source_code,external_officer_ref,public_alias,current_village_id,eligibility_status,last_event_at,last_synced_at,roster_present_flag)
    VALUES(p_source,v_ref,v_alias,v_village,v_status,v_effective,v_effective,v_present) RETURNING officer_id INTO v_officer;
  ELSE
   -- A status/geography update or freshness lapse never silently reactivates old attendance.
   IF v_kind IN ('TRANSFERRED','SUSPENDED','DISMISSED','ENROLLED','REINSTATED') OR v_source_time IS NULL
      OR v_source_time<SYSTIMESTAMP-NUMTODSINTERVAL(v_max,'MINUTE')
      OR v_old_sync<SYSTIMESTAMP-NUMTODSINTERVAL(v_max,'MINUTE') THEN
    UPDATE duty_assignment SET assignment_status='CANCELLED',released_at=SYSTIMESTAMP,change_reason='Synthetic external event: '||v_kind
     WHERE officer_id=v_officer AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
   END IF;
   UPDATE officer_reference SET eligibility_status=v_status,current_village_id=v_village,public_alias=v_alias,
    roster_present_flag=v_present,last_event_at=v_effective,last_synced_at=v_effective WHERE officer_id=v_officer;
  END IF;
  SELECT 'P5EVT:'||RAWTOHEX(STANDARD_HASH(p_id,'SHA256')) INTO v_event FROM dual;
  INSERT INTO personnel_event(source_code,external_event_id,officer_id,event_kind,effective_at,occurred_at,event_status,new_village_id,event_note)
   VALUES(p_source,v_event,v_officer,v_kind,v_effective,v_occurred,'APPLIED',v_village,'Synthetic signed-adapter event '||p_id);
  UPDATE personnel_source SET last_success_at=CASE WHEN last_success_at IS NULL OR last_success_at<v_effective THEN v_effective ELSE last_success_at END
   WHERE source_code=p_source;
  UPDATE p5_feed_event SET state='APPLIED',detail='Authoritative change applied; coverage reassessed separately' WHERE source_code=p_source AND message_id=p_id;
 END;
 PROCEDURE submit_event(p_actor IN VARCHAR2,p_payload IN CLOB,p_state OUT VARCHAR2) IS
  v_actor NUMBER; v_obj JSON_OBJECT_T; v_source VARCHAR2(50); v_id VARCHAR2(100); v_ref VARCHAR2(100);
  v_kind VARCHAR2(25); v_effective TIMESTAMP WITH TIME ZONE; v_occurred TIMESTAMP WITH TIME ZONE; v_old CLOB;
  v_village VARCHAR2(100); v_alias VARCHAR2(100); v_n NUMBER;
 BEGIN
  SAVEPOINT workflow_event; lock_ops; v_actor:=actor(p_actor,'Y');
  IF p_payload IS NULL OR DBMS_LOB.GETLENGTH(p_payload)>1000000 THEN RAISE_APPLICATION_ERROR(-20864,'Invalid event document size.'); END IF;
  SELECT COUNT(*) INTO v_n FROM dual WHERE p_payload IS JSON (STRICT WITH UNIQUE KEYS);
  IF v_n<>1 THEN RAISE_APPLICATION_ERROR(-20864,'Strict event JSON required.'); END IF;
  v_obj:=JSON_OBJECT_T.parse(p_payload);
  v_source:=str(v_obj,'source_code'); v_id:=str(v_obj,'event_id'); v_ref:=str(v_obj,'external_ref'); v_kind:=str(v_obj,'event_kind');
  v_effective:=stamp(str(v_obj,'effective_at')); v_occurred:=stamp(str(v_obj,'occurred_at'));
  require_source(v_source);
  IF NOT REGEXP_LIKE(v_id,'^[A-Za-z0-9_-]{1,100}$') OR NOT REGEXP_LIKE(v_ref,'^[A-Za-z0-9_-]{1,100}$')
     OR v_kind NOT IN ('ENROLLED','TRANSFERRED','SUSPENDED','DISMISSED','REINSTATED') OR v_occurred>SYSTIMESTAMP
     OR v_effective> SYSTIMESTAMP+NUMTODSINTERVAL(365,'DAY') THEN RAISE_APPLICATION_ERROR(-20864,'Invalid event identity, kind or time.'); END IF;
  IF v_kind IN ('ENROLLED','TRANSFERRED') THEN
   v_village:=str(v_obj,'village_id');
   SELECT COUNT(*) INTO v_n FROM village WHERE village_id=v_village;
   IF v_n<>1 THEN RAISE_APPLICATION_ERROR(-20864,'Unknown authoritative village.'); END IF;
  END IF;
  IF v_kind='ENROLLED' THEN
   v_alias:=str(v_obj,'public_alias');
   IF SUBSTR(v_alias,1,10)<>'SYNTHETIC ' THEN RAISE_APPLICATION_ERROR(-20864,'Synthetic alias required.'); END IF;
  END IF;
  IF v_obj.get_size<>CASE WHEN v_kind='ENROLLED' THEN 8 WHEN v_kind='TRANSFERRED' THEN 7 ELSE 6 END THEN
   RAISE_APPLICATION_ERROR(-20864,'Unexpected event fields.'); END IF;
  BEGIN
   SELECT payload,state INTO v_old,p_state FROM p5_feed_event WHERE source_code=v_source AND message_id=v_id;
   IF DBMS_LOB.COMPARE(v_old,p_payload)<>0 THEN
    p_state:='CONFLICT'; log_action(p_actor,'EVENT_CONFLICT',v_source||':'||v_id,'Conflicting payload rejected; original retained');
   END IF;
   RETURN;
  EXCEPTION WHEN NO_DATA_FOUND THEN NULL; END;
  INSERT INTO p5_feed_event(source_code,message_id,external_ref,event_kind,effective_at,occurred_at,payload,received_by)
   VALUES(v_source,v_id,v_ref,v_kind,v_effective,v_occurred,p_payload,p_actor);
  apply_one(v_source,v_id);
  SELECT state INTO p_state FROM p5_feed_event WHERE source_code=v_source AND message_id=v_id;
  log_action(p_actor,'EVENT_RECEIVED',v_source||':'||v_id,p_state);
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO workflow_event; RAISE;
 END;
 PROCEDURE apply_due(p_actor IN VARCHAR2,p_count OUT NUMBER) IS v_actor NUMBER; BEGIN
  SAVEPOINT workflow_due; lock_ops; v_actor:=actor(p_actor,'Y'); p_count:=0;
  FOR e IN (SELECT source_code,message_id FROM p5_feed_event WHERE state='PENDING' AND effective_at<=SYSTIMESTAMP ORDER BY effective_at,received_at,message_id) LOOP
   SAVEPOINT workflow_due_item;
   BEGIN
    apply_one(e.source_code,e.message_id); p_count:=p_count+1;
   EXCEPTION WHEN OTHERS THEN
    ROLLBACK TO workflow_due_item;
    log_action(p_actor,'EVENT_RETRY',e.source_code||':'||e.message_id,'Unexpected Oracle failure; remains pending, SQLCODE='||SQLCODE);
   END;
  END LOOP;
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO workflow_due; RAISE;
 END;
 PROCEDURE reconcile(p_actor IN VARCHAR2,p_shift IN NUMBER,p_created OUT NUMBER,p_uncovered OUT NUMBER) IS
  v_actor NUMBER; v_n NUMBER; v_ass NUMBER; v_code NUMBER; v_valid NUMBER;
 BEGIN
  SAVEPOINT workflow_reconcile; lock_ops; v_actor:=actor(p_actor); p_created:=0; p_uncovered:=0;
  FOR t IN (SELECT t.shift_id,t.post_id,s.shift_start,s.shift_end,s.shift_status,p.enabled_flag
   FROM p5_plan_target t JOIN duty_shift s ON s.shift_id=t.shift_id JOIN patrol_post p ON p.post_id=t.post_id
   WHERE p_shift IS NULL OR t.shift_id=p_shift ORDER BY s.shift_start,t.shift_id,t.post_id) LOOP
   require_post(t.post_id);
   FOR a IN (SELECT a.assignment_id,a.officer_id,a.assignment_status FROM duty_assignment a
    WHERE a.shift_id=t.shift_id AND a.post_id=t.post_id AND a.assignment_status IN ('PROPOSED','APPROVED','ACTIVE')) LOOP
    v_valid:=0;
    IF t.shift_status<>'CANCELLED' AND t.shift_end>SYSTIMESTAMP AND t.enabled_flag='Y' THEN
     SELECT COUNT(*) INTO v_valid FROM officer_reference o JOIN personnel_source src ON src.source_code=o.source_code
      JOIN village ov ON ov.village_id=o.current_village_id JOIN cell oc ON oc.cell_id=ov.cell_id
      JOIN patrol_post pp ON pp.post_id=t.post_id JOIN village pv ON pv.village_id=pp.home_village_id JOIN cell pc ON pc.cell_id=pv.cell_id
      WHERE o.officer_id=a.officer_id AND SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(src.source_label) LIKE 'SYNTHETIC%'
       AND oc.sector_id=pc.sector_id AND fn_p5_officer_eligible(o.officer_id)=1
       AND EXISTS (SELECT 1 FROM post_coverage cov JOIN village cv ON cv.village_id=cov.village_id JOIN cell cc ON cc.cell_id=cv.cell_id WHERE cov.post_id=t.post_id AND cc.sector_id=pc.sector_id);
    END IF;
    IF v_valid=0 THEN
     UPDATE duty_assignment SET assignment_status=CASE WHEN t.shift_end<=SYSTIMESTAMP AND a.assignment_status='ACTIVE' THEN 'COMPLETED' ELSE 'CANCELLED' END,
      released_at=SYSTIMESTAMP,change_reason='Workflow reassessment: expired or invalid eligibility/coverage'
      WHERE assignment_id=a.assignment_id;
     log_action(p_actor,'RECONCILE_CLOSE',TO_CHAR(a.assignment_id),'Expired or invalid eligibility/coverage; no attendance invented');
    END IF;
   END LOOP;
   IF t.shift_status='CANCELLED' OR t.shift_end<=SYSTIMESTAMP OR t.enabled_flag<>'Y' THEN CONTINUE; END IF;
   SELECT COUNT(*) INTO v_n FROM duty_assignment WHERE shift_id=t.shift_id AND post_id=t.post_id AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
   IF v_n>0 THEN CONTINUE; END IF;
   v_ass:=NULL;
   FOR o IN (SELECT o.officer_id FROM officer_reference o JOIN personnel_source s ON s.source_code=o.source_code
    WHERE SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(s.source_label) LIKE 'SYNTHETIC%' AND fn_p5_officer_eligible(o.officer_id)=1
     AND NOT EXISTS(SELECT 1 FROM duty_assignment a WHERE a.shift_id=t.shift_id AND a.officer_id=o.officer_id)
    ORDER BY o.officer_id) LOOP
    BEGIN
     pkg_abanyerondo.auto_assign(t.shift_id,o.officer_id,t.post_id,v_ass);
     log_action(p_actor,'AUTO_PROPOSE',TO_CHAR(v_ass),'Reconciliation proposal; approval and arrival required');
     p_created:=p_created+1; EXIT;
    EXCEPTION WHEN OTHERS THEN
     v_code:=SQLCODE;
     IF v_code NOT IN (-20502,-20503,-20504,-20505,-20506,-20512,-20513,-20541,-1) THEN RAISE; END IF;
     v_ass:=NULL;
    END;
   END LOOP;
   IF v_ass IS NULL THEN p_uncovered:=p_uncovered+1; END IF;
  END LOOP;
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO workflow_reconcile; RAISE;
 END;
 PROCEDURE list_data(p_actor IN VARCHAR2,p_kind IN VARCHAR2,p_rows OUT SYS_REFCURSOR) IS v_actor NUMBER;
 BEGIN
  v_actor:=actor(p_actor,CASE WHEN p_kind IN ('EVENTS','AUDIT','DOCUMENTS') THEN 'Y' ELSE 'N' END);
  CASE p_kind
   WHEN 'SOURCES' THEN OPEN p_rows FOR SELECT source_code,last_success_at,max_age_minutes,enabled_flag FROM personnel_source WHERE SUBSTR(source_code,1,10)='P5_ROSTER_' AND UPPER(source_label) LIKE 'SYNTHETIC%' ORDER BY source_code;
   WHEN 'POSTS' THEN OPEN p_rows FOR SELECT post_id,post_label,home_village_id,enabled_flag FROM patrol_post WHERE SUBSTR(post_label,1,19)='SYNTHETIC WORKFLOW ' ORDER BY post_id;
   WHEN 'SHIFTS' THEN OPEN p_rows FOR SELECT shift_id,shift_start,shift_end,shift_status FROM duty_shift WHERE EXISTS(SELECT 1 FROM p5_workflow_audit l WHERE l.action_kind='CREATE_SHIFT' AND l.object_ref=TO_CHAR(duty_shift.shift_id)) ORDER BY shift_start DESC FETCH FIRST 100 ROWS ONLY;
   WHEN 'TARGETS' THEN OPEN p_rows FOR SELECT t.shift_id,t.post_id,p.post_label,s.shift_start,s.shift_end,
    CASE WHEN s.shift_status='CANCELLED' OR s.shift_end<=SYSTIMESTAMP THEN 'CLOSED'
     WHEN p.enabled_flag<>'Y' THEN 'DISABLED'
     WHEN EXISTS(SELECT 1 FROM vw_verified_duty_contacts v JOIN duty_assignment a ON a.assignment_id=v.assignment_id WHERE a.shift_id=t.shift_id AND v.post_id=t.post_id) THEN 'VERIFIED_CONTACT'
     WHEN EXISTS(SELECT 1 FROM duty_assignment a WHERE a.shift_id=t.shift_id AND a.post_id=t.post_id AND a.assignment_status='ACTIVE') THEN 'ACTIVE_NOT_PUBLIC'
     WHEN EXISTS(SELECT 1 FROM duty_assignment a WHERE a.shift_id=t.shift_id AND a.post_id=t.post_id AND a.assignment_status='APPROVED') THEN 'AWAITING_ATTENDANCE'
     WHEN EXISTS(SELECT 1 FROM duty_assignment a WHERE a.shift_id=t.shift_id AND a.post_id=t.post_id AND a.assignment_status='PROPOSED') THEN 'PROPOSED'
     ELSE 'UNCOVERED' END AS coverage_status
    FROM p5_plan_target t JOIN duty_shift s ON s.shift_id=t.shift_id JOIN patrol_post p ON p.post_id=t.post_id ORDER BY s.shift_start DESC,t.post_id FETCH FIRST 200 ROWS ONLY;
   WHEN 'ASSIGNMENTS' THEN OPEN p_rows FOR SELECT a.assignment_id,a.shift_id,a.post_id,o.officer_id,o.public_alias,a.assignment_status,a.change_reason FROM duty_assignment a JOIN p5_plan_target t ON t.shift_id=a.shift_id AND t.post_id=a.post_id JOIN officer_reference o ON o.officer_id=a.officer_id WHERE SUBSTR(o.source_code,1,10)='P5_ROSTER_' ORDER BY a.assignment_id DESC FETCH FIRST 200 ROWS ONLY;
   WHEN 'CONTACTS' THEN OPEN p_rows FOR SELECT c.contact_id,c.post_id,c.display_label,c.approved_flag FROM public_duty_contact c JOIN patrol_post p ON p.post_id=c.post_id WHERE SUBSTR(p.post_label,1,19)='SYNTHETIC WORKFLOW ' AND c.contact_value='NOT-A-REAL-NUMBER' ORDER BY c.contact_id DESC;
   WHEN 'OFFICERS' THEN OPEN p_rows FOR SELECT o.officer_id,o.source_code,o.public_alias,o.eligibility_status,o.roster_present_flag,fn_p5_officer_eligible(o.officer_id) eligible FROM officer_reference o JOIN personnel_source s ON s.source_code=o.source_code WHERE SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(s.source_label) LIKE 'SYNTHETIC%' ORDER BY o.officer_id FETCH FIRST 500 ROWS ONLY;
   WHEN 'DOCUMENTS' THEN OPEN p_rows FOR SELECT source_code,document_id,effective_at,officer_count,absent_count,imported_at FROM personnel_roster_document ORDER BY imported_at DESC FETCH FIRST 200 ROWS ONLY;
   WHEN 'EVENTS' THEN OPEN p_rows FOR SELECT source_code,message_id,external_ref,event_kind,effective_at,state,detail FROM p5_feed_event ORDER BY received_at DESC FETCH FIRST 200 ROWS ONLY;
   WHEN 'AUDIT' THEN OPEN p_rows FOR SELECT actor_login,action_kind,object_ref,detail,recorded_at FROM p5_workflow_audit ORDER BY audit_id DESC FETCH FIRST 200 ROWS ONLY;
   ELSE RAISE_APPLICATION_ERROR(-20861,'Unknown report.');
  END CASE;
 EXCEPTION WHEN OTHERS THEN RAISE;
 END;
END pkg_p5_workflow;
/
SHOW ERRORS PACKAGE BODY pkg_p5_workflow
DECLARE n NUMBER; BEGIN
 SELECT COUNT(*) INTO n FROM user_objects WHERE object_name='PKG_P5_WORKFLOW' AND status='VALID' AND object_type IN ('PACKAGE','PACKAGE BODY');
 IF n<>2 THEN RAISE_APPLICATION_ERROR(-20895,'Workflow API failed compilation; inspect USER_ERRORS.'); END IF;
END;
/
