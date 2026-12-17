-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
-- Multiple scheduled officers per automatic cell post. Existing assignments and attendance are preserved.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE n NUMBER; BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN RAISE_APPLICATION_ERROR(-20895,'Wrong PDB or schema'); END IF;
 SELECT COUNT(*) INTO n FROM user_objects WHERE object_name IN ('PKG_ABANYERONDO','PKG_ABANY_OPERATOR') AND object_type='PACKAGE BODY' AND status='VALID';
 IF n<>2 THEN RAISE_APPLICATION_ERROR(-20895,'Existing packages must be valid'); END IF;
END;
/
CREATE OR REPLACE PACKAGE BODY pkg_abanyerondo AS
 PROCEDURE lock_operations IS v_id NUMBER; BEGIN
  SELECT mutex_id INTO v_id FROM p5_oper_lock WHERE mutex_id=1 FOR UPDATE;
 END;
 PROCEDURE require_supervisor(p_user_id IN NUMBER) IS
   v_count NUMBER;
 BEGIN
   SELECT COUNT(*) INTO v_count FROM authority_user
   WHERE user_id=p_user_id AND active_flag='Y'
     AND user_role IN ('SUPERVISOR','ADMIN')
      AND NOT (user_role='ADMIN' AND (login_name LIKE 'P5_WORKFLOW_%' OR SYS_CONTEXT('USERENV','SESSION_USER')='ABANY_AUTH_ADMIN'));
   IF v_count<>1 THEN
     RAISE_APPLICATION_ERROR(-20501,'Active authorized supervisor required.');
   END IF;
 END;

 PROCEDURE require_eligible(p_officer IN NUMBER,p_post IN NUMBER) IS
   v_state VARCHAR2(20);
   v_enabled CHAR(1);
   v_post_enabled CHAR(1);
   v_sync TIMESTAMP WITH TIME ZONE;
   v_last TIMESTAMP WITH TIME ZONE;
   v_max NUMBER;
   v_home_sector VARCHAR2(200);
   v_post_sector VARCHAR2(200);
   v_count NUMBER;
   v_present CHAR(1);
   v_effective TIMESTAMP WITH TIME ZONE;
   v_pending TIMESTAMP WITH TIME ZONE;
   v_hold TIMESTAMP WITH TIME ZONE;
 BEGIN
   SELECT o.eligibility_status, s.enabled_flag, post.enabled_flag,
          o.last_synced_at, s.last_success_at, s.max_age_minutes,
          home_cell.sector_id,post_cell.sector_id,o.roster_present_flag,o.last_event_at,o.pending_effective_at,o.reported_unavailable_at
    INTO v_state,v_enabled,v_post_enabled,v_sync,v_last,v_max,
         v_home_sector,v_post_sector,v_present,v_effective,v_pending,v_hold
    FROM officer_reference o JOIN personnel_source s ON s.source_code=o.source_code
    JOIN patrol_post post ON post.post_id=p_post
    JOIN village home_v ON home_v.village_id=o.current_village_id
    JOIN cell home_cell ON home_cell.cell_id=home_v.cell_id
    JOIN village post_v ON post_v.village_id=post.home_village_id
    JOIN cell post_cell ON post_cell.cell_id=post_v.cell_id
    WHERE o.officer_id=p_officer;
   IF v_state<>'ACTIVE' OR v_enabled<>'Y' OR v_post_enabled<>'Y' OR v_present<>'Y'
      OR v_hold IS NOT NULL OR v_effective>SYSTIMESTAMP OR (v_pending IS NOT NULL AND v_pending<=SYSTIMESTAMP) THEN
     RAISE_APPLICATION_ERROR(-20502,'Officer/source/post not eligible.');
   END IF;
   IF v_last IS NULL OR v_last>SYSTIMESTAMP OR v_sync>SYSTIMESTAMP OR v_last<SYSTIMESTAMP-NUMTODSINTERVAL(v_max,'MINUTE')
      OR v_sync<SYSTIMESTAMP-NUMTODSINTERVAL(v_max,'MINUTE') THEN
     RAISE_APPLICATION_ERROR(-20503,'Stale upstream personnel data.');
   END IF;
   IF v_home_sector<>v_post_sector THEN
     RAISE_APPLICATION_ERROR(-20504,'Cannot assign an officer outside source-authorized sector.');
   END IF;
   SELECT COUNT(*) INTO v_count FROM post_coverage cov JOIN village cv ON cv.village_id=cov.village_id
     JOIN cell cc ON cc.cell_id=cv.cell_id WHERE cov.post_id=p_post AND cc.sector_id=v_post_sector;
   IF v_count=0 THEN RAISE_APPLICATION_ERROR(-20505,'Post has no configured coverage.'); END IF;
 EXCEPTION
   WHEN NO_DATA_FOUND THEN
     RAISE_APPLICATION_ERROR(-20506,'Officer, source or post not found.');
 END;

 PROCEDURE save_home(p_client_key IN VARCHAR2,p_village_id IN VARCHAR2) IS
   v_count NUMBER;
 BEGIN
   IF p_client_key IS NULL THEN RAISE_APPLICATION_ERROR(-20510,'Client key required.'); END IF;
   SELECT COUNT(*) INTO v_count FROM village WHERE village_id=p_village_id;
   IF v_count=0 THEN RAISE_APPLICATION_ERROR(-20511,'Unknown home village.'); END IF;
   MERGE INTO citizen_location_pref pref
   USING (SELECT p_client_key AS client_key FROM dual) incoming
   ON (pref.client_key=incoming.client_key)
   WHEN MATCHED THEN UPDATE SET saved_village_id=p_village_id,updated_at=SYSTIMESTAMP
   WHEN NOT MATCHED THEN INSERT(client_key,saved_village_id)
                      VALUES(p_client_key,p_village_id);
 END;

 PROCEDURE get_home(p_client_key IN VARCHAR2,p_village_id OUT VARCHAR2) IS
 BEGIN
   SELECT saved_village_id INTO p_village_id FROM citizen_location_pref
    WHERE client_key=p_client_key;
 EXCEPTION WHEN NO_DATA_FOUND THEN p_village_id:=NULL;
 END;

 PROCEDURE auto_assign(p_shift_id IN NUMBER,p_officer_id IN NUMBER,
                       p_post_id IN NUMBER,p_assignment_id OUT NUMBER) IS
   v_start TIMESTAMP WITH TIME ZONE;
   v_end TIMESTAMP WITH TIME ZONE;
   v_status VARCHAR2(15);
   v_state VARCHAR2(20);
   v_count NUMBER;
   v_post_lock NUMBER;
   v_same NUMBER;
   v_auto NUMBER;
   v_rest NUMBER;
 BEGIN
   lock_operations;
   SELECT min_rest_minutes INTO v_rest FROM p5_oper_lock WHERE mutex_id=1;
   -- Per-officer lock serializes scheduling operations for that person.
   SELECT eligibility_status INTO v_state FROM officer_reference
    WHERE officer_id=p_officer_id FOR UPDATE;
   require_eligible(p_officer_id,p_post_id);
   SELECT shift_start,shift_end,shift_status INTO v_start,v_end,v_status
     FROM duty_shift WHERE shift_id=p_shift_id FOR UPDATE;
   IF v_status='CANCELLED' OR v_end<=SYSTIMESTAMP THEN
     RAISE_APPLICATION_ERROR(-20512,'Shift cancelled or already ended.');
   END IF;
   -- Open plans reserve their interval. Confirmed work survives every terminal status.
   -- Missing or inconsistent departure evidence conservatively reserves the scheduled end.
   SELECT COUNT(*) INTO v_count FROM duty_assignment a JOIN duty_shift sh
    ON sh.shift_id=a.shift_id
    LEFT JOIN duty_attendance att ON att.assignment_id=a.assignment_id AND att.attendance_status='PRESENT'
    WHERE a.officer_id=p_officer_id AND (
     (a.assignment_status IN ('PROPOSED','APPROVED','ACTIVE') AND sh.shift_status<>'CANCELLED'
      AND sh.shift_start<v_end+NUMTODSINTERVAL(v_rest,'MINUTE')
      AND sh.shift_end>v_start-NUMTODSINTERVAL(v_rest,'MINUTE'))
     OR (att.assignment_id IS NOT NULL
      AND COALESCE(a.activated_at,att.confirmed_at)<v_end+NUMTODSINTERVAL(v_rest,'MINUTE')
      AND CASE WHEN a.released_at>=COALESCE(a.activated_at,att.confirmed_at)
          THEN LEAST(a.released_at,sh.shift_end) ELSE sh.shift_end END
          >v_start-NUMTODSINTERVAL(v_rest,'MINUTE'))
     OR (sh.auto_day IS NOT NULL AND a.approved_at IS NOT NULL
      AND sh.shift_start<=COALESCE(a.released_at,SYSTIMESTAMP)
      AND sh.shift_start<v_end+NUMTODSINTERVAL(v_rest,'MINUTE')
      AND sh.shift_end>v_start-NUMTODSINTERVAL(v_rest,'MINUTE')));
   IF v_count>0 THEN
     RAISE_APPLICATION_ERROR(-20513,'Overlapping assignment: officer already scheduled.');
   END IF;
   -- Consecutive automatic 12-hour duties must use different officers.
   SELECT COUNT(*) INTO v_count FROM duty_assignment a
    JOIN duty_shift prior_shift ON prior_shift.shift_id=a.shift_id
    JOIN duty_shift target_shift ON target_shift.shift_id=p_shift_id
    WHERE a.officer_id=p_officer_id AND prior_shift.auto_day IS NOT NULL
     AND target_shift.auto_day IS NOT NULL AND a.approved_at IS NOT NULL
     AND (a.assignment_status IN ('PROPOSED','APPROVED','ACTIVE')
       OR prior_shift.shift_start<=COALESCE(a.released_at,SYSTIMESTAMP))
     AND (prior_shift.shift_end=v_start OR prior_shift.shift_start=v_end);
   IF v_count>0 THEN RAISE_APPLICATION_ERROR(-20513,'Adjacent automatic duties require a different officer.'); END IF;
   SELECT post_id INTO v_post_lock FROM patrol_post WHERE post_id=p_post_id FOR UPDATE;
   SELECT COUNT(*) INTO v_count FROM duty_assignment a JOIN duty_shift sh ON sh.shift_id=a.shift_id
    WHERE a.post_id=p_post_id AND a.assignment_status IN ('PROPOSED','APPROVED','ACTIVE')
     AND sh.shift_status<>'CANCELLED' AND sh.shift_start<v_end AND sh.shift_end>v_start;
   IF v_count>0 THEN
    SELECT COUNT(*) INTO v_auto FROM duty_shift WHERE shift_id=p_shift_id AND auto_day IS NOT NULL;
    SELECT COUNT(*) INTO v_same FROM duty_assignment WHERE shift_id=p_shift_id AND post_id=p_post_id AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
    IF v_auto=0 OR v_count<>v_same OR v_same>=2 THEN
     RAISE_APPLICATION_ERROR(-20541,'Post already has its permitted live assignments or an overlapping shift.');
    END IF;
   END IF;
   INSERT INTO duty_assignment(shift_id,officer_id,post_id,assignment_origin)
   VALUES(p_shift_id,p_officer_id,p_post_id,'AUTO')
   RETURNING assignment_id INTO p_assignment_id;
 END;


 PROCEDURE generate_duty_plan(p_shift_id IN NUMBER,
                              p_created_count OUT NUMBER,p_uncovered_posts OUT NUMBER) IS
   v_shift_status VARCHAR2(15);
   v_start TIMESTAMP WITH TIME ZONE;
   v_end TIMESTAMP WITH TIME ZONE;
   v_existing NUMBER;
   v_assignment NUMBER;
   v_matched BOOLEAN;
 BEGIN
   lock_operations;
   p_created_count:=0;
   p_uncovered_posts:=0;
   -- Lock shift to prevent concurrent automatic planning on same shift.
   SELECT shift_status,shift_start,shift_end
     INTO v_shift_status,v_start,v_end FROM duty_shift
     WHERE shift_id=p_shift_id FOR UPDATE;
   IF v_shift_status<>'DRAFT' OR v_end<=SYSTIMESTAMP THEN
     RAISE_APPLICATION_ERROR(-20540,'Automatic generator requires an active DRAFT shift.');
   END IF;

   -- Academic baseline: one proposed eligible officer for each enabled post
   -- that has a village coverage mapping. This is NOT an optimized rostering
   -- algorithm; fairness/rest-period policy requires later business decisions.
   FOR post_row IN (
     SELECT p.post_id,p.home_village_id
     FROM patrol_post p WHERE p.enabled_flag='Y'
      AND EXISTS (SELECT 1 FROM post_coverage pc WHERE pc.post_id=p.post_id)
     ORDER BY p.post_id
   ) LOOP
     SELECT COUNT(*) INTO v_existing FROM duty_assignment a
      WHERE a.shift_id=p_shift_id AND a.post_id=post_row.post_id
       AND a.assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
     IF v_existing>0 THEN CONTINUE; END IF;
     v_matched:=FALSE;
     FOR candidate IN (
       SELECT o.officer_id FROM officer_reference o
       JOIN personnel_source src ON src.source_code=o.source_code
       JOIN village ov ON ov.village_id=o.current_village_id
       JOIN cell oc ON oc.cell_id=ov.cell_id
       JOIN village pv ON pv.village_id=post_row.home_village_id
       JOIN cell pc ON pc.cell_id=pv.cell_id
       WHERE o.eligibility_status='ACTIVE' AND o.roster_present_flag='Y'
        AND (o.pending_effective_at IS NULL OR o.pending_effective_at>SYSTIMESTAMP)
        AND o.last_event_at<=SYSTIMESTAMP AND o.last_synced_at<=SYSTIMESTAMP
        AND src.last_success_at<=SYSTIMESTAMP
        AND src.enabled_flag='Y'
        AND src.last_success_at>=SYSTIMESTAMP-NUMTODSINTERVAL(src.max_age_minutes,'MINUTE')
        AND o.last_synced_at>=SYSTIMESTAMP-NUMTODSINTERVAL(src.max_age_minutes,'MINUTE')
        AND oc.sector_id=pc.sector_id
       ORDER BY o.officer_id
     ) LOOP
       BEGIN
         auto_assign(p_shift_id,candidate.officer_id,post_row.post_id,v_assignment);
         p_created_count:=p_created_count+1;
         v_matched:=TRUE;
         EXIT;
       EXCEPTION
         WHEN OTHERS THEN
           IF SQLCODE NOT IN (-20502,-20503,-20504,-20505,-20513,-20541,-1) THEN RAISE; END IF;
       END;
     END LOOP;
     IF NOT v_matched THEN p_uncovered_posts:=p_uncovered_posts+1; END IF;
   END LOOP;
 END;

 PROCEDURE supervisor_approve(p_assignment_id IN NUMBER,p_supervisor_id IN NUMBER) IS
   v_shift NUMBER; v_officer NUMBER; v_post NUMBER; v_state VARCHAR2(20);
 BEGIN
   lock_operations;
   require_supervisor(p_supervisor_id);
   SELECT shift_id,officer_id,post_id,assignment_status
   INTO v_shift,v_officer,v_post,v_state
   FROM duty_assignment WHERE assignment_id=p_assignment_id FOR UPDATE;
   IF v_state<>'PROPOSED' THEN
     RAISE_APPLICATION_ERROR(-20514,'Only PROPOSED assignments can be approved.');
   END IF;
   require_eligible(v_officer,v_post);
   UPDATE duty_shift SET shift_status='APPROVED'
    WHERE shift_id=v_shift AND shift_status IN ('DRAFT','APPROVED') AND shift_end>SYSTIMESTAMP;
   IF SQL%ROWCOUNT=0 THEN RAISE_APPLICATION_ERROR(-20515,'Shift is cancelled.'); END IF;
   UPDATE duty_assignment SET assignment_status='APPROVED',
       approved_by=p_supervisor_id,approved_at=SYSTIMESTAMP
    WHERE assignment_id=p_assignment_id;
   INSERT INTO duty_change_log(assignment_id,changed_by,old_status,new_status,change_reason)
    VALUES(p_assignment_id,p_supervisor_id,'PROPOSED','APPROVED','Supervisor reviewed plan.');
 END;

 PROCEDURE confirm_arrival(p_assignment_id IN NUMBER,p_supervisor_id IN NUMBER,
                           p_present IN CHAR) IS
   v_state VARCHAR2(20);v_officer NUMBER;v_post NUMBER;
   v_start TIMESTAMP WITH TIME ZONE;v_end TIMESTAMP WITH TIME ZONE;
   v_shift_state VARCHAR2(15);
   v_new_state VARCHAR2(20);
 BEGIN
   lock_operations;
   require_supervisor(p_supervisor_id);
   IF p_present NOT IN ('Y','N') OR p_present IS NULL THEN
     RAISE_APPLICATION_ERROR(-20516,'Attendance must be Y or N.');
   END IF;
   SELECT a.assignment_status,a.officer_id,a.post_id,
          sh.shift_start,sh.shift_end,sh.shift_status
   INTO v_state,v_officer,v_post,v_start,v_end,v_shift_state
   FROM duty_assignment a JOIN duty_shift sh ON sh.shift_id=a.shift_id
   WHERE a.assignment_id=p_assignment_id AND sh.auto_day IS NULL FOR UPDATE OF a.assignment_status;
   IF v_state<>'APPROVED' OR v_shift_state<>'APPROVED'
      OR SYSTIMESTAMP<v_start OR SYSTIMESTAMP>=v_end THEN
     RAISE_APPLICATION_ERROR(-20517,'Duty must be approved and currently within shift hours.');
   END IF;
   IF p_present='Y' THEN require_eligible(v_officer,v_post); END IF;
   INSERT INTO duty_attendance(assignment_id,supervisor_id,attendance_status)
     VALUES(p_assignment_id,p_supervisor_id,
           CASE WHEN p_present='Y' THEN 'PRESENT' ELSE 'ABSENT' END);
   v_new_state:=CASE WHEN p_present='Y' THEN 'ACTIVE' ELSE 'RELEASED' END;
   UPDATE duty_assignment SET assignment_status=v_new_state,
         activated_at=CASE WHEN p_present='Y' THEN SYSTIMESTAMP END,
         released_at=CASE WHEN p_present='N' THEN SYSTIMESTAMP END
   WHERE assignment_id=p_assignment_id;
   INSERT INTO duty_change_log(assignment_id,changed_by,old_status,new_status,change_reason)
    VALUES(p_assignment_id,p_supervisor_id,'APPROVED',v_new_state,'Supervisor recorded attendance.');
 END;

 PROCEDURE emergency_release(p_assignment_id IN NUMBER,p_supervisor_id IN NUMBER,
                             p_reason IN VARCHAR2) IS
   v_state VARCHAR2(20);
 BEGIN
   lock_operations;
   require_supervisor(p_supervisor_id);
   IF LENGTH(TRIM(p_reason))<5 OR p_reason IS NULL THEN
     RAISE_APPLICATION_ERROR(-20518,'Emergency release requires a meaningful reason.');
   END IF;
   SELECT assignment_status INTO v_state FROM duty_assignment
   WHERE assignment_id=p_assignment_id FOR UPDATE;
   IF v_state NOT IN ('ACTIVE','APPROVED') THEN
     RAISE_APPLICATION_ERROR(-20519,'Only approved or active duty may be released.');
   END IF;
   UPDATE duty_assignment SET assignment_status='RELEASED',
     released_at=SYSTIMESTAMP,change_reason=p_reason
    WHERE assignment_id=p_assignment_id;
   INSERT INTO duty_change_log(assignment_id,changed_by,old_status,new_status,change_reason)
    VALUES(p_assignment_id,p_supervisor_id,v_state,'RELEASED',p_reason);
 END;

 PROCEDURE manual_replacement(p_old_assignment_id IN NUMBER,
                              p_new_officer_id IN NUMBER,p_supervisor_id IN NUMBER,
                              p_reason IN VARCHAR2,p_new_assignment_id OUT NUMBER) IS
   v_shift NUMBER;v_post NUMBER;
 BEGIN
   lock_operations;
   SAVEPOINT before_manual_replacement;
   require_supervisor(p_supervisor_id);
   SELECT shift_id,post_id INTO v_shift,v_post FROM duty_assignment
    WHERE assignment_id=p_old_assignment_id;
   emergency_release(p_old_assignment_id,p_supervisor_id,p_reason);
   auto_assign(v_shift,p_new_officer_id,v_post,p_new_assignment_id);
   UPDATE duty_assignment SET assignment_origin='MANUAL',change_reason=p_reason
     WHERE assignment_id=p_new_assignment_id;
   supervisor_approve(p_new_assignment_id,p_supervisor_id);
   -- New replacement remains UNAVAILABLE until supervisor confirms arrival.
 EXCEPTION WHEN OTHERS THEN
   -- Do not leave the old officer silently released if a replacement fails.
   ROLLBACK TO before_manual_replacement;
   RAISE;
 END;

 PROCEDURE apply_personnel_event(p_source_code IN VARCHAR2,
   p_external_event_id IN VARCHAR2,p_officer_id IN NUMBER,
   p_event_kind IN VARCHAR2,p_effective_at IN TIMESTAMP WITH TIME ZONE,
   p_occurred_at IN TIMESTAMP WITH TIME ZONE,
   p_new_village_id IN VARCHAR2 DEFAULT NULL) IS
   v_previous TIMESTAMP WITH TIME ZONE;
   v_source VARCHAR2(50);
   v_status VARCHAR2(20);
   v_existing NUMBER;
   v_village_count NUMBER;
   v_source_enabled CHAR(1);
   v_same NUMBER;
 BEGIN
   lock_operations;
   SAVEPOINT p5_event_begin;
   IF p_external_event_id IS NULL OR p_effective_at IS NULL OR p_occurred_at IS NULL THEN
     RAISE_APPLICATION_ERROR(-20520,'External event identifiers and timestamps required.');
   END IF;
   IF p_source_code IS NULL OR p_event_kind IS NULL OR p_event_kind NOT IN ('ENROLLED','TRANSFERRED','SUSPENDED','DISMISSED','REINSTATED')
      OR p_effective_at>SYSTIMESTAMP OR p_occurred_at>SYSTIMESTAMP THEN
     RAISE_APPLICATION_ERROR(-20524,'Invalid or future-effective event; submit when effective.');
   END IF;
   IF SUBSTR(p_source_code,1,10)='P5_ROSTER_' THEN
     RAISE_APPLICATION_ERROR(-20525,'Document-managed source requires a newer complete roster.');
   END IF;
   SELECT enabled_flag INTO v_source_enabled FROM personnel_source WHERE source_code=p_source_code FOR UPDATE;
   IF v_source_enabled<>'Y' THEN RAISE_APPLICATION_ERROR(-20526,'Personnel source disabled.'); END IF;
   SELECT source_code,last_event_at INTO v_source,v_previous
   FROM officer_reference WHERE officer_id=p_officer_id FOR UPDATE;
   IF v_source<>p_source_code THEN
     RAISE_APPLICATION_ERROR(-20521,'Event source does not match officer source.');
   END IF;
   SELECT COUNT(*) INTO v_existing FROM personnel_event
     WHERE source_code=p_source_code AND external_event_id=p_external_event_id;
   IF v_existing>0 THEN
     SELECT COUNT(*) INTO v_same FROM personnel_event WHERE source_code=p_source_code AND external_event_id=p_external_event_id
       AND officer_id=p_officer_id AND event_kind=p_event_kind AND effective_at=p_effective_at AND occurred_at=p_occurred_at
       AND DECODE(new_village_id,p_new_village_id,1,0)=1;
     IF v_same<>1 THEN RAISE_APPLICATION_ERROR(-20527,'Conflicting payload for existing external event ID.'); END IF;
     RETURN;
   END IF;
   IF p_event_kind='TRANSFERRED' THEN
     SELECT COUNT(*) INTO v_village_count FROM village WHERE village_id=p_new_village_id;
     IF v_village_count=0 THEN RAISE_APPLICATION_ERROR(-20522,'Transfer requires valid source village.'); END IF;
   END IF;
   v_status:=CASE WHEN p_effective_at<=v_previous THEN 'STALE' ELSE 'APPLIED' END;
   INSERT INTO personnel_event(source_code,external_event_id,officer_id,event_kind,
     effective_at,occurred_at,event_status,new_village_id)
   VALUES(p_source_code,p_external_event_id,p_officer_id,p_event_kind,
     p_effective_at,p_occurred_at,v_status,p_new_village_id);
   IF v_status='STALE' THEN RETURN; END IF;
   IF p_event_kind IN ('SUSPENDED','DISMISSED') THEN
     UPDATE officer_reference SET eligibility_status=p_event_kind,
       last_event_at=p_effective_at,last_synced_at=SYSTIMESTAMP
     WHERE officer_id=p_officer_id;
   ELSIF p_event_kind='TRANSFERRED' THEN
     UPDATE officer_reference SET current_village_id=p_new_village_id,
       last_event_at=p_effective_at,last_synced_at=SYSTIMESTAMP
     WHERE officer_id=p_officer_id;
   ELSIF p_event_kind IN ('ENROLLED','REINSTATED') THEN
     UPDATE officer_reference SET eligibility_status='ACTIVE',
       last_event_at=p_effective_at,last_synced_at=SYSTIMESTAMP
     WHERE officer_id=p_officer_id;
   ELSE
     RAISE_APPLICATION_ERROR(-20523,'Unrecognized external event kind.');
   END IF;
   UPDATE personnel_source SET last_success_at=SYSTIMESTAMP WHERE source_code=p_source_code;
   -- Official eligibility/area changes immediately cancel current and future
   -- assignments. Personnel decision came from EXTERNAL system, not this app.
   IF p_event_kind IN ('SUSPENDED','DISMISSED','TRANSFERRED') THEN
     UPDATE duty_assignment SET assignment_status='CANCELLED', released_at=SYSTIMESTAMP,
       change_reason='Authoritative upstream personnel change: '||p_event_kind
     WHERE officer_id=p_officer_id
       AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
   END IF;
 EXCEPTION WHEN OTHERS THEN ROLLBACK TO p5_event_begin; RAISE;
 END;

 PROCEDURE search_contacts(p_search_level IN VARCHAR2,p_search_key IN VARCHAR2,
                           p_client_key IN VARCHAR2,p_results OUT SYS_REFCURSOR,
                           p_result_count OUT NUMBER,p_fallback OUT CHAR,p_demo_aliases IN CHAR DEFAULT 'N') IS
   v_level VARCHAR2(15):=UPPER(TRIM(p_search_level));
   v_exists NUMBER;
 BEGIN
   IF v_level NOT IN ('VILLAGE','CELL','SECTOR','DISTRICT') OR v_level IS NULL
      OR p_search_key IS NULL THEN
     RAISE_APPLICATION_ERROR(-20530,'Choose village, cell, sector or district.');
   END IF;
   IF v_level='VILLAGE' THEN
     SELECT COUNT(*) INTO v_exists FROM village WHERE village_id=p_search_key;
   ELSIF v_level='CELL' THEN
     SELECT COUNT(*) INTO v_exists FROM cell WHERE cell_id=p_search_key;
   ELSIF v_level='SECTOR' THEN
     SELECT COUNT(*) INTO v_exists FROM sector WHERE sector_id=p_search_key;
   ELSE
     SELECT COUNT(*) INTO v_exists FROM district WHERE district_id=p_search_key;
   END IF;
   IF v_exists=0 THEN RAISE_APPLICATION_ERROR(-20531,'Unknown search location.'); END IF;

   -- One statement-consistent snapshot for results, count and audit; session-private.
   DELETE FROM p5_search_result;
   INSERT INTO p5_search_result(post_id,post_label,contact_id,contact_label,contact_value,channel_type,last_verified_at,demo_officer_aliases,earliest_shift_end,known_valid_until)
     SELECT post_id,MAX(post_label),contact_id,MAX(display_label),MAX(contact_value),MAX(channel_type),MAX(last_verified_at),
            LISTAGG(DISTINCT demo_public_alias, ', ' ON OVERFLOW TRUNCATE '...' WITHOUT COUNT) WITHIN GROUP (ORDER BY demo_public_alias),
            MIN(shift_end),MIN(known_valid_until)
     FROM vw_verified_duty_contacts
     WHERE (v_level='VILLAGE' AND coverage_village_id=p_search_key)
        OR (v_level='CELL' AND cell_id=p_search_key)
        OR (v_level='SECTOR' AND sector_id=p_search_key)
        OR (v_level='DISTRICT' AND district_id=p_search_key)
     GROUP BY post_id,contact_id;
   p_result_count:=SQL%ROWCOUNT;
   p_fallback:=CASE WHEN p_result_count=0 THEN 'Y' ELSE 'N' END;
   INSERT INTO contact_lookup_audit(client_key,search_level,search_key,result_count,fallback_used)
   VALUES(p_client_key,v_level,p_search_key,p_result_count,p_fallback);
   IF p_demo_aliases='V' THEN
     OPEN p_results FOR SELECT post_id,post_label,contact_id,contact_label,contact_value,channel_type,last_verified_at,demo_officer_aliases,earliest_shift_end,
      TO_CHAR(SYS_EXTRACT_UTC(known_valid_until),'YYYY-MM-DD"T"HH24:MI:SS.FF3"Z"') AS valid_until_utc
      FROM p5_search_result ORDER BY post_label,contact_label;
   ELSIF p_demo_aliases='Y' THEN
     OPEN p_results FOR SELECT post_id,post_label,contact_id,contact_label,contact_value,channel_type,last_verified_at,demo_officer_aliases,earliest_shift_end
      FROM p5_search_result ORDER BY post_label,contact_label;
   ELSE
     OPEN p_results FOR SELECT post_id,post_label,contact_id,contact_label,contact_value,channel_type,last_verified_at
      FROM p5_search_result ORDER BY post_label,contact_label;
   END IF;
   -- Important: searching NEVER updates citizen_location_pref. Explicit
   -- save_home is the sole method for changing home location.
   -- When p_fallback='Y', UI should show approved emergency service 112.
 END;
