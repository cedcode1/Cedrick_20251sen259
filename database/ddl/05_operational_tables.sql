-- 05_operational_tables.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase IV operational/citizen-first extension; Oracle 21c PDB MON_20251SEN259_CEDRICK_AB_DB
-- Execute as CEDRICK_ADMIN in the correct PDB after base geography is loaded.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

-- All personnel, contact, source events and duty examples are SYNTHETIC until
-- an authenticated upstream system is connected. No actual worker PII here.
-- The external system owns employment and administrative placement decisions.
-- ABANYERONDO owns operational scheduling, patrol posts and attendance.
CREATE SEQUENCE seq_auth_user START WITH 1;
CREATE SEQUENCE seq_officer START WITH 1;
CREATE SEQUENCE seq_personnel_event START WITH 1;
CREATE SEQUENCE seq_post START WITH 1;
CREATE SEQUENCE seq_shift START WITH 1;
CREATE SEQUENCE seq_assignment START WITH 1;
CREATE SEQUENCE seq_attendance START WITH 1;
CREATE SEQUENCE seq_contact START WITH 1;
CREATE SEQUENCE seq_change_log START WITH 1;
CREATE SEQUENCE seq_lookup_audit START WITH 1;

CREATE TABLE personnel_source (
 source_code VARCHAR2(50 CHAR) CONSTRAINT nn_ps_code NOT NULL,
 source_label VARCHAR2(150 CHAR) CONSTRAINT nn_ps_label NOT NULL,
 last_success_at TIMESTAMP WITH TIME ZONE,
 max_age_minutes NUMBER(6) DEFAULT 1440 CONSTRAINT nn_ps_maxage NOT NULL,
 enabled_flag CHAR(1) DEFAULT 'Y' CONSTRAINT nn_ps_enabled NOT NULL
) TABLESPACE abany_data;

CREATE TABLE authority_user (
 user_id NUMBER(12) DEFAULT seq_auth_user.NEXTVAL CONSTRAINT nn_au_id NOT NULL,
 login_name VARCHAR2(100 CHAR) CONSTRAINT nn_au_login NOT NULL,
 user_role VARCHAR2(20 CHAR) CONSTRAINT nn_au_role NOT NULL,
 active_flag CHAR(1) DEFAULT 'Y' CONSTRAINT nn_au_active NOT NULL
) TABLESPACE abany_data;

CREATE TABLE officer_reference (
 officer_id NUMBER(12) DEFAULT seq_officer.NEXTVAL CONSTRAINT nn_or_id NOT NULL,
 source_code VARCHAR2(50 CHAR) CONSTRAINT nn_or_source NOT NULL,
 external_officer_ref VARCHAR2(100 CHAR) CONSTRAINT nn_or_ext NOT NULL,
 public_alias VARCHAR2(100 CHAR) CONSTRAINT nn_or_alias NOT NULL,
 current_village_id VARCHAR2(100 CHAR) CONSTRAINT nn_or_village NOT NULL,
 eligibility_status VARCHAR2(20 CHAR) DEFAULT 'ACTIVE' CONSTRAINT nn_or_status NOT NULL,
 roster_present_flag CHAR(1) DEFAULT 'Y' NOT NULL CONSTRAINT ck_or_roster_present CHECK (roster_present_flag IN ('Y','N')),
 pending_effective_at TIMESTAMP WITH TIME ZONE,
 last_event_at TIMESTAMP WITH TIME ZONE CONSTRAINT nn_or_eventat NOT NULL,
 last_synced_at TIMESTAMP WITH TIME ZONE CONSTRAINT nn_or_synced NOT NULL
) TABLESPACE abany_data;

CREATE TABLE personnel_event (
 event_id NUMBER(12) DEFAULT seq_personnel_event.NEXTVAL CONSTRAINT nn_pe_id NOT NULL,
 source_code VARCHAR2(50 CHAR) CONSTRAINT nn_pe_source NOT NULL,
 external_event_id VARCHAR2(100 CHAR) CONSTRAINT nn_pe_external NOT NULL,
 officer_id NUMBER(12) CONSTRAINT nn_pe_officer NOT NULL,
 event_kind VARCHAR2(25 CHAR) CONSTRAINT nn_pe_kind NOT NULL,
 effective_at TIMESTAMP WITH TIME ZONE CONSTRAINT nn_pe_effective NOT NULL,
 occurred_at TIMESTAMP WITH TIME ZONE CONSTRAINT nn_pe_occurred NOT NULL,
 received_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP CONSTRAINT nn_pe_received NOT NULL,
 event_status VARCHAR2(20 CHAR) DEFAULT 'APPLIED' CONSTRAINT nn_pe_status NOT NULL,
 new_village_id VARCHAR2(100 CHAR),
 event_note VARCHAR2(400 CHAR)
) TABLESPACE abany_data;

CREATE TABLE patrol_post (
 post_id NUMBER(12) DEFAULT seq_post.NEXTVAL CONSTRAINT nn_post_id NOT NULL,
 post_label VARCHAR2(150 CHAR) CONSTRAINT nn_post_label NOT NULL,
 home_village_id VARCHAR2(100 CHAR) CONSTRAINT nn_post_village NOT NULL,
 enabled_flag CHAR(1) DEFAULT 'Y' CONSTRAINT nn_post_enabled NOT NULL
) TABLESPACE abany_data;

