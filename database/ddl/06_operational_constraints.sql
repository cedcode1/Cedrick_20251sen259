-- 06_operational_constraints.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase IV operational/citizen-first extension; Oracle 21c PDB MON_20251SEN259_CEDRICK_AB_DB
-- Execute as CEDRICK_ADMIN in the correct PDB after base geography is loaded.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

-- Explicit constraint names, all ENABLE VALIDATE. Supporting indexes ABANY_IDX.
ALTER TABLE personnel_source ADD CONSTRAINT pk_personnel_source PRIMARY KEY(source_code) USING INDEX TABLESPACE abany_idx;
ALTER TABLE authority_user ADD CONSTRAINT pk_authority_user PRIMARY KEY(user_id) USING INDEX TABLESPACE abany_idx;
ALTER TABLE officer_reference ADD CONSTRAINT pk_officer_reference PRIMARY KEY(officer_id) USING INDEX TABLESPACE abany_idx;
ALTER TABLE personnel_event ADD CONSTRAINT pk_personnel_event PRIMARY KEY(event_id) USING INDEX TABLESPACE abany_idx;
ALTER TABLE patrol_post ADD CONSTRAINT pk_patrol_post PRIMARY KEY(post_id) USING INDEX TABLESPACE abany_idx;
ALTER TABLE post_coverage ADD CONSTRAINT pk_post_coverage PRIMARY KEY(post_id,village_id) USING INDEX TABLESPACE abany_idx;
ALTER TABLE duty_shift ADD CONSTRAINT pk_duty_shift PRIMARY KEY(shift_id) USING INDEX TABLESPACE abany_idx;
ALTER TABLE duty_assignment ADD CONSTRAINT pk_duty_assignment PRIMARY KEY(assignment_id) USING INDEX TABLESPACE abany_idx;
ALTER TABLE duty_attendance ADD CONSTRAINT pk_duty_attendance PRIMARY KEY(attendance_id) USING INDEX TABLESPACE abany_idx;
ALTER TABLE duty_change_log ADD CONSTRAINT pk_duty_change_log PRIMARY KEY(change_id) USING INDEX TABLESPACE abany_idx;
ALTER TABLE public_duty_contact ADD CONSTRAINT pk_public_duty_contact PRIMARY KEY(contact_id) USING INDEX TABLESPACE abany_idx;
ALTER TABLE citizen_location_pref ADD CONSTRAINT pk_citizen_location_pref PRIMARY KEY(client_key) USING INDEX TABLESPACE abany_idx;
ALTER TABLE contact_lookup_audit ADD CONSTRAINT pk_contact_lookup_audit PRIMARY KEY(lookup_id) USING INDEX TABLESPACE abany_idx;

ALTER TABLE authority_user ADD CONSTRAINT uq_au_login UNIQUE(login_name) USING INDEX TABLESPACE abany_idx;
ALTER TABLE officer_reference ADD CONSTRAINT uq_or_source_ref UNIQUE(source_code,external_officer_ref) USING INDEX TABLESPACE abany_idx;
ALTER TABLE personnel_event ADD CONSTRAINT uq_pe_source_event UNIQUE(source_code,external_event_id) USING INDEX TABLESPACE abany_idx;
ALTER TABLE duty_assignment ADD CONSTRAINT uq_da_shift_officer UNIQUE(shift_id,officer_id) USING INDEX TABLESPACE abany_idx;
ALTER TABLE duty_attendance ADD CONSTRAINT uq_att_assignment UNIQUE(assignment_id) USING INDEX TABLESPACE abany_idx;
ALTER TABLE public_duty_contact ADD CONSTRAINT uq_ct_post_value UNIQUE(post_id,contact_value) USING INDEX TABLESPACE abany_idx;

