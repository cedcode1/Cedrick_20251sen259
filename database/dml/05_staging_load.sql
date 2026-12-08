-- 05_staging_load.sql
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


-- Run after the Python source-flattening step and BEFORE invoking SQL*Loader.
-- All source/staging columns are VARCHAR2 (even dates/codes); no conversions here.
CREATE TABLE stg_raw_unit (
 raw_file VARCHAR2(150 CHAR),
 raw_level VARCHAR2(30 CHAR),
 raw_id VARCHAR2(500 CHAR),
 raw_name VARCHAR2(400 CHAR),
 raw_parent_id VARCHAR2(500 CHAR),
 raw_nep VARCHAR2(100 CHAR),
 clean_id VARCHAR2(500 CHAR),
 clean_name VARCHAR2(400 CHAR),
 clean_parent_id VARCHAR2(500 CHAR)
) TABLESPACE abany_data;
CREATE TABLE stg_raw_source (
 snapshot_id VARCHAR2(40 CHAR),
 country VARCHAR2(60 CHAR),
 source_title VARCHAR2(600 CHAR),
 source_date_text VARCHAR2(50 CHAR),
 source_version VARCHAR2(50 CHAR),
 dataset_version VARCHAR2(50 CHAR),
 license VARCHAR2(100 CHAR),
 code_standard VARCHAR2(500 CHAR),
 original_filename VARCHAR2(150 CHAR),
 source_url VARCHAR2(600 CHAR),
 original_git_sha VARCHAR2(50 CHAR)
) TABLESPACE abany_data;

PROMPT NEXT RUN from terminal, with credentials entered privately:
PROMPT python scripts/phase4_prepare_staging.py
PROMPT sqlldr userid=cedrick_admin@//localhost:1521/mon_20251sen259_cedrick_ab_db control=database/dml/stg_sources.ctl
PROMPT sqlldr userid=cedrick_admin@//localhost:1521/mon_20251sen259_cedrick_ab_db control=database/dml/stg_locations.ctl
PROMPT AFTER SQL*Loader completes: query staging counts (17,409 locations, 5 files).
SELECT COUNT(*) AS stage_location_rows FROM stg_raw_unit;
SELECT COUNT(*) AS stage_source_files FROM stg_raw_source;

