-- File: 02_create_user.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I (mon)
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase III: Oracle pluggable database creation
-- PDB: mon_20251sen259_cedrick_ab_db | Admin: cedrick_admin

-- The ADMIN USER was CREATED by script 01. Grant the required DBA role
-- INSIDE its own PDB, and request EM Express HTTPS port 5559.
SET ECHO ON
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ALTER SESSION SET CONTAINER = mon_20251sen259_cedrick_ab_db;
SHOW CON_NAME
GRANT DBA TO cedrick_admin;
ALTER USER cedrick_admin ACCOUNT UNLOCK;
SELECT username, account_status FROM dba_users
 WHERE username='CEDRICK_ADMIN';
SELECT grantee, granted_role FROM dba_role_privs
 WHERE grantee='CEDRICK_ADMIN' AND granted_role='DBA';
-- Student ID ends in 59 -> 55xx HTTPS port = 5559.
-- SQL Developer DBA panel is the instructor-approved fallback if EM Express
-- is absent from the Oracle release. A warning is NOT proof of success.
BEGIN
  DBMS_XDB_CONFIG.SETHTTPSPORT(5559);
  DBMS_OUTPUT.PUT_LINE('EM Express HTTPS port set to 5559');
EXCEPTION WHEN OTHERS THEN
  DBMS_OUTPUT.PUT_LINE('EM Express NOT configured: '||SQLERRM);
  DBMS_OUTPUT.PUT_LINE('Use SQL Developer DBA panel if EM Express is unavailable.');
END;
/