-- Junction: one post may cover many villages, one village many posts.
CREATE TABLE post_coverage (
 post_id NUMBER(12) CONSTRAINT nn_pc_post NOT NULL,
 village_id VARCHAR2(100 CHAR) CONSTRAINT nn_pc_village NOT NULL
) TABLESPACE abany_data;

CREATE TABLE duty_shift (
 shift_id NUMBER(12) DEFAULT seq_shift.NEXTVAL CONSTRAINT nn_ds_id NOT NULL,
 shift_start TIMESTAMP WITH TIME ZONE CONSTRAINT nn_ds_start NOT NULL,
 shift_end TIMESTAMP WITH TIME ZONE CONSTRAINT nn_ds_end NOT NULL,
 shift_status VARCHAR2(15 CHAR) DEFAULT 'DRAFT' CONSTRAINT nn_ds_status NOT NULL,
 created_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP CONSTRAINT nn_ds_created NOT NULL
) TABLESPACE abany_data;

CREATE TABLE duty_assignment (
 assignment_id NUMBER(12) DEFAULT seq_assignment.NEXTVAL CONSTRAINT nn_da_id NOT NULL,
 shift_id NUMBER(12) CONSTRAINT nn_da_shift NOT NULL,
 officer_id NUMBER(12) CONSTRAINT nn_da_officer NOT NULL,
 post_id NUMBER(12) CONSTRAINT nn_da_post NOT NULL,
 assignment_origin VARCHAR2(10 CHAR) DEFAULT 'AUTO' CONSTRAINT nn_da_origin NOT NULL,
 assignment_status VARCHAR2(20 CHAR) DEFAULT 'PROPOSED' CONSTRAINT nn_da_status NOT NULL,
 approved_by NUMBER(12),
 approved_at TIMESTAMP WITH TIME ZONE,
 activated_at TIMESTAMP WITH TIME ZONE,
 released_at TIMESTAMP WITH TIME ZONE,
 change_reason VARCHAR2(400 CHAR)
) TABLESPACE abany_data;

CREATE TABLE duty_attendance (
 attendance_id NUMBER(12) DEFAULT seq_attendance.NEXTVAL CONSTRAINT nn_att_id NOT NULL,
 assignment_id NUMBER(12) CONSTRAINT nn_att_assign NOT NULL,
 supervisor_id NUMBER(12) CONSTRAINT nn_att_supervisor NOT NULL,
 attendance_status VARCHAR2(15 CHAR) CONSTRAINT nn_att_status NOT NULL,
 confirmed_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP CONSTRAINT nn_att_at NOT NULL
) TABLESPACE abany_data;

CREATE TABLE duty_change_log (
 change_id NUMBER(12) DEFAULT seq_change_log.NEXTVAL CONSTRAINT nn_ch_id NOT NULL,
 assignment_id NUMBER(12) CONSTRAINT nn_ch_assign NOT NULL,
 changed_by NUMBER(12) CONSTRAINT nn_ch_user NOT NULL,
 old_status VARCHAR2(20 CHAR) CONSTRAINT nn_ch_old NOT NULL,
 new_status VARCHAR2(20 CHAR) CONSTRAINT nn_ch_new NOT NULL,
 change_reason VARCHAR2(400 CHAR) CONSTRAINT nn_ch_reason NOT NULL,
 changed_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP CONSTRAINT nn_ch_at NOT NULL
) TABLESPACE abany_data;

-- The public number/channel is a duty channel, NEVER an unapproved personal number.
CREATE TABLE public_duty_contact (
 contact_id NUMBER(12) DEFAULT seq_contact.NEXTVAL CONSTRAINT nn_ct_id NOT NULL,
 post_id NUMBER(12) CONSTRAINT nn_ct_post NOT NULL,
 display_label VARCHAR2(150 CHAR) CONSTRAINT nn_ct_label NOT NULL,
 contact_value VARCHAR2(100 CHAR) CONSTRAINT nn_ct_value NOT NULL,
 channel_type VARCHAR2(20 CHAR) CONSTRAINT nn_ct_type NOT NULL,
 approved_flag CHAR(1) DEFAULT 'N' CONSTRAINT nn_ct_approved NOT NULL,
 approved_by NUMBER(12),
 approved_at TIMESTAMP WITH TIME ZONE,
 valid_until TIMESTAMP WITH TIME ZONE
) TABLESPACE abany_data;

CREATE TABLE citizen_location_pref (
 client_key VARCHAR2(100 CHAR) CONSTRAINT nn_cp_key NOT NULL,
 saved_village_id VARCHAR2(100 CHAR) CONSTRAINT nn_cp_village NOT NULL,
 updated_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP CONSTRAINT nn_cp_updated NOT NULL
) TABLESPACE abany_data;

-- Anonymous searches allowed; never assume a citizen must register first.
CREATE TABLE contact_lookup_audit (
 lookup_id NUMBER(12) DEFAULT seq_lookup_audit.NEXTVAL CONSTRAINT nn_la_id NOT NULL,
 client_key VARCHAR2(100 CHAR),
 search_level VARCHAR2(15 CHAR) CONSTRAINT nn_la_level NOT NULL,
 search_key VARCHAR2(250 CHAR) CONSTRAINT nn_la_key NOT NULL,
 result_count NUMBER(8) DEFAULT 0 CONSTRAINT nn_la_count NOT NULL,
 fallback_used CHAR(1) DEFAULT 'N' CONSTRAINT nn_la_fallback NOT NULL,
 looked_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP CONSTRAINT nn_la_at NOT NULL
) TABLESPACE abany_data;
PROMPT Operational tables created. Do not claim live integration or active contacts yet.

