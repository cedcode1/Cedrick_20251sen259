-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
-- Archived definitions only. Restore on the project PDB for historical tests.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
CREATE OR REPLACE EDITIONABLE PROCEDURE "CEDRICK_ADMIN"."PR_P5_CONFIRM_ATTENDANCE" (
 p_assignment_id IN duty_assignment.assignment_id%TYPE,
 p_supervisor_id IN authority_user.user_id%TYPE,
 p_present IN CHAR,
 p_new_status OUT duty_assignment.assignment_status%TYPE
) AUTHID DEFINER IS
BEGIN
 SAVEPOINT p5_attendance_work;
 pkg_abanyerondo.confirm_arrival(p_assignment_id,p_supervisor_id,p_present);
 SELECT assignment_status INTO p_new_status FROM duty_assignment
  WHERE assignment_id=p_assignment_id;
EXCEPTION
 WHEN OTHERS THEN
  ROLLBACK TO p5_attendance_work;
  IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
  RAISE_APPLICATION_ERROR(-20842,'Attendance could not be confirmed; no partial update retained.',TRUE);
END pr_p5_confirm_attendance;
/

CREATE OR REPLACE EDITIONABLE PROCEDURE "CEDRICK_ADMIN"."PR_P5_ENROLL_ONE" (
 p_source_code IN personnel_source.source_code%TYPE,
 p_external_ref IN officer_reference.external_officer_ref%TYPE,
 p_alias IN OUT officer_reference.public_alias%TYPE,
 p_village_id IN village.village_id%TYPE,
 p_external_event_id IN personnel_event.external_event_id%TYPE,
 p_effective_at IN TIMESTAMP WITH TIME ZONE,
 p_officer_id OUT officer_reference.officer_id%TYPE
) AUTHID DEFINER IS
 v_rows pkg_p5_personnel_intake.t_input_rows;
 v_created PLS_INTEGER;
 v_skipped PLS_INTEGER;
 v_normalized officer_reference.public_alias%TYPE;
BEGIN
 SAVEPOINT p5_single_enroll;
 v_normalized:=TRIM(p_alias);
 v_rows(1).external_ref:=p_external_ref;
 v_rows(1).public_alias:=v_normalized;
 v_rows(1).village_id:=p_village_id;
 v_rows(1).external_event_id:=p_external_event_id;
 v_rows(1).effective_at:=p_effective_at;
 pkg_p5_personnel_intake.import_demo_batch(p_source_code,v_rows,v_created,v_skipped);
 SELECT officer_id,public_alias INTO p_officer_id,p_alias FROM officer_reference
  WHERE source_code=p_source_code AND external_officer_ref=TRIM(p_external_ref);
 -- IN OUT returns the actual stored alias, including for idempotently skipped imports.
EXCEPTION
 WHEN OTHERS THEN
  ROLLBACK TO p5_single_enroll;
  IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
  RAISE_APPLICATION_ERROR(-20840,'Officer enrollment failed; no partial changes retained.',TRUE);
END pr_p5_enroll_one;
/

CREATE OR REPLACE EDITIONABLE PROCEDURE "CEDRICK_ADMIN"."PR_P5_PREPARE_PLAN" (
 p_shift_id IN duty_shift.shift_id%TYPE,
 p_created OUT NUMBER,
 p_uncovered OUT NUMBER
) AUTHID DEFINER IS
 v_created PLS_INTEGER;
 v_uncovered PLS_INTEGER;
BEGIN
 SAVEPOINT p5_plan_work;
 pkg_abanyerondo.generate_duty_plan(p_shift_id,v_created,v_uncovered);
 p_created:=v_created;
 p_uncovered:=v_uncovered;
 -- Proposed assignments remain invisible to citizens until confirmed.
EXCEPTION
 WHEN OTHERS THEN
  ROLLBACK TO p5_plan_work;
  IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
  RAISE_APPLICATION_ERROR(-20841,'Could not prepare duty plan; previous state retained.',TRUE);
END pr_p5_prepare_plan;
/

CREATE OR REPLACE EDITIONABLE PROCEDURE "CEDRICK_ADMIN"."PR_P5_RELEASE_DUTY" (
 p_assignment_id IN duty_assignment.assignment_id%TYPE,
 p_supervisor_id IN authority_user.user_id%TYPE,
 p_reason IN duty_change_log.change_reason%TYPE,
 p_new_status OUT duty_assignment.assignment_status%TYPE
) AUTHID DEFINER IS
BEGIN
 SAVEPOINT p5_release_work;
 pkg_abanyerondo.emergency_release(p_assignment_id,p_supervisor_id,p_reason);
 SELECT assignment_status INTO p_new_status FROM duty_assignment
  WHERE assignment_id=p_assignment_id;
