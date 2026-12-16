-- 08_operational_views.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase IV citizen/authority integration; PDB MON_20251SEN259_CEDRICK_AB_DB
-- Connect as CEDRICK_ADMIN in project PDB; do not run as SYS/CDB$ROOT.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK


-- When Oracle loads the 17,409 real location records, this view maps
-- verified active assignments to citizen-selected locations via coverage.
-- Historical manual shifts require actual attendance; automatic shifts list scheduled duty, never inferred presence.
-- No personal telephone numbers or unapproved contacts are exposed.
CREATE OR REPLACE VIEW vw_verified_duty_contacts AS
SELECT cov.village_id AS coverage_village_id,
       c.cell_id, c.sector_id, s.district_id,
       post.post_id, CASE WHEN post.auto_cell_id IS NOT NULL THEN 'Practice duty point - '||c.cell_name ELSE post.post_label END AS post_label,
       contact.contact_id, contact.display_label, contact.contact_value,
       contact.channel_type, a.assignment_id,
       officer.public_alias AS duty_public_alias,
       CASE WHEN sh.auto_day IS NULL THEN attend.confirmed_at ELSE NULL END AS last_verified_at,
       sh.shift_end,
       LEAST(sh.shift_end,COALESCE(contact.valid_until,sh.shift_end),
         src.last_success_at+NUMTODSINTERVAL(src.max_age_minutes,'MINUTE'),
         officer.last_synced_at+NUMTODSINTERVAL(src.max_age_minutes,'MINUTE'),
         COALESCE(officer.pending_effective_at,sh.shift_end)) AS known_valid_until,
       CASE WHEN SUBSTR(officer.source_code,1,10)='P5_ROSTER_' AND officer.public_alias LIKE 'SYNTHETIC %'
            THEN officer.public_alias END AS demo_public_alias
FROM post_coverage cov
JOIN village v ON v.village_id=cov.village_id
JOIN cell c ON c.cell_id=v.cell_id
JOIN sector s ON s.sector_id=c.sector_id
JOIN patrol_post post ON post.post_id=cov.post_id
JOIN public_duty_contact contact ON contact.post_id=post.post_id
JOIN duty_assignment a ON a.post_id=post.post_id
JOIN duty_shift sh ON sh.shift_id=a.shift_id
JOIN officer_reference officer ON officer.officer_id=a.officer_id
JOIN personnel_source src ON src.source_code=officer.source_code
LEFT JOIN duty_attendance attend ON attend.assignment_id=a.assignment_id
JOIN authority_user approver ON approver.user_id=a.approved_by
LEFT JOIN authority_user verifier ON verifier.user_id=attend.supervisor_id
JOIN authority_user contact_approver ON contact_approver.user_id=contact.approved_by
JOIN village officer_v ON officer_v.village_id=officer.current_village_id
JOIN cell officer_cell ON officer_cell.cell_id=officer_v.cell_id
JOIN village post_v ON post_v.village_id=post.home_village_id
JOIN cell post_cell ON post_cell.cell_id=post_v.cell_id
WHERE post.enabled_flag='Y'
 AND officer.eligibility_status='ACTIVE'
 AND officer.roster_present_flag='Y'
 AND officer.reported_unavailable_at IS NULL
 AND (officer.pending_effective_at IS NULL OR officer.pending_effective_at>SYSTIMESTAMP)
 AND officer.last_event_at<=SYSTIMESTAMP
 AND officer.last_synced_at<=SYSTIMESTAMP
 AND officer_cell.sector_id=post_cell.sector_id
 -- Never publish posts to another sector unless the official assignment authorizes it.
 AND c.sector_id=post_cell.sector_id
 AND src.enabled_flag='Y'
 AND src.last_success_at IS NOT NULL
 AND src.last_success_at<=SYSTIMESTAMP
 AND src.last_success_at >= SYSTIMESTAMP - NUMTODSINTERVAL(src.max_age_minutes,'MINUTE')
 AND officer.last_synced_at >= SYSTIMESTAMP - NUMTODSINTERVAL(src.max_age_minutes,'MINUTE')
 AND sh.shift_status='APPROVED'
 AND sh.shift_start<=SYSTIMESTAMP AND SYSTIMESTAMP<sh.shift_end
 AND a.released_at IS NULL AND a.approved_at IS NOT NULL AND a.approved_at<=SYSTIMESTAMP
 AND approver.active_flag='Y' AND approver.user_role IN ('ADMIN','SUPERVISOR')
 AND ((sh.auto_day IS NULL AND a.assignment_status='ACTIVE' AND a.activated_at IS NOT NULL AND a.activated_at<=SYSTIMESTAMP
   AND attend.attendance_status='PRESENT' AND attend.confirmed_at>=a.approved_at AND attend.confirmed_at<=SYSTIMESTAMP
   AND verifier.active_flag='Y' AND verifier.user_role IN ('ADMIN','SUPERVISOR'))
  OR (sh.auto_day IS NOT NULL AND a.assignment_status='APPROVED' AND post.auto_cell_id=officer_v.cell_id
   AND c.cell_id=post.auto_cell_id AND approver.login_name='P5_WORKFLOW_ADMIN'
   AND EXISTS(SELECT 1 FROM p5_oper_lock l WHERE l.mutex_id=1 AND l.operator_enabled='Y')
   AND EXISTS(SELECT 1 FROM p5_plan_target t WHERE t.shift_id=a.shift_id AND t.post_id=a.post_id)))
 AND contact.approved_flag='Y' AND contact.approved_at IS NOT NULL AND contact.approved_at<=SYSTIMESTAMP
 AND (contact.valid_until IS NULL OR contact.valid_until>SYSTIMESTAMP)
 AND contact_approver.active_flag='Y'
 AND contact_approver.user_role IN ('ADMIN','SUPERVISOR');

-- Internal supervisors see pending workload but this view is NOT for citizens.
CREATE OR REPLACE VIEW vw_supervisor_duty_plan AS
SELECT a.assignment_id, sh.shift_id, sh.shift_start, sh.shift_end,
 a.assignment_origin,a.assignment_status,officer.public_alias,
 post.post_label,post.home_village_id,a.approved_at,a.activated_at
FROM duty_assignment a
JOIN duty_shift sh ON sh.shift_id=a.shift_id
JOIN officer_reference officer ON officer.officer_id=a.officer_id
JOIN patrol_post post ON post.post_id=a.post_id;

-- Useful operational report, no citizen identifiers or private channels.
CREATE OR REPLACE VIEW vw_active_coverage_summary AS
SELECT s.sector_id, s.sector_name,
 COUNT(DISTINCT active.post_id) AS active_posts,
 COUNT(DISTINCT active.assignment_id) AS verified_assignments,
 COUNT(DISTINCT active.contact_id) AS approved_contacts
FROM sector s
LEFT JOIN vw_verified_duty_contacts active ON active.sector_id=s.sector_id
GROUP BY s.sector_id,s.sector_name;

PROMPT Operational views compiled. VERIFY USER_ERRORS/USER_OBJECTS before trusting results.

