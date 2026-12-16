-- 09_operational_api.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase IV: Hybrid scheduling + approved citizen contact search, Oracle 21c.
-- Run as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- This is an academic API. Real deployments MUST authenticate personnel feeds
-- and bind supervisor identity to an authenticated, least-privileged session.
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

CREATE OR REPLACE PACKAGE pkg_abanyerondo AS
 PROCEDURE save_home(p_client_key IN VARCHAR2, p_village_id IN VARCHAR2);
 PROCEDURE get_home(p_client_key IN VARCHAR2, p_village_id OUT VARCHAR2);
 -- Generate one proposed officer per active covered post (simple academic baseline).
 -- Supervisor must approve and separately confirm attendance before public visibility.
 PROCEDURE generate_duty_plan(p_shift_id IN NUMBER,
                              p_created_count OUT NUMBER,p_uncovered_posts OUT NUMBER);
 PROCEDURE auto_assign(p_shift_id IN NUMBER, p_officer_id IN NUMBER,
                       p_post_id IN NUMBER, p_assignment_id OUT NUMBER);
 PROCEDURE supervisor_approve(p_assignment_id IN NUMBER, p_supervisor_id IN NUMBER);
 PROCEDURE confirm_arrival(p_assignment_id IN NUMBER, p_supervisor_id IN NUMBER,
                           p_present IN CHAR);
 PROCEDURE emergency_release(p_assignment_id IN NUMBER, p_supervisor_id IN NUMBER,
                             p_reason IN VARCHAR2);
 PROCEDURE manual_replacement(p_old_assignment_id IN NUMBER,
                              p_new_officer_id IN NUMBER,p_supervisor_id IN NUMBER,
                              p_reason IN VARCHAR2,p_new_assignment_id OUT NUMBER);

 PROCEDURE apply_personnel_event(p_source_code IN VARCHAR2, p_external_event_id IN VARCHAR2,
                                 p_officer_id IN NUMBER, p_event_kind IN VARCHAR2,
                                 p_effective_at IN TIMESTAMP WITH TIME ZONE,
                                 p_occurred_at IN TIMESTAMP WITH TIME ZONE,
                                 p_new_village_id IN VARCHAR2 DEFAULT NULL);
 PROCEDURE search_contacts(p_search_level IN VARCHAR2, p_search_key IN VARCHAR2,
                           p_client_key IN VARCHAR2, p_results OUT SYS_REFCURSOR,
                           p_result_count OUT NUMBER, p_fallback OUT CHAR,
                           p_demo_aliases IN CHAR DEFAULT 'N');
END pkg_abanyerondo;
/
SHOW ERRORS PACKAGE pkg_abanyerondo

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
   IF v_count>0 THEN RAISE_APPLICATION_ERROR(-20541,'Post already has a live assignment in an overlapping shift.'); END IF;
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
SHOW ERRORS PACKAGE BODY pkg_abanyerondo
SELECT object_name,object_type,status FROM user_objects
WHERE object_name IN ('PKG_ABANYERONDO','VW_VERIFIED_DUTY_CONTACTS')
ORDER BY object_type,object_name;

-- SQL*Plus treats compilation errors as warnings; fail closed explicitly.
DECLARE n NUMBER; BEGIN
 SELECT COUNT(*) INTO n FROM user_errors WHERE name='PKG_ABANYERONDO';
 IF n<>0 THEN RAISE_APPLICATION_ERROR(-20599,'PKG_ABANYERONDO compilation failed; inspect USER_ERRORS'); END IF;
END;
/
