-- File: 06_public_privilege_regression.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Check Phase V package is not exposed to public web account
-- Oracle 21c | Execute as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- Real geographic data remains unchanged. Every officer/source/contact fixture is SYNTHETIC.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 190
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

SPOOL screenshots/phase5_privilege_evidence.txt
SELECT USER AS db_user,SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
DECLARE
 v_unsafe NUMBER;
 v_safe NUMBER;
BEGIN
 SELECT COUNT(*) INTO v_unsafe FROM user_tab_privs_made
 WHERE grantee='ABANY_WEB' AND table_name IN (
  'PKG_P5_PERSONNEL_INTAKE','PKG_ABANYERONDO','OFFICER_REFERENCE',
  'PERSONNEL_EVENT','AUTHORITY_USER','DUTY_ASSIGNMENT');
 IF v_unsafe<>0 THEN RAISE_APPLICATION_ERROR(-20941,
   'Citizen DB account may execute officer/authority operations. Remove unsafe grants.');
 END IF;
 SELECT COUNT(*) INTO v_safe FROM user_tab_privs_made
 WHERE grantee='ABANY_WEB' AND table_name='PKG_ABANY_PUBLIC' AND privilege='EXECUTE';
 IF v_safe<>1 THEN RAISE_APPLICATION_ERROR(-20942,
   'Citizen DB account lacks the restricted public-search facade.');
 END IF;
 DBMS_OUTPUT.PUT_LINE('PASS: ABANY_WEB has PUBLIC facade but not Phase V intake or management access.');
END;
/
SPOOL OFF