EXCEPTION
 WHEN OTHERS THEN
  ROLLBACK TO p5_release_work;
  IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
  RAISE_APPLICATION_ERROR(-20843,'Duty release failed; assignment not partially changed.',TRUE);
END pr_p5_release_duty;
/

CREATE OR REPLACE EDITIONABLE FUNCTION "CEDRICK_ADMIN"."FN_P5_POST_COVERS" (
 p_post_id IN patrol_post.post_id%TYPE,
 p_village_id IN village.village_id%TYPE
) RETURN NUMBER AUTHID DEFINER IS
 v_post_count PLS_INTEGER;
 v_village_count PLS_INTEGER;
 v_matches PLS_INTEGER;
BEGIN
 IF p_post_id IS NULL OR p_village_id IS NULL THEN
  RAISE_APPLICATION_ERROR(-20823,'Post and village are required.');
 END IF;
 SELECT COUNT(*) INTO v_post_count FROM patrol_post WHERE post_id=p_post_id;
 SELECT COUNT(*) INTO v_village_count FROM village WHERE village_id=p_village_id;
 IF v_post_count=0 OR v_village_count=0 THEN
  RAISE_APPLICATION_ERROR(-20824,'Unknown patrol post or village.');
 END IF;
 SELECT COUNT(*) INTO v_matches FROM post_coverage pc JOIN patrol_post post
 ON post.post_id=pc.post_id
 WHERE pc.post_id=p_post_id AND pc.village_id=p_village_id
   AND post.enabled_flag='Y';
 RETURN CASE WHEN v_matches>0 THEN 1 ELSE 0 END;
EXCEPTION
 WHEN OTHERS THEN
  IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
  RAISE_APPLICATION_ERROR(-20825,'Unable to verify patrol coverage.',TRUE);
END fn_p5_post_covers;
/

CREATE OR REPLACE EDITIONABLE FUNCTION "CEDRICK_ADMIN"."FN_P5_SHIFT_MINUTES_LEFT" (
 p_shift_id IN duty_shift.shift_id%TYPE
) RETURN NUMBER AUTHID DEFINER IS
 v_start duty_shift.shift_start%TYPE;
 v_end duty_shift.shift_end%TYPE;
 v_minutes NUMBER;
BEGIN
 IF p_shift_id IS NULL THEN RAISE_APPLICATION_ERROR(-20829,'Shift ID is required.'); END IF;
 SELECT shift_start,shift_end INTO v_start,v_end
 FROM duty_shift WHERE shift_id=p_shift_id;
 IF SYSTIMESTAMP<v_start THEN RETURN 0; END IF; -- not on duty yet
 -- UTC comparison handles midnight rollovers; rounded to one decimal minute.
 v_minutes:=(CAST((v_end AT TIME ZONE 'UTC') AS DATE)-
             CAST((SYSTIMESTAMP AT TIME ZONE 'UTC') AS DATE))*1440;
 RETURN ROUND(GREATEST(0,v_minutes),1);
EXCEPTION
 WHEN NO_DATA_FOUND THEN RAISE_APPLICATION_ERROR(-20830,'Shift was not found.');
 WHEN OTHERS THEN
  IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
  RAISE_APPLICATION_ERROR(-20831,'Could not calculate remaining shift time.',TRUE);
END fn_p5_shift_minutes_left;
/

CREATE OR REPLACE EDITIONABLE FUNCTION "CEDRICK_ADMIN"."FN_P5_VILLAGE_CONTACT_COUNT" (
 p_village_id IN village.village_id%TYPE
) RETURN NUMBER AUTHID DEFINER IS
 v_exists PLS_INTEGER;
 v_count PLS_INTEGER;
BEGIN
 IF p_village_id IS NULL THEN RAISE_APPLICATION_ERROR(-20826,'Village is required.'); END IF;
 SELECT COUNT(*) INTO v_exists FROM village WHERE village_id=p_village_id;
 IF v_exists=0 THEN RAISE_APPLICATION_ERROR(-20827,'Unknown village.'); END IF;
 SELECT COUNT(DISTINCT contact_id) INTO v_count
  FROM vw_verified_duty_contacts WHERE coverage_village_id=p_village_id;
 RETURN v_count; -- zero is a genuine fallback condition, not an error
EXCEPTION
 WHEN OTHERS THEN
  IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
  RAISE_APPLICATION_ERROR(-20828,'Verified contacts could not be counted.',TRUE);
END fn_p5_village_contact_count;
/

