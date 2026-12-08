-- File: 05_verify.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I (mon)
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase III: Oracle pluggable database creation
-- PDB: mon_20251sen259_cedrick_ab_db | Admin: cedrick_admin

-- Run as SYSDBA using SQL*Plus/SQLcl after setup.
-- Produces REAL screenshots/phase3_verification_output.txt from repository root.
-- Run 06 afterwards to append an actual direct administrator connection.
SET ECHO ON
SET VERIFY OFF
SET SERVEROUTPUT ON
SET LINESIZE 210
SET PAGESIZE 150
SET TRIMSPOOL ON
SET TAB OFF
COLUMN name FORMAT A32
COLUMN con_name FORMAT A32
COLUMN pdb_name FORMAT A32
COLUMN query_user FORMAT A16
COLUMN username FORMAT A16
COLUMN grantee FORMAT A16
COLUMN account_status FORMAT A20
COLUMN default_tablespace FORMAT A20
COLUMN temporary_tablespace FORMAT A20
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL screenshots/phase3_verification_output.txt
PROMPT === ROOT: TIMESTAMP, PDB OPEN/SAVED STATE, CDB ARCHIVELOG ===
ALTER SESSION SET CONTAINER = CDB$ROOT;
SHOW CON_NAME
SELECT TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS captured_at FROM dual;
SELECT name, open_mode, restricted FROM v$pdbs
 WHERE name=UPPER('mon_20251sen259_cedrick_ab_db');
SELECT con_name, state FROM dba_pdb_saved_states
 WHERE con_name=UPPER('mon_20251sen259_cedrick_ab_db');
SELECT name, log_mode FROM v$database;
PROMPT === PDB: ADMIN, ROLE, DEFAULT AND TEMP TABLESPACES ===
ALTER SESSION SET CONTAINER = mon_20251sen259_cedrick_ab_db;
SHOW CON_NAME
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
 SYS_CONTEXT('USERENV','SESSION_USER') AS query_user FROM dual;
SELECT username, account_status, default_tablespace, temporary_tablespace
 FROM dba_users WHERE username='CEDRICK_ADMIN';
SELECT grantee, granted_role FROM dba_role_privs
 WHERE grantee='CEDRICK_ADMIN' AND granted_role='DBA';
PROMPT === PERMANENT FILE SIZES (MiB), AUTOEXTEND, NEXT (MiB), MAX (MiB) ===
SELECT f.tablespace_name, ROUND(f.bytes/1048576,2) AS size_mib,
 f.autoextensible AS autoextend,
 ROUND(f.increment_by*t.block_size/1048576,2) AS next_mib,
 ROUND(f.maxbytes/1048576,2) AS max_mib
 FROM dba_data_files f JOIN dba_tablespaces t
 ON t.tablespace_name=f.tablespace_name
 WHERE f.tablespace_name IN ('ABANY_DATA','ABANY_IDX')
 ORDER BY f.tablespace_name;
PROMPT === TEMPORARY FILE SIZE (MiB), AUTOEXTEND, NEXT, MAX ===
SELECT f.tablespace_name, ROUND(f.bytes/1048576,2) AS size_mib,
 f.autoextensible AS autoextend,
 ROUND(f.increment_by*t.block_size/1048576,2) AS next_mib,
 ROUND(f.maxbytes/1048576,2) AS max_mib
 FROM dba_temp_files f JOIN dba_tablespaces t
 ON t.tablespace_name=f.tablespace_name
 WHERE f.tablespace_name='ABANY_TEMP';
PROMPT === UNLIMITED USER QUOTAS: MAX_BYTES = -1 ===
SELECT username, tablespace_name, max_bytes FROM dba_ts_quotas
 WHERE username='CEDRICK_ADMIN'
 AND tablespace_name IN ('ABANY_DATA','ABANY_IDX')
 ORDER BY tablespace_name;
PROMPT === EM EXPRESS PORT (MAY BE UNSUPPORTED ON THIS ORACLE RELEASE) ===
SELECT DBMS_XDB_CONFIG.GETHTTPSPORT() AS pdb_https_port FROM dual;
PROMPT === END OF REAL VERIFICATION OUTPUT ===
SPOOL OFF
