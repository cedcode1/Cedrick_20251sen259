-- File: 06_admin_connection.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I (mon)
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase III: actual direct administrator connection, separate from SYS verification
-- Run from repository root: sqlplus -L /nolog @database/setup/06_admin_connection.sql
SET ECHO OFF
SET VERIFY OFF
WHENEVER OSERROR EXIT FAILURE
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ACCEPT pdb_service CHAR PROMPT 'Verified host:port/PDB-service: '
ACCEPT lab_password CHAR PROMPT 'Administrator password: ' HIDE
CONNECT cedrick_admin/"&&lab_password"@//&&pdb_service
UNDEFINE lab_password
UNDEFINE pdb_service
SET LINESIZE 140
SET PAGESIZE 100
SET TAB OFF
COLUMN connected_user FORMAT A16
COLUMN pdb_name FORMAT A32
SPOOL screenshots/phase3_verification_output.txt APPEND
PROMPT === ACTUAL DIRECT ADMINISTRATOR CONNECTION ===
SELECT USER AS connected_user,
 SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
 TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS captured_at
 FROM dual;
SPOOL OFF
