-- 07_operational_indexes.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase IV operational/citizen-first extension; Oracle 21c PDB MON_20251SEN259_CEDRICK_AB_DB
-- Execute as CEDRICK_ADMIN in the correct PDB after base geography is loaded.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

-- Each FK receives an index or a suitable leftmost prefix from a PK/UQ index.
-- Mandatory indexes all go into ABANY_IDX, not default ABANY_DATA.
CREATE INDEX idx_or_village ON officer_reference(current_village_id) TABLESPACE abany_idx;
-- PERSONNEL_EVENT.source_code is already the leftmost UQ(source_code,external_event_id).
CREATE INDEX idx_pe_officer ON personnel_event(officer_id) TABLESPACE abany_idx;
CREATE INDEX idx_pe_village ON personnel_event(new_village_id) TABLESPACE abany_idx;
CREATE INDEX idx_post_village ON patrol_post(home_village_id) TABLESPACE abany_idx;
-- POST_COVERAGE.post_id covered by PK(post_id,village_id).
CREATE INDEX idx_pc_village ON post_coverage(village_id) TABLESPACE abany_idx;
-- DUTY_ASSIGNMENT.shift_id is already the leftmost UQ(shift_id,officer_id).
CREATE INDEX idx_da_officer ON duty_assignment(officer_id) TABLESPACE abany_idx;
CREATE INDEX idx_da_post ON duty_assignment(post_id) TABLESPACE abany_idx;
CREATE INDEX idx_da_approver ON duty_assignment(approved_by) TABLESPACE abany_idx;
-- ATTENDANCE.assignment_id covered by UNIQUE(assignment_id).
CREATE INDEX idx_att_supervisor ON duty_attendance(supervisor_id) TABLESPACE abany_idx;
CREATE INDEX idx_ch_assignment ON duty_change_log(assignment_id) TABLESPACE abany_idx;
CREATE INDEX idx_ch_user ON duty_change_log(changed_by) TABLESPACE abany_idx;
-- PUBLIC_DUTY_CONTACT.post_id covered by UQ(post_id,contact_value).
CREATE INDEX idx_ct_approver ON public_duty_contact(approved_by) TABLESPACE abany_idx;
CREATE INDEX idx_cp_village ON citizen_location_pref(saved_village_id) TABLESPACE abany_idx;
-- Main current-duty filtering/sorting; output must still be gated by eligibility.
CREATE INDEX idx_ds_status_times ON duty_shift(shift_status,shift_start,shift_end) TABLESPACE abany_idx;
CREATE INDEX idx_da_status_shift ON duty_assignment(assignment_status,shift_id) TABLESPACE abany_idx;
CREATE INDEX idx_la_search ON contact_lookup_audit(search_level,search_key,looked_at) TABLESPACE abany_idx;
PROMPT Operational foreign keys and citizen search paths indexed.

