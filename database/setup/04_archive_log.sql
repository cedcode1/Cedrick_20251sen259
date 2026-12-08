-- File: 04_archive_log.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I (mon)
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase III: Oracle pluggable database creation
-- PDB: mon_20251sen259_cedrick_ab_db | Admin: cedrick_admin

-- ARCHIVELOG is a CDB setting because all PDBs share the CDB redo stream.
-- A single PDB has no independent archive logging mode to enable.
-- Switching modes requires SYSDBA and restarting the ENTIRE container DB.
-- NEVER change it on a shared lab server; use LOCAL installation only.
SET ECHO ON
SET LINESIZE 120
SET PAGESIZE 100
SET TAB OFF
COLUMN target_pdb FORMAT A32
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ALTER SESSION SET CONTAINER = CDB$ROOT;
SHOW CON_NAME
SELECT TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS captured_at FROM dual;
SELECT name AS target_pdb, open_mode FROM v$pdbs
 WHERE name='MON_20251SEN259_CEDRICK_AB_DB';
SELECT name, log_mode FROM v$database;
SELECT name, value FROM v$parameter
 WHERE name IN ('db_recovery_file_dest','db_recovery_file_dest_size','log_archive_dest_1');
-- On YOUR OWN LOCAL INSTALLATION ONLY, after checking archive destination,
-- available disk space and backups, perform these steps as SYSDBA in person:
--   SHUTDOWN IMMEDIATE;
--   STARTUP MOUNT;
--   ALTER DATABASE ARCHIVELOG;
--   ALTER DATABASE OPEN;
--   SELECT name, log_mode FROM v$database;
--   ALTER PLUGGABLE DATABASE mon_20251sen259_cedrick_ab_db OPEN READ WRITE;
-- They are COMMENTED OUT so the script cannot restart a shared lab CDB.
PROMPT Archive mode checked. No CDB restart or configuration change was made.
