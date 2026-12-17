-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
-- Read-only acceptance against the populated project PDB.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON SIZE UNLIMITED
DECLARE
 v_now TIMESTAMP WITH TIME ZONE:=SYSTIMESTAMP;
 v_day DATE; v_mid TIMESTAMP WITH TIME ZONE;
 v_start TIMESTAMP WITH TIME ZONE; v_end TIMESTAMP WITH TIME ZONE;
 n NUMBER; v_shift NUMBER; v_posts NUMBER; v_expected NUMBER:=0;
 PROCEDURE require_count(p_actual NUMBER,p_expected NUMBER,p_label VARCHAR2) IS
 BEGIN
  IF p_actual IS NULL OR p_actual<>p_expected THEN
   RAISE_APPLICATION_ERROR(-20879,p_label||': expected '||p_expected||', got '||NVL(TO_CHAR(p_actual),'NULL'));
  END IF;
 END;
BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN
  RAISE_APPLICATION_ERROR(-20895,'Wrong PDB or schema.');
 END IF;
 SELECT COUNT(*) INTO n FROM p5_oper_lock WHERE mutex_id=1 AND operator_enabled='Y'
  AND morning_start_min=360 AND evening_start_min=1080 AND evening_end_min=1800;
 require_count(n,1,'Kigali overnight policy');
 SELECT TRUNC(CAST(v_now AT TIME ZONE 'Africa/Kigali' AS DATE)-6/24) INTO v_day FROM dual;
 SELECT COUNT(*) INTO v_posts FROM patrol_post WHERE auto_cell_id IS NOT NULL AND enabled_flag='Y';
 require_count(v_posts,2142,'Enabled duty locations');
 FOR d IN 0..1 LOOP
  v_mid:=FROM_TZ(CAST(v_day+d AS TIMESTAMP),'Africa/Kigali');
  FOR slot IN 1..2 LOOP
   v_start:=v_mid+NUMTODSINTERVAL(CASE WHEN slot=1 THEN 360 ELSE 1080 END,'MINUTE');
   v_end:=v_mid+NUMTODSINTERVAL(CASE WHEN slot=1 THEN 1080 ELSE 1800 END,'MINUTE');
   IF v_end>v_now THEN
    v_expected:=v_expected+1;
    SELECT COUNT(*),MIN(shift_id) INTO n,v_shift FROM duty_shift
     WHERE auto_day IS NOT NULL AND shift_status='APPROVED' AND shift_start=v_start AND shift_end=v_end
      AND (auto_slot=slot OR (auto_slot=3 AND slot=2 AND shift_start<=v_now));
    require_count(n,1,'Required shift '||TO_CHAR(v_start AT TIME ZONE 'Africa/Kigali','YYYY-MM-DD HH24:MI'));
    SELECT COUNT(*) INTO n FROM p5_plan_target WHERE shift_id=v_shift;
    require_count(n,v_posts,'Shift targets');
    SELECT COUNT(DISTINCT a.post_id) INTO n FROM duty_assignment a JOIN patrol_post p ON p.post_id=a.post_id
     WHERE a.shift_id=v_shift AND a.assignment_status='APPROVED' AND p.enabled_flag='Y' AND p.auto_cell_id IS NOT NULL;
    require_count(n,v_posts,'Approved covered locations');
    SELECT COUNT(*) INTO n FROM duty_assignment a WHERE a.shift_id=v_shift
     AND a.assignment_status IN ('PROPOSED','APPROVED','ACTIVE');
    require_count(n,2*v_posts,'Live assignment count');
    SELECT COUNT(*) INTO n FROM (SELECT p.post_id,COUNT(DISTINCT a.officer_id) staff_count FROM patrol_post p
     LEFT JOIN duty_assignment a ON a.post_id=p.post_id AND a.shift_id=v_shift AND a.assignment_status='APPROVED' AND a.released_at IS NULL
     WHERE p.auto_cell_id IS NOT NULL AND p.enabled_flag='Y' GROUP BY p.post_id HAVING COUNT(DISTINCT a.officer_id)<>2);
    require_count(n,0,'Posts without two distinct scheduled officers');
    SELECT COUNT(*) INTO n FROM duty_assignment a JOIN officer_reference o ON o.officer_id=a.officer_id
     JOIN personnel_source s ON s.source_code=o.source_code
     JOIN patrol_post p ON p.post_id=a.post_id JOIN village v ON v.village_id=o.current_village_id
     WHERE a.shift_id=v_shift AND a.assignment_status='APPROVED' AND
      (NVL(o.eligibility_status,'?')<>'ACTIVE' OR NVL(o.roster_present_flag,'?')<>'Y' OR o.reported_unavailable_at IS NOT NULL
       OR o.pending_effective_at<=v_now OR o.last_event_at IS NULL OR o.last_event_at>v_now OR o.last_synced_at IS NULL OR o.last_synced_at>v_now
       OR NVL(s.enabled_flag,'?')<>'Y' OR s.max_age_minutes IS NULL OR s.last_success_at IS NULL OR s.last_success_at>v_now
       OR s.last_success_at<v_now-NUMTODSINTERVAL(s.max_age_minutes,'MINUTE')
       OR o.last_synced_at<v_now-NUMTODSINTERVAL(s.max_age_minutes,'MINUTE')
       OR v.cell_id<>p.auto_cell_id);
    require_count(n,0,'Ineligible or wrong-cell assignments');
   END IF;
  END LOOP;
 END LOOP;
 IF v_expected<3 THEN RAISE_APPLICATION_ERROR(-20879,'Incomplete expected horizon'); END IF;
 SELECT COUNT(*) INTO n FROM duty_shift a JOIN duty_shift b ON a.shift_id<b.shift_id
  AND a.shift_start<b.shift_end AND b.shift_start<a.shift_end
  WHERE a.auto_day IS NOT NULL AND b.auto_day IS NOT NULL
   AND a.shift_status='APPROVED' AND b.shift_status='APPROVED' AND a.shift_end>v_now AND b.shift_end>v_now;
 require_count(n,0,'Overlapping automatic shifts');
 SELECT COUNT(*) INTO n FROM duty_assignment a JOIN duty_shift s ON s.shift_id=a.shift_id
  JOIN duty_assignment b ON b.officer_id=a.officer_id AND b.assignment_id>a.assignment_id
  JOIN duty_shift t ON t.shift_id=b.shift_id
  WHERE a.assignment_status IN ('PROPOSED','APPROVED','ACTIVE') AND b.assignment_status IN ('PROPOSED','APPROVED','ACTIVE')
   AND s.shift_status<>'CANCELLED' AND t.shift_status<>'CANCELLED'
   AND (s.auto_day IS NOT NULL OR t.auto_day IS NOT NULL)
   AND ((s.shift_start<t.shift_end AND t.shift_start<s.shift_end)
     OR (s.auto_day IS NOT NULL AND t.auto_day IS NOT NULL AND (s.shift_end=t.shift_start OR t.shift_end=s.shift_start)));
 require_count(n,0,'Overlapping or adjacent same-officer duties');
 SELECT COUNT(*) INTO n FROM duty_attendance a JOIN duty_assignment d ON d.assignment_id=a.assignment_id
  JOIN duty_shift s ON s.shift_id=d.shift_id WHERE s.auto_day IS NOT NULL;
 require_count(n,0,'Automatic attendance');
 DBMS_OUTPUT.PUT_LINE('PASS: '||v_expected||' required shifts; '||v_posts||' locations each; eligibility, overlap and attendance checks.');
END;
/