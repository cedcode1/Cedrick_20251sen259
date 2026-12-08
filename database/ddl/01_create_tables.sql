-- 01_create_tables.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase IV - Oracle 21c, target PDB: MON_20251SEN259_CEDRICK_AB_DB
-- Connect as CEDRICK_ADMIN to the PDB service; NOT CDB$ROOT. No credentials embedded.

SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET VERIFY OFF
SET LINESIZE 180
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK


-- One-time physical 3NF schema; data goes to ABANY_DATA. Source IDs stay strings.
-- All NOT NULL constraints are named to avoid SYS_C-generated names.
-- 7th table VILLAGE_REVIEW holds generated quality-review flags, not invented officers.
CREATE TABLE source_snapshot (
 snapshot_id VARCHAR2(40 CHAR) CONSTRAINT nn_ss_id NOT NULL,
 country VARCHAR2(40 CHAR) CONSTRAINT nn_ss_country NOT NULL,
 source_title VARCHAR2(400 CHAR) CONSTRAINT nn_ss_title NOT NULL,
 source_date DATE CONSTRAINT nn_ss_date NOT NULL,
 source_version VARCHAR2(30 CHAR) CONSTRAINT nn_ss_version NOT NULL,
 dataset_version VARCHAR2(30 CHAR) CONSTRAINT nn_ss_datasetver NOT NULL,
 license VARCHAR2(60 CHAR) CONSTRAINT nn_ss_license NOT NULL,
 code_standard VARCHAR2(400 CHAR) CONSTRAINT nn_ss_codestd NOT NULL,
 original_filename VARCHAR2(100 CHAR) CONSTRAINT nn_ss_filename NOT NULL,
 source_url VARCHAR2(500 CHAR) CONSTRAINT nn_ss_url NOT NULL,
 original_git_sha VARCHAR2(40 CHAR) CONSTRAINT nn_ss_gitsha NOT NULL
) TABLESPACE abany_data;

CREATE TABLE province (
 province_id VARCHAR2(120 CHAR) CONSTRAINT nn_prov_id NOT NULL,
 province_name VARCHAR2(120 CHAR) CONSTRAINT nn_prov_name NOT NULL,
 snapshot_id VARCHAR2(40 CHAR) CONSTRAINT nn_prov_snap NOT NULL
) TABLESPACE abany_data;

CREATE TABLE district (
 district_id VARCHAR2(160 CHAR) CONSTRAINT nn_dist_id NOT NULL,
 district_name VARCHAR2(120 CHAR) CONSTRAINT nn_dist_name NOT NULL,
 province_id VARCHAR2(120 CHAR) CONSTRAINT nn_dist_prov NOT NULL
) TABLESPACE abany_data;

CREATE TABLE sector (
 sector_id VARCHAR2(200 CHAR) CONSTRAINT nn_sector_id NOT NULL,
 sector_name VARCHAR2(120 CHAR) CONSTRAINT nn_sector_name NOT NULL,
 district_id VARCHAR2(160 CHAR) CONSTRAINT nn_sector_dist NOT NULL
) TABLESPACE abany_data;

CREATE TABLE cell (
 cell_id VARCHAR2(250 CHAR) CONSTRAINT nn_cell_id NOT NULL,
 cell_name VARCHAR2(120 CHAR) CONSTRAINT nn_cell_name NOT NULL,
 sector_id VARCHAR2(200 CHAR) CONSTRAINT nn_cell_sector NOT NULL
) TABLESPACE abany_data;

CREATE TABLE village (
 village_id VARCHAR2(100 CHAR) CONSTRAINT nn_village_id NOT NULL,
 village_name VARCHAR2(200 CHAR) CONSTRAINT nn_village_name NOT NULL,
 source_nep VARCHAR2(30 CHAR) CONSTRAINT nn_village_nep NOT NULL,
 cell_id VARCHAR2(250 CHAR) CONSTRAINT nn_village_cell NOT NULL
) TABLESPACE abany_data;

CREATE SEQUENCE seq_village_review START WITH 1 INCREMENT BY 1 NOCACHE;

CREATE TABLE village_review (
 review_id NUMBER(12) DEFAULT seq_village_review.NEXTVAL CONSTRAINT nn_vreview_id NOT NULL,
 village_id VARCHAR2(100 CHAR) CONSTRAINT nn_vreview_village NOT NULL,
 snapshot_id VARCHAR2(40 CHAR), -- intentionally nullable for ON DELETE SET NULL
 review_reason VARCHAR2(30 CHAR) CONSTRAINT nn_vreview_reason NOT NULL,
 review_status VARCHAR2(20 CHAR) DEFAULT 'OPEN' CONSTRAINT nn_vreview_status NOT NULL,
 review_note VARCHAR2(500 CHAR) CONSTRAINT nn_vreview_note NOT NULL,
 created_at TIMESTAMP DEFAULT SYSTIMESTAMP CONSTRAINT nn_vreview_created NOT NULL
) TABLESPACE abany_data;

PROMPT 7 application/reference tables created; no source geography has been modified.

