-- File: 01_create_pdb.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I (mon)
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase III: Oracle pluggable database creation
-- PDB: mon_20251sen259_peace_abany_db | Admin: peace_admin

-- Run ONCE as SYSDBA on an authorized Oracle multitenant CDB.
-- This version requires Oracle Managed Files (DB_CREATE_FILE_DEST), and
-- deliberately refuses to guess a file location on your machine.
SET ECHO OFF
SET VERIFY OFF
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ALTER SESSION SET CONTAINER = CDB$ROOT;
SHOW CON_NAME
SELECT name, value FROM v$parameter
 WHERE name IN ('db_create_file_dest', 'pdb_file_name_convert');
DECLARE
  dest VARCHAR2(4000);
BEGIN
  SELECT value INTO dest FROM v$parameter WHERE name='db_create_file_dest';
  IF dest IS NULL OR TRIM(dest) IS NULL THEN
    RAISE_APPLICATION_ERROR(-20001,'OMF not configured: set DB_CREATE_FILE_DEST on your LOCAL CDB or adapt file paths before proceeding');
  END IF;
END;
/

-- Assignment convention: enter your first name as LAB-ONLY password.
-- We assume PEACE is the registered first name; verify before first use.
ACCEPT lab_password CHAR PROMPT 'Enter lab first-name password for peace_admin: ' HIDE
CREATE PLUGGABLE DATABASE mon_20251sen259_peace_abany_db
 ADMIN USER peace_admin IDENTIFIED BY "&&lab_password";
UNDEFINE lab_password
ALTER PLUGGABLE DATABASE mon_20251sen259_peace_abany_db OPEN READ WRITE;
ALTER PLUGGABLE DATABASE mon_20251sen259_peace_abany_db SAVE STATE;
SELECT name, open_mode, restricted FROM v$pdbs
 WHERE name=UPPER('mon_20251sen259_peace_abany_db');
SELECT con_name, state FROM dba_pdb_saved_states
 WHERE con_name=UPPER('mon_20251sen259_peace_abany_db');
