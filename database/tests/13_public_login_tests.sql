-- 13_public_login_tests.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase IV: run as ABANY_WEB directly in MON_20251SEN259_CEDRICK_AB_DB.
-- Test actual allow/deny behavior, not merely grant metadata. All writes rollback.
SET SERVEROUTPUT ON SIZE UNLIMITED
SET VERIFY OFF
SET LINESIZE 150
SET PAGESIZE 100
SET TAB OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL screenshots/phase5_phaseiv_public_login_output.txt
SELECT USER connected_user,SYS_CONTEXT('USERENV','CON_NAME') pdb_name,
 TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZH:TZM') captured_at FROM dual;
DECLARE
 n NUMBER; saved VARCHAR2(100); results SYS_REFCURSOR;
 total NUMBER; fallback CHAR(1);
 PROCEDURE denied(label VARCHAR2,statement VARCHAR2,expected NUMBER,is_query BOOLEAN DEFAULT TRUE) IS
 BEGIN
  BEGIN
   IF is_query THEN EXECUTE IMMEDIATE statement INTO n;
   ELSE EXECUTE IMMEDIATE statement; END IF;
   RAISE_APPLICATION_ERROR(-20710,'Forbidden operation succeeded: '||label);
  EXCEPTION WHEN OTHERS THEN
   IF SQLCODE<>expected THEN RAISE; END IF;
   DBMS_OUTPUT.PUT_LINE('PASS DENIED '||label||': '||SQLERRM);
  END;
 END;
BEGIN
 IF USER<>'ABANY_WEB' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB'
 THEN RAISE_APPLICATION_ERROR(-20711,'Wrong public user/PDB'); END IF;
 SELECT COUNT(*) INTO n FROM cedrick_admin.village;
 IF n<>14816 THEN RAISE_APPLICATION_ERROR(-20712,'Geography SELECT failed'); END IF;
 DBMS_OUTPUT.PUT_LINE('PASS: ABANY_WEB reads 14,816 real villages');
 denied('personnel SELECT','SELECT COUNT(*) FROM cedrick_admin.officer_reference',-942);
 denied('duty SELECT','SELECT COUNT(*) FROM cedrick_admin.duty_assignment',-942);
 denied('unapproved contact SELECT','SELECT COUNT(*) FROM cedrick_admin.public_duty_contact',-942);
 denied('other citizen preferences','SELECT COUNT(*) FROM cedrick_admin.citizen_location_pref',-942);
 denied('internal management package',
  'BEGIN cedrick_admin.pkg_abanyerondo.save_home(''SHOULD_NOT_WRITE'',''village-11010102''); END;',-6550,FALSE);
 denied('direct duty modification',
  'UPDATE cedrick_admin.duty_assignment SET assignment_status=''ACTIVE'' WHERE 1=0',-942,FALSE);
 denied('table creation','CREATE TABLE phase4_forbidden_table (id NUMBER)',-1031,FALSE);
 cedrick_admin.pkg_abany_public.save_home('PHASE4_ROLE_TEST','village-11010102');
 cedrick_admin.pkg_abany_public.get_home('PHASE4_ROLE_TEST',saved);
 IF saved<>'village-11010102' THEN RAISE_APPLICATION_ERROR(-20713,'Public saved-home API failed'); END IF;
 cedrick_admin.pkg_abany_public.search_contacts('VILLAGE','village-11010103','PHASE4_ROLE_TEST',results,total,fallback);
 CLOSE results;
 cedrick_admin.pkg_abany_public.get_home('PHASE4_ROLE_TEST',saved);
 IF saved<>'village-11010102' THEN RAISE_APPLICATION_ERROR(-20714,'Search overwrote saved home'); END IF;
 DBMS_OUTPUT.PUT_LINE('PASS: restricted public facade search and explicit home management work');
 ROLLBACK;
 DBMS_OUTPUT.PUT_LINE('PASS: public test preference and search audit rolled back');
EXCEPTION WHEN OTHERS THEN ROLLBACK; RAISE;
END;
/
SPOOL OFF