ALTER TABLE officer_reference ADD CONSTRAINT fk_or_source FOREIGN KEY(source_code) REFERENCES personnel_source(source_code) ENABLE VALIDATE;
ALTER TABLE officer_reference ADD CONSTRAINT fk_or_village FOREIGN KEY(current_village_id) REFERENCES village(village_id) ENABLE VALIDATE;
ALTER TABLE personnel_event ADD CONSTRAINT fk_pe_source FOREIGN KEY(source_code) REFERENCES personnel_source(source_code) ENABLE VALIDATE;
ALTER TABLE personnel_event ADD CONSTRAINT fk_pe_officer FOREIGN KEY(officer_id) REFERENCES officer_reference(officer_id) ENABLE VALIDATE;
ALTER TABLE personnel_event ADD CONSTRAINT fk_pe_village FOREIGN KEY(new_village_id) REFERENCES village(village_id) ENABLE VALIDATE;
ALTER TABLE patrol_post ADD CONSTRAINT fk_post_village FOREIGN KEY(home_village_id) REFERENCES village(village_id) ENABLE VALIDATE;
ALTER TABLE post_coverage ADD CONSTRAINT fk_pc_post FOREIGN KEY(post_id) REFERENCES patrol_post(post_id) ON DELETE CASCADE ENABLE VALIDATE;
ALTER TABLE post_coverage ADD CONSTRAINT fk_pc_village FOREIGN KEY(village_id) REFERENCES village(village_id) ENABLE VALIDATE;
ALTER TABLE duty_assignment ADD CONSTRAINT fk_da_shift FOREIGN KEY(shift_id) REFERENCES duty_shift(shift_id) ENABLE VALIDATE;
ALTER TABLE duty_assignment ADD CONSTRAINT fk_da_officer FOREIGN KEY(officer_id) REFERENCES officer_reference(officer_id) ENABLE VALIDATE;
ALTER TABLE duty_assignment ADD CONSTRAINT fk_da_post FOREIGN KEY(post_id) REFERENCES patrol_post(post_id) ENABLE VALIDATE;
ALTER TABLE duty_assignment ADD CONSTRAINT fk_da_approver FOREIGN KEY(approved_by) REFERENCES authority_user(user_id) ENABLE VALIDATE;
ALTER TABLE duty_attendance ADD CONSTRAINT fk_att_assignment FOREIGN KEY(assignment_id) REFERENCES duty_assignment(assignment_id) ENABLE VALIDATE;
ALTER TABLE duty_attendance ADD CONSTRAINT fk_att_supervisor FOREIGN KEY(supervisor_id) REFERENCES authority_user(user_id) ENABLE VALIDATE;
ALTER TABLE duty_change_log ADD CONSTRAINT fk_ch_assignment FOREIGN KEY(assignment_id) REFERENCES duty_assignment(assignment_id) ENABLE VALIDATE;
ALTER TABLE duty_change_log ADD CONSTRAINT fk_ch_user FOREIGN KEY(changed_by) REFERENCES authority_user(user_id) ENABLE VALIDATE;
ALTER TABLE public_duty_contact ADD CONSTRAINT fk_ct_post FOREIGN KEY(post_id) REFERENCES patrol_post(post_id) ENABLE VALIDATE;
ALTER TABLE public_duty_contact ADD CONSTRAINT fk_ct_approver FOREIGN KEY(approved_by) REFERENCES authority_user(user_id) ENABLE VALIDATE;
ALTER TABLE citizen_location_pref ADD CONSTRAINT fk_cp_village FOREIGN KEY(saved_village_id) REFERENCES village(village_id) ENABLE VALIDATE;
-- Citizen search audit is intentionally retained independently of accounts
-- (anonymous users possible); search scope is validated in the PL/SQL API.