CREATE OR REPLACE FORCE EDITIONABLE VIEW "CEDRICK_ADMIN"."VW_ACTIVE_COVERAGE_SUMMARY" ("SECTOR_ID", "SECTOR_NAME", "ACTIVE_POSTS", "VERIFIED_ASSIGNMENTS", "APPROVED_CONTACTS") AS
  SELECT s.sector_id, s.sector_name,
 COUNT(DISTINCT active.post_id) AS active_posts,
 COUNT(DISTINCT active.assignment_id) AS verified_assignments,
 COUNT(DISTINCT active.contact_id) AS approved_contacts
FROM sector s
LEFT JOIN vw_verified_duty_contacts active ON active.sector_id=s.sector_id
GROUP BY s.sector_id,s.sector_name
/

CREATE OR REPLACE FORCE EDITIONABLE VIEW "CEDRICK_ADMIN"."VW_SUPERVISOR_DUTY_PLAN" ("ASSIGNMENT_ID", "SHIFT_ID", "SHIFT_START", "SHIFT_END", "ASSIGNMENT_ORIGIN", "ASSIGNMENT_STATUS", "PUBLIC_ALIAS", "POST_LABEL", "HOME_VILLAGE_ID", "APPROVED_AT", "ACTIVATED_AT") AS
  SELECT a.assignment_id, sh.shift_id, sh.shift_start, sh.shift_end,
 a.assignment_origin,a.assignment_status,officer.public_alias,
 post.post_label,post.home_village_id,a.approved_at,a.activated_at
FROM duty_assignment a
JOIN duty_shift sh ON sh.shift_id=a.shift_id
JOIN officer_reference officer ON officer.officer_id=a.officer_id
JOIN patrol_post post ON post.post_id=a.post_id
/

CREATE OR REPLACE FORCE EDITIONABLE VIEW "CEDRICK_ADMIN"."VW_DISTRICT_COUNTS" ("PROVINCE_NAME", "DISTRICT_ID", "DISTRICT_NAME", "SECTOR_COUNT", "CELL_COUNT", "VILLAGE_COUNT") AS
  SELECT p.province_name, d.district_id, d.district_name,
        COUNT(DISTINCT s.sector_id) AS sector_count,
        COUNT(DISTINCT c.cell_id) AS cell_count,
        COUNT(v.village_id) AS village_count
 FROM district d JOIN province p ON p.province_id=d.province_id
 LEFT JOIN sector s ON s.district_id=d.district_id
 LEFT JOIN cell c ON c.sector_id=s.sector_id
 LEFT JOIN village v ON v.cell_id=c.cell_id
 GROUP BY p.province_name,d.district_id,d.district_name
/

CREATE OR REPLACE FORCE EDITIONABLE VIEW "CEDRICK_ADMIN"."VW_PUBLIC_VILLAGES" ("VILLAGE_ID", "VILLAGE_NAME", "CELL_ID") AS
  SELECT village_id, village_name, cell_id FROM village
 WITH READ ONLY CONSTRAINT "CK_VW_PUBLIC_VILLAGES_RO"
/

CREATE OR REPLACE FORCE EDITIONABLE VIEW "CEDRICK_ADMIN"."VW_VILLAGE_LOCATION" ("VILLAGE_ID", "VILLAGE_NAME", "SOURCE_NEP", "CELL_ID", "CELL_NAME", "SECTOR_ID", "SECTOR_NAME", "DISTRICT_ID", "DISTRICT_NAME", "PROVINCE_ID", "PROVINCE_NAME") AS
  SELECT v.village_id, v.village_name, v.source_nep, v.cell_id,
        c.cell_name, s.sector_id, s.sector_name,
        d.district_id, d.district_name, p.province_id, p.province_name
 FROM village v JOIN cell c ON c.cell_id=v.cell_id
 JOIN sector s ON s.sector_id=c.sector_id
 JOIN district d ON d.district_id=s.district_id
 JOIN province p ON p.province_id=d.province_id
/

CREATE OR REPLACE FORCE EDITIONABLE VIEW "CEDRICK_ADMIN"."P6_UPCOMING_HOLIDAYS" ("HOLIDAY_DATE", "HOLIDAY_NAME", "SOURCE_NOTE") AS
  SELECT holiday_date,holiday_name,source_note FROM holidays
 WHERE holiday_date>=TRUNC(TRUNC(CAST(SYSTIMESTAMP AT TIME ZONE 'Africa/Kigali' AS DATE),'MM')+32,'MM')
 AND holiday_date<TRUNC(TRUNC(TRUNC(CAST(SYSTIMESTAMP AT TIME ZONE 'Africa/Kigali' AS DATE),'MM')+32,'MM')+32,'MM')
/