END pkg_abanyerondo;
/
CREATE OR REPLACE PACKAGE pkg_abany_operator AUTHID DEFINER AS
 PROCEDURE setup(p_morning NUMBER,p_evening NUMBER,p_end NUMBER,p_posts OUT NUMBER);
 PROCEDURE sync_coverage(p_posts OUT NUMBER);
 PROCEDURE run_schedule(p_created OUT NUMBER,p_pending OUT NUMBER,p_uncovered OUT NUMBER);
 PROCEDURE report_availability(p_officer NUMBER,p_unavailable CHAR,p_reason VARCHAR2);
 PROCEDURE find_staff(p_cell VARCHAR2,p_query VARCHAR2,p_offset NUMBER,p_rows OUT SYS_REFCURSOR,p_total OUT NUMBER,p_mode VARCHAR2 DEFAULT 'CURRENT');
 PROCEDURE summary(p_rows OUT SYS_REFCURSOR);
 PROCEDURE verify_practice_renewal(p_payload CLOB);
END pkg_abany_operator;
/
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
  v_assignment NUMBER; v_code NUMBER; v_filled NUMBER; v_mid TIMESTAMP WITH TIME ZONE;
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
    AND (SELECT COUNT(*) FROM duty_assignment da WHERE da.shift_id=t.shift_id AND da.post_id=t.post_id AND da.assignment_status IN ('APPROVED','ACTIVE','PROPOSED'))<2
   ORDER BY CASE WHEN sh.shift_start<=v_now AND (t.last_attempt_at IS NULL OR EXISTS(
     SELECT 1 FROM duty_assignment old_da WHERE old_da.shift_id=t.shift_id AND old_da.post_id=t.post_id AND old_da.released_at>t.last_attempt_at)) THEN 0
     WHEN t.last_attempt_at IS NULL THEN 1 ELSE 2 END,t.last_attempt_at NULLS FIRST,sh.shift_start,t.post_id
   FETCH FIRST 100 ROWS ONLY) LOOP
   SELECT COUNT(*) INTO v_filled FROM duty_assignment WHERE shift_id=t.shift_id AND post_id=t.post_id AND assignment_status IN ('APPROVED','ACTIVE','PROPOSED');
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
    v_assignment:=NULL;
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
     p_created:=p_created+1; v_filled:=v_filled+1;
     IF v_filled>=2 THEN EXIT; END IF;
    END IF;
   END LOOP;
   UPDATE p5_plan_target SET last_attempt_at=SYSTIMESTAMP WHERE shift_id=t.shift_id AND post_id=t.post_id;
  END LOOP;
  SELECT COUNT(*) INTO p_pending FROM p5_plan_target t JOIN duty_shift sh ON sh.shift_id=t.shift_id JOIN patrol_post p ON p.post_id=t.post_id
   WHERE sh.auto_day IS NOT NULL AND sh.shift_status='APPROVED' AND sh.shift_end>v_now AND p.enabled_flag='Y' AND t.last_attempt_at IS NULL;
  SELECT COUNT(*) INTO p_uncovered FROM p5_plan_target t JOIN duty_shift sh ON sh.shift_id=t.shift_id JOIN patrol_post p ON p.post_id=t.post_id
   WHERE sh.auto_day IS NOT NULL AND sh.shift_status='APPROVED' AND sh.shift_start<=v_now AND sh.shift_end>v_now AND p.enabled_flag='Y'
    AND (SELECT COUNT(*) FROM duty_assignment da WHERE da.shift_id=t.shift_id AND da.post_id=t.post_id AND da.assignment_status='APPROVED')<2;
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
 PROCEDURE find_staff(p_cell VARCHAR2,p_query VARCHAR2,p_offset NUMBER,p_rows OUT SYS_REFCURSOR,p_total OUT NUMBER,p_mode VARCHAR2 DEFAULT 'CURRENT') IS
  v_actor NUMBER; n NUMBER; v_query VARCHAR2(100);
 BEGIN
  v_actor:=operator_id;
  IF p_mode IS NULL OR p_mode NOT IN ('CURRENT','HELD') THEN RAISE_APPLICATION_ERROR(-20871,'Invalid staff view.'); END IF;
  IF p_offset IS NULL OR p_offset<0 OR p_offset<>TRUNC(p_offset) OR p_offset>100000 OR LENGTH(p_query)>100 THEN RAISE_APPLICATION_ERROR(-20871,'Invalid staff search.'); END IF;
  v_query:=UPPER(TRIM(p_query));
  SELECT COUNT(*) INTO n FROM cell WHERE cell_id=p_cell;
  IF n<>1 THEN RAISE_APPLICATION_ERROR(-20871,'Choose a cell first.'); END IF;
  SELECT COUNT(*) INTO p_total FROM officer_reference o JOIN village v ON v.village_id=o.current_village_id JOIN personnel_source src ON src.source_code=o.source_code
   WHERE v.cell_id=p_cell AND SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(src.source_label) LIKE 'SYNTHETIC%'
    AND ((p_mode='HELD' AND o.reported_unavailable_at IS NOT NULL) OR
         (p_mode='CURRENT' AND EXISTS (SELECT 1 FROM duty_assignment da
           JOIN duty_shift sh ON sh.shift_id=da.shift_id JOIN patrol_post pp ON pp.post_id=da.post_id
           WHERE da.officer_id=o.officer_id AND pp.auto_cell_id=p_cell AND pp.enabled_flag='Y'
            AND sh.auto_day IS NOT NULL AND sh.shift_status='APPROVED' AND da.assignment_status='APPROVED'
            AND da.released_at IS NULL AND sh.shift_start<=SYSTIMESTAMP AND sh.shift_end>SYSTIMESTAMP AND fn_p5_officer_eligible(o.officer_id)=1)))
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
    AND ((p_mode='HELD' AND o.reported_unavailable_at IS NOT NULL) OR
         (p_mode='CURRENT' AND EXISTS (SELECT 1 FROM duty_assignment da
           JOIN duty_shift sh ON sh.shift_id=da.shift_id JOIN patrol_post pp ON pp.post_id=da.post_id
           WHERE da.officer_id=o.officer_id AND pp.auto_cell_id=p_cell AND pp.enabled_flag='Y'
            AND sh.auto_day IS NOT NULL AND sh.shift_status='APPROVED' AND da.assignment_status='APPROVED'
            AND da.released_at IS NULL AND sh.shift_start<=SYSTIMESTAMP AND sh.shift_end>SYSTIMESTAMP AND fn_p5_officer_eligible(o.officer_id)=1)))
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
DECLARE n NUMBER; BEGIN
 SELECT COUNT(*) INTO n FROM user_objects WHERE object_name IN ('PKG_ABANYERONDO','PKG_ABANY_OPERATOR') AND object_type IN ('PACKAGE','PACKAGE BODY') AND status='VALID';
 IF n<>4 THEN RAISE_APPLICATION_ERROR(-20895,'Package compilation failed; inspect USER_ERRORS'); END IF;
END;
/

-- Requeue understaffed current and future targets for the two-officer policy.
DECLARE n NUMBER; BEGIN
 SELECT mutex_id INTO n FROM p5_oper_lock WHERE mutex_id=1 FOR UPDATE;
 UPDATE p5_plan_target t SET last_attempt_at=NULL
 WHERE EXISTS (SELECT 1 FROM duty_shift s WHERE s.shift_id=t.shift_id
   AND s.auto_day IS NOT NULL AND s.shift_status='APPROVED' AND s.shift_end>SYSTIMESTAMP)
 AND (SELECT COUNT(*) FROM duty_assignment a WHERE a.shift_id=t.shift_id AND a.post_id=t.post_id
   AND a.assignment_status IN ('APPROVED','ACTIVE','PROPOSED'))<2;
 INSERT INTO p5_workflow_audit(actor_login,action_kind,detail)
 VALUES('P5_WORKFLOW_ADMIN','STAFFING_POLICY','Automatic posts now target two eligible officers per shift; no attendance asserted.');
 COMMIT;
END;
/
