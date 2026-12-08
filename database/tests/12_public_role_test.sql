-- 12_public_role_test.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase IV: Verify citizen DB account cannot reach management routines or tables.
-- Run as CEDRICK_ADMIN in the project PDB after 10_web_app_role.sql.
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE
 v_number NUMBER;
BEGIN
 SELECT COUNT(*) INTO v_number FROM dba_tab_privs
  WHERE grantee='ABANY_WEB' AND owner=USER
  AND table_name='PKG_ABANY_PUBLIC' AND privilege='EXECUTE';
 IF v_number<>1 THEN RAISE_APPLICATION_ERROR(-20701,'Public facade EXECUTE privilege missing'); END IF;
 DBMS_OUTPUT.PUT_LINE('PASS: citizen DB account can execute only public facade.');
 SELECT COUNT(*) INTO v_number FROM dba_tab_privs
 WHERE grantee='ABANY_WEB' AND owner=USER
 AND table_name IN ('PKG_ABANYERONDO','OFFICER_REFERENCE','PERSONNEL_EVENT',
  'DUTY_ASSIGNMENT','DUTY_ATTENDANCE','DUTY_CHANGE_LOG','PUBLIC_DUTY_CONTACT',
  'AUTHORITY_USER','CITIZEN_LOCATION_PREF','CONTACT_LOOKUP_AUDIT');
 IF v_number<>0 THEN
   RAISE_APPLICATION_ERROR(-20702,'Citizen DB account has unsafe direct privileges!');
 END IF;
 DBMS_OUTPUT.PUT_LINE('PASS: management package and operational tables are NOT directly granted to citizen DB account.');
END;
/
