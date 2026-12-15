-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Versioned complete synthetic roster snapshots and safe replacement proposals.
-- No grant to ABANY_WEB. Trusted local owner only. No internal COMMIT.
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
CREATE OR REPLACE PACKAGE pkg_p5_roster AUTHID DEFINER AS
 PROCEDURE replace_document(p_document IN CLOB,p_allow_missing IN CHAR,
  p_created OUT NUMBER,p_updated OUT NUMBER,p_absent OUT NUMBER,p_replay OUT CHAR);
 PROCEDURE propose_replacement(p_old_assignment IN NUMBER,p_supervisor IN NUMBER,
  p_reason IN VARCHAR2,p_new_assignment OUT NUMBER);
END pkg_p5_roster;
/
SHOW ERRORS PACKAGE pkg_p5_roster
CREATE OR REPLACE PACKAGE BODY pkg_p5_roster AS
 c_max_rows CONSTANT PLS_INTEGER:=5000;
 c_max_document_bytes CONSTANT PLS_INTEGER:=5000000;
 c_prefix CONSTANT VARCHAR2(10):='P5_ROSTER_';
 FUNCTION required_string(p_obj JSON_OBJECT_T,p_key VARCHAR2) RETURN VARCHAR2 IS
  v_value JSON_ELEMENT_T;
  v_text VARCHAR2(32767);
 BEGIN
  IF NOT p_obj.has(p_key) THEN RAISE_APPLICATION_ERROR(-20850,'Missing document field: '||p_key); END IF;
  v_value:=p_obj.get(p_key);
  IF v_value IS NULL OR NOT v_value.is_string THEN RAISE_APPLICATION_ERROR(-20850,'Expected string: '||p_key); END IF;
  v_text:=p_obj.get_string(p_key);
  IF v_text IS NULL OR v_text<>TRIM(v_text) THEN RAISE_APPLICATION_ERROR(-20850,'Empty or untrimmed field: '||p_key); END IF;
  RETURN v_text;
 EXCEPTION WHEN OTHERS THEN RAISE;
 END;
 PROCEDURE replace_document(p_document IN CLOB,p_allow_missing IN CHAR,
  p_created OUT NUMBER,p_updated OUT NUMBER,p_absent OUT NUMBER,p_replay OUT CHAR) IS
  v_root JSON_OBJECT_T; v_array JSON_ARRAY_T; v_element JSON_ELEMENT_T; v_row JSON_OBJECT_T;
  v_source personnel_source.source_code%TYPE; v_label personnel_source.source_label%TYPE;
  v_enabled CHAR(1); v_id personnel_roster_document.document_id%TYPE;
  v_effective TIMESTAMP WITH TIME ZONE; v_prev TIMESTAMP WITH TIME ZONE;
  v_mutex NUMBER; v_source_last TIMESTAMP WITH TIME ZONE; v_old_sync TIMESTAMP WITH TIME ZONE;
  v_latest TIMESTAMP WITH TIME ZONE; v_age NUMBER; v_existing CLOB; v_count NUMBER;
  v_ref VARCHAR2(100); v_alias VARCHAR2(100); v_village VARCHAR2(100); v_status VARCHAR2(20);
  v_officer NUMBER; v_old_village VARCHAR2(100); v_old_status VARCHAR2(20); v_old_present CHAR(1);
  v_event VARCHAR2(100); v_kind VARCHAR2(25); v_date VARCHAR2(40); v_valid NUMBER;
  v_row_count PLS_INTEGER;
  TYPE t_row IS RECORD(officer_ref VARCHAR2(100),alias_text VARCHAR2(100),village_key VARCHAR2(100),status_code VARCHAR2(20));
  TYPE t_rows IS TABLE OF t_row INDEX BY PLS_INTEGER;
  TYPE t_seen IS TABLE OF BOOLEAN INDEX BY VARCHAR2(100);
  v_rows t_rows; v_seen t_seen;
 BEGIN
  SAVEPOINT roster_begin;
  SELECT mutex_id INTO v_mutex FROM p5_oper_lock WHERE mutex_id=1 FOR UPDATE;
  p_created:=0; p_updated:=0; p_absent:=0; p_replay:='N';
  IF p_allow_missing IS NULL OR p_allow_missing NOT IN ('Y','N') OR p_document IS NULL
     OR DBMS_LOB.GETLENGTH(p_document)>c_max_document_bytes THEN
    RAISE_APPLICATION_ERROR(-20850,'Invalid roster input or confirmation flag.');
  END IF;
  SELECT COUNT(*) INTO v_valid FROM dual WHERE p_document IS JSON (STRICT WITH UNIQUE KEYS);
  IF v_valid<>1 THEN RAISE_APPLICATION_ERROR(-20850,'Roster must be strict JSON with unique keys.'); END IF;
  v_root:=JSON_OBJECT_T.parse(p_document);
  IF v_root.get_size<>4 THEN RAISE_APPLICATION_ERROR(-20850,'Expected source_code, document_id, effective_at, officers.'); END IF;
  v_source:=required_string(v_root,'source_code'); v_id:=required_string(v_root,'document_id');
  IF SUBSTR(v_source,1,LENGTH(c_prefix))<>c_prefix OR NOT REGEXP_LIKE(v_id,'^[A-Za-z0-9_-]{1,80}$') THEN
   RAISE_APPLICATION_ERROR(-20851,'Only registered synthetic roster sources and safe document IDs allowed.');
  END IF;
  SELECT source_label,enabled_flag,max_age_minutes,last_success_at INTO v_label,v_enabled,v_age,v_source_last
   FROM personnel_source WHERE source_code=v_source FOR UPDATE;
  IF v_enabled<>'Y' OR UPPER(v_label) NOT LIKE 'SYNTHETIC%' THEN
   RAISE_APPLICATION_ERROR(-20851,'Roster source must be enabled and labeled SYNTHETIC.');
  END IF;
  BEGIN
   SELECT payload INTO v_existing FROM personnel_roster_document WHERE source_code=v_source AND document_id=v_id;
   IF DBMS_LOB.COMPARE(v_existing,p_document)<>0 THEN RAISE_APPLICATION_ERROR(-20852,'Document ID already used with different content.'); END IF;
   p_replay:='Y'; RETURN; -- exact replay never renews freshness
  EXCEPTION WHEN NO_DATA_FOUND THEN NULL;
  END;
  v_date:=required_string(v_root,'effective_at');
  IF NOT REGEXP_LIKE(v_date,'^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}[+-][0-9]{2}:[0-9]{2}$') THEN
   RAISE_APPLICATION_ERROR(-20853,'Use ISO timestamp with explicit offset, no fractional seconds.');
  END IF;
  v_effective:=TO_TIMESTAMP_TZ(v_date,'YYYY-MM-DD"T"HH24:MI:SSTZH:TZM');
  SELECT MAX(effective_at) INTO v_prev FROM personnel_roster_document WHERE source_code=v_source;
  SELECT MAX(last_event_at) INTO v_latest FROM officer_reference WHERE source_code=v_source;
  IF v_effective>SYSTIMESTAMP OR v_effective<SYSTIMESTAMP-NUMTODSINTERVAL(v_age,'MINUTE')
     OR (v_prev IS NOT NULL AND v_effective<=v_prev) OR (v_latest IS NOT NULL AND v_effective<=v_latest) THEN
   RAISE_APPLICATION_ERROR(-20853,'Roster is future, stale, or older than current authoritative state.');
  END IF;
  v_element:=v_root.get('officers');
  IF v_element IS NULL OR NOT v_element.is_array THEN RAISE_APPLICATION_ERROR(-20850,'officers must be an array.'); END IF;
  v_array:=TREAT(v_element AS JSON_ARRAY_T);
  IF v_array.get_size>c_max_rows OR (v_array.get_size=0 AND p_allow_missing<>'Y') THEN
   RAISE_APPLICATION_ERROR(-20854,'Oversized roster or unconfirmed empty roster.');
  END IF;
  FOR i IN 0..v_array.get_size-1 LOOP
   v_element:=v_array.get(i);
   IF v_element IS NULL OR NOT v_element.is_object THEN RAISE_APPLICATION_ERROR(-20850,'Officer row must be an object.'); END IF;
   v_row:=TREAT(v_element AS JSON_OBJECT_T);
   IF v_row.get_size<>4 THEN RAISE_APPLICATION_ERROR(-20850,'Officer row requires four specified fields.'); END IF;
   v_ref:=required_string(v_row,'external_ref'); v_alias:=required_string(v_row,'public_alias');
   v_village:=required_string(v_row,'village_id'); v_status:=required_string(v_row,'status');
   IF NOT REGEXP_LIKE(v_ref,'^[A-Za-z0-9_-]{1,100}$') OR SUBSTR(v_alias,1,10)<>'SYNTHETIC '
      OR v_status NOT IN ('ACTIVE','SUSPENDED','DISMISSED') OR v_seen.EXISTS(v_ref) THEN
    RAISE_APPLICATION_ERROR(-20855,'Invalid or duplicate synthetic officer row.');
   END IF;
   SELECT COUNT(*) INTO v_count FROM village WHERE village_id=v_village;
   IF v_count<>1 THEN RAISE_APPLICATION_ERROR(-20855,'Unknown authoritative village ID.'); END IF;
   v_seen(v_ref):=TRUE;
   v_rows(i+1).officer_ref:=v_ref; v_rows(i+1).alias_text:=v_alias;
   v_rows(i+1).village_key:=v_village; v_rows(i+1).status_code:=v_status;
  END LOOP;
  FOR o IN (SELECT external_officer_ref FROM officer_reference WHERE source_code=v_source AND roster_present_flag='Y') LOOP
   IF NOT v_seen.EXISTS(o.external_officer_ref) THEN p_absent:=p_absent+1; END IF;
  END LOOP;
  IF v_array.get_size=0 AND p_absent=0 THEN RAISE_APPLICATION_ERROR(-20854,'Empty replacement requires an existing current roster.'); END IF;
  IF p_absent>0 AND p_allow_missing<>'Y' THEN
   RAISE_APPLICATION_ERROR(-20856,'Replacement omits current officers; explicit missing-record confirmation required.');
  END IF;
  FOR i IN 1..v_rows.COUNT LOOP
   v_ref:=v_rows(i).officer_ref; v_alias:=v_rows(i).alias_text; v_village:=v_rows(i).village_key; v_status:=v_rows(i).status_code;
   v_kind:=NULL;
   BEGIN
    SELECT officer_id,current_village_id,eligibility_status,roster_present_flag,last_synced_at
     INTO v_officer,v_old_village,v_old_status,v_old_present,v_old_sync FROM officer_reference
     WHERE source_code=v_source AND external_officer_ref=v_ref FOR UPDATE;
    IF v_old_village<>v_village OR v_old_status<>v_status OR v_old_present<>'Y' THEN
     UPDATE duty_assignment SET assignment_status='CANCELLED',released_at=SYSTIMESTAMP,
      change_reason='Authoritative roster replacement: '||v_id
      WHERE officer_id=v_officer AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
     v_kind:=CASE WHEN v_status<>'ACTIVE' THEN v_status WHEN v_old_village<>v_village THEN 'TRANSFERRED' ELSE 'REINSTATED' END;
    END IF;
    IF v_source_last IS NULL OR v_source_last<SYSTIMESTAMP-NUMTODSINTERVAL(v_age,'MINUTE')
       OR v_old_sync<SYSTIMESTAMP-NUMTODSINTERVAL(v_age,'MINUTE') THEN
     UPDATE duty_assignment SET assignment_status='CANCELLED',released_at=SYSTIMESTAMP,
      change_reason='Roster restored after freshness lapse: '||v_id
      WHERE officer_id=v_officer AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
    END IF;
    UPDATE officer_reference SET public_alias=v_alias,current_village_id=v_village,eligibility_status=v_status,
     roster_present_flag='Y',last_event_at=v_effective,last_synced_at=v_effective WHERE officer_id=v_officer;
    p_updated:=p_updated+1;
   EXCEPTION WHEN NO_DATA_FOUND THEN
    INSERT INTO officer_reference(source_code,external_officer_ref,public_alias,current_village_id,eligibility_status,
      last_event_at,last_synced_at,roster_present_flag)
    VALUES(v_source,v_ref,v_alias,v_village,v_status,v_effective,v_effective,'Y') RETURNING officer_id INTO v_officer;
    v_kind:=CASE WHEN v_status='ACTIVE' THEN 'ENROLLED' ELSE v_status END;
    p_created:=p_created+1;
   END;
   IF v_kind IS NOT NULL THEN
     SELECT 'ROSTER:'||RAWTOHEX(STANDARD_HASH(v_id||':'||v_ref,'SHA256')) INTO v_event FROM dual;
     INSERT INTO personnel_event(source_code,external_event_id,officer_id,event_kind,effective_at,occurred_at,new_village_id,event_note)
    VALUES(v_source,v_event,v_officer,v_kind,v_effective,v_effective,v_village,'SYNTHETIC snapshot '||v_id||'; full state in document ledger');
   END IF;
  END LOOP;
  FOR o IN (SELECT officer_id,external_officer_ref FROM officer_reference WHERE source_code=v_source AND roster_present_flag='Y' FOR UPDATE) LOOP
   IF NOT v_seen.EXISTS(o.external_officer_ref) THEN
    UPDATE officer_reference SET roster_present_flag='N',last_event_at=v_effective,last_synced_at=v_effective WHERE officer_id=o.officer_id;
    UPDATE duty_assignment SET assignment_status='CANCELLED',released_at=SYSTIMESTAMP,
     change_reason='Missing from authoritative roster: '||v_id
     WHERE officer_id=o.officer_id AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
   END IF;
  END LOOP;
  v_row_count:=v_rows.COUNT;
  INSERT INTO personnel_roster_document(source_code,document_id,effective_at,officer_count,absent_count,imported_by,payload)
   VALUES(v_source,v_id,v_effective,v_row_count,p_absent,SYS_CONTEXT('USERENV','SESSION_USER'),p_document);
  -- A newer complete snapshot supersedes pending events at or before its watermark.
  UPDATE p5_feed_event SET state='STALE',detail='Superseded by newer complete authoritative snapshot'
   WHERE source_code=v_source AND state='PENDING' AND effective_at<=v_effective;
  UPDATE officer_reference o SET pending_effective_at=(SELECT MIN(e.effective_at) FROM p5_feed_event e
   WHERE e.source_code=o.source_code AND e.external_ref=o.external_officer_ref AND e.state='PENDING') WHERE o.source_code=v_source;
  UPDATE personnel_source SET last_success_at=v_effective WHERE source_code=v_source;
 EXCEPTION WHEN OTHERS THEN
  ROLLBACK TO roster_begin;
  IF SQLCODE=-1403 THEN RAISE_APPLICATION_ERROR(-20851,'Registered roster source not found.'); END IF;
  IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
  RAISE_APPLICATION_ERROR(-20857,'Roster rejected; all changes rolled back.',TRUE);
 END;
 PROCEDURE propose_replacement(p_old_assignment IN NUMBER,p_supervisor IN NUMBER,
  p_reason IN VARCHAR2,p_new_assignment OUT NUMBER) IS
  v_mutex NUMBER; v_count NUMBER; v_shift NUMBER; v_post NUMBER; v_old NUMBER; v_state VARCHAR2(20);
  v_end TIMESTAMP WITH TIME ZONE;
 BEGIN
  SAVEPOINT replacement_begin;
  SELECT mutex_id INTO v_mutex FROM p5_oper_lock WHERE mutex_id=1 FOR UPDATE;
  p_new_assignment:=NULL;
  SELECT COUNT(*) INTO v_count FROM authority_user WHERE user_id=p_supervisor AND active_flag='Y' AND user_role IN ('ADMIN','SUPERVISOR');
  IF v_count<>1 OR p_reason IS NULL OR LENGTH(TRIM(p_reason))<5 THEN
   RAISE_APPLICATION_ERROR(-20858,'Authorized supervisor and reason required.');
  END IF;
  SELECT a.shift_id,a.post_id,a.officer_id,a.assignment_status,s.shift_end
   INTO v_shift,v_post,v_old,v_state,v_end FROM duty_assignment a JOIN duty_shift s ON s.shift_id=a.shift_id
   WHERE a.assignment_id=p_old_assignment FOR UPDATE OF a.assignment_status;
  IF v_state NOT IN ('RELEASED','CANCELLED') THEN RAISE_APPLICATION_ERROR(-20859,'Record real release/absence before proposing replacement.'); END IF;
  IF v_end<=SYSTIMESTAMP THEN RETURN; END IF;
  SELECT COUNT(*) INTO v_count FROM duty_assignment WHERE shift_id=v_shift AND post_id=v_post AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
  IF v_count>0 THEN RETURN; END IF;
  FOR o IN (SELECT o.officer_id FROM officer_reference o WHERE o.officer_id<>v_old
     AND o.roster_present_flag='Y' AND o.eligibility_status='ACTIVE'
     AND NOT EXISTS (SELECT 1 FROM duty_assignment a WHERE a.shift_id=v_shift AND a.officer_id=o.officer_id)
     ORDER BY o.officer_id) LOOP
   BEGIN
    pkg_abanyerondo.auto_assign(v_shift,o.officer_id,v_post,p_new_assignment);
    UPDATE duty_assignment SET assignment_origin='MANUAL',change_reason=p_reason WHERE assignment_id=p_new_assignment;
    INSERT INTO duty_change_log(assignment_id,changed_by,old_status,new_status,change_reason)
     VALUES(p_new_assignment,p_supervisor,'PROPOSED','PROPOSED',p_reason);
    RETURN;
   EXCEPTION WHEN OTHERS THEN
    IF SQLCODE NOT IN (-20502,-20503,-20504,-20505,-20506,-20512,-20513,-20541,-1) THEN RAISE; END IF;
    p_new_assignment:=NULL;
   END;
  END LOOP;
  -- NULL means uncovered; released officer stays hidden. New approval and attendance required.
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO replacement_begin; RAISE;
 END;
END pkg_p5_roster;
/
SHOW ERRORS PACKAGE BODY pkg_p5_roster
DECLARE n NUMBER; BEGIN
 SELECT COUNT(*) INTO n FROM user_objects WHERE object_name='PKG_P5_ROSTER' AND status='VALID' AND object_type IN ('PACKAGE','PACKAGE BODY');
 IF n<>2 THEN RAISE_APPLICATION_ERROR(-20895,'Roster package failed compilation. Inspect USER_ERRORS.'); END IF;
END;
/