ALTER TABLE personnel_source ADD CONSTRAINT ck_ps_age CHECK(max_age_minutes BETWEEN 1 AND 10080) ENABLE VALIDATE;
ALTER TABLE personnel_source ADD CONSTRAINT ck_ps_enabled CHECK(enabled_flag IN ('Y','N')) ENABLE VALIDATE;
ALTER TABLE authority_user ADD CONSTRAINT ck_au_role CHECK(user_role IN ('ADMIN','SUPERVISOR')) ENABLE VALIDATE;
ALTER TABLE authority_user ADD CONSTRAINT ck_au_active CHECK(active_flag IN ('Y','N')) ENABLE VALIDATE;
ALTER TABLE officer_reference ADD CONSTRAINT ck_or_status CHECK(eligibility_status IN ('ACTIVE','SUSPENDED','DISMISSED')) ENABLE VALIDATE;
ALTER TABLE personnel_event ADD CONSTRAINT ck_pe_kind CHECK(event_kind IN ('ENROLLED','TRANSFERRED','SUSPENDED','DISMISSED','REINSTATED')) ENABLE VALIDATE;
ALTER TABLE personnel_event ADD CONSTRAINT ck_pe_state CHECK(event_status IN ('APPLIED','DUPLICATE','STALE','QUARANTINED')) ENABLE VALIDATE;
ALTER TABLE patrol_post ADD CONSTRAINT ck_post_enabled CHECK(enabled_flag IN ('Y','N')) ENABLE VALIDATE;
ALTER TABLE duty_shift ADD CONSTRAINT ck_ds_times CHECK(shift_end > shift_start) ENABLE VALIDATE;
ALTER TABLE duty_shift ADD CONSTRAINT ck_ds_status CHECK(shift_status IN ('DRAFT','APPROVED','CANCELLED')) ENABLE VALIDATE;
ALTER TABLE duty_assignment ADD CONSTRAINT ck_da_origin CHECK(assignment_origin IN ('AUTO','MANUAL')) ENABLE VALIDATE;
ALTER TABLE duty_assignment ADD CONSTRAINT ck_da_status CHECK(assignment_status IN ('PROPOSED','APPROVED','ACTIVE','RELEASED','CANCELLED','COMPLETED')) ENABLE VALIDATE;
ALTER TABLE duty_assignment ADD CONSTRAINT ck_da_approval CHECK(assignment_status NOT IN ('APPROVED','ACTIVE') OR (approved_by IS NOT NULL AND approved_at IS NOT NULL)) ENABLE VALIDATE;
ALTER TABLE duty_assignment ADD CONSTRAINT ck_da_active CHECK(assignment_status <> 'ACTIVE' OR activated_at IS NOT NULL) ENABLE VALIDATE;
ALTER TABLE duty_attendance ADD CONSTRAINT ck_att_status CHECK(attendance_status IN ('PRESENT','ABSENT')) ENABLE VALIDATE;
ALTER TABLE public_duty_contact ADD CONSTRAINT ck_ct_type CHECK(channel_type IN ('SERVICE_PHONE','DESK_LINE','HOTLINE')) ENABLE VALIDATE;
ALTER TABLE public_duty_contact ADD CONSTRAINT ck_ct_approved CHECK(approved_flag IN ('Y','N')) ENABLE VALIDATE;
ALTER TABLE public_duty_contact ADD CONSTRAINT ck_ct_authority CHECK(approved_flag<>'Y' OR (approved_by IS NOT NULL AND approved_at IS NOT NULL)) ENABLE VALIDATE;
ALTER TABLE contact_lookup_audit ADD CONSTRAINT ck_la_level CHECK(search_level IN ('VILLAGE','CELL','SECTOR','DISTRICT')) ENABLE VALIDATE;
ALTER TABLE contact_lookup_audit ADD CONSTRAINT ck_la_count CHECK(result_count>=0) ENABLE VALIDATE;
ALTER TABLE contact_lookup_audit ADD CONSTRAINT ck_la_fallback CHECK(fallback_used IN ('Y','N')) ENABLE VALIDATE;
PROMPT Explicit PK/UQ/FK/CK established for citizen and authority workflows.


-- Shared transaction serialization for the academic operational API.
CREATE TABLE p5_oper_lock (mutex_id NUMBER(1) CONSTRAINT nn_p5_mutex NOT NULL, min_rest_minutes NUMBER(4) DEFAULT 0 CONSTRAINT nn_p5_rest NOT NULL, CONSTRAINT pk_p5_oper_lock PRIMARY KEY(mutex_id) USING INDEX TABLESPACE abany_idx, CONSTRAINT ck_p5_oper_lock CHECK (mutex_id=1), CONSTRAINT ck_p5_rest CHECK(min_rest_minutes BETWEEN 0 AND 1440)) TABLESPACE abany_data;
INSERT INTO p5_oper_lock(mutex_id) VALUES(1);
COMMIT;

-- Session-private public result snapshot, read before caller commits.
CREATE GLOBAL TEMPORARY TABLE p5_search_result (post_id NUMBER(12), post_label VARCHAR2(150 CHAR), contact_id NUMBER(12), contact_label VARCHAR2(150 CHAR), contact_value VARCHAR2(100 CHAR), channel_type VARCHAR2(20 CHAR), last_verified_at TIMESTAMP WITH TIME ZONE, demo_officer_aliases VARCHAR2(4000 BYTE), earliest_shift_end TIMESTAMP WITH TIME ZONE, known_valid_until TIMESTAMP WITH TIME ZONE) ON COMMIT DELETE ROWS;
