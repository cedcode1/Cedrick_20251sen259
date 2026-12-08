-- File: 01_create_pdb.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I (mon)
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase III: Oracle pluggable database creation
-- PDB: mon_20251sen259_cedrick_ab_db | Admin: cedrick_admin

-- Run ONCE as SYSDBA on an authorized Oracle multitenant CDB.
-- Uses a confirmed existing directory to enable OMF for this PDB only.
-- Does not change CDB-wide DB_CREATE_FILE_DEST.
SET ECHO OFF
SET VERIFY OFF
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ALTER SESSION SET CONTAINER = CDB$ROOT;
SHOW CON_NAME
SELECT name, value FROM v$parameter
 WHERE name IN ('db_create_file_dest', 'pdb_file_name_convert');
ACCEPT pdb_file_dest CHAR PROMPT 'Existing authorized OMF base directory for this PDB: '

-- Assignment convention: enter your first name as LAB-ONLY password.
-- Owner confirmed CEDRICK as the first-name component on 2026-12-08.
ACCEPT lab_password CHAR PROMPT 'Enter lab first-name password for cedrick_admin: ' HIDE
CREATE PLUGGABLE DATABASE mon_20251sen259_cedrick_ab_db
 ADMIN USER cedrick_admin IDENTIFIED BY "&&lab_password"
 CREATE_FILE_DEST = '&&pdb_file_dest';
UNDEFINE lab_password
UNDEFINE pdb_file_dest
ALTER PLUGGABLE DATABASE mon_20251sen259_cedrick_ab_db OPEN READ WRITE;
ALTER PLUGGABLE DATABASE mon_20251sen259_cedrick_ab_db SAVE STATE;
SELECT name, open_mode, restricted FROM v$pdbs
 WHERE name=UPPER('mon_20251sen259_cedrick_ab_db');
SELECT con_name, state FROM dba_pdb_saved_states
 WHERE con_name=UPPER('mon_20251sen259_cedrick_ab_db');
