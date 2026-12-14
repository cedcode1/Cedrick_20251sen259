-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Final read-only integrity gate for the documented idle private academic baseline.
SET SERVEROUTPUT ON
SET LINESIZE 170
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL screenshots/phase5_final_integrity.txt
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME'),SYSTIMESTAMP FROM dual;
DECLARE
 n NUMBER;
 PROCEDURE expect(p_actual NUMBER,p_expected NUMBER,p_label VARCHAR2) IS BEGIN
  DBMS_OUTPUT.PUT_LINE(p_label||' expected='||p_expected||' actual='||p_actual);
  IF p_actual<>p_expected THEN RAISE_APPLICATION_ERROR(-20901,'FAIL '||p_label); END IF;
 END;
BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN RAISE_APPLICATION_ERROR(-20895,'Wrong PDB/schema'); END IF;
 SELECT COUNT(*) INTO n FROM province; expect(n,5,'provinces');
 SELECT COUNT(*) INTO n FROM district; expect(n,30,'districts');
 SELECT COUNT(*) INTO n FROM sector; expect(n,416,'sectors');
 SELECT COUNT(*) INTO n FROM cell; expect(n,2142,'cells');
 SELECT COUNT(*) INTO n FROM village; expect(n,14816,'villages');
 SELECT COUNT(*) INTO n FROM officer_reference; expect(n,0,'fixture officers');
 SELECT COUNT(*) INTO n FROM duty_assignment; expect(n,0,'fixture assignments');
 SELECT COUNT(*) INTO n FROM p5_plan_target; expect(n,0,'fixture targets');
 SELECT COUNT(*) INTO n FROM personnel_roster_document; expect(n,0,'fixture documents');
 SELECT COUNT(*) INTO n FROM p5_feed_event; expect(n,0,'fixture inbox');
 SELECT COUNT(*) INTO n FROM personnel_source; expect(n,0,'fixture sources');
 SELECT COUNT(*) INTO n FROM patrol_post; expect(n,0,'fixture posts');
 SELECT COUNT(*) INTO n FROM duty_shift; expect(n,0,'fixture shifts');
 SELECT COUNT(*) INTO n FROM public_duty_contact; expect(n,0,'fixture public channels');
 SELECT COUNT(*) INTO n FROM p5_workflow_audit; expect(n,0,'current-run workflow audit fixtures');
 SELECT COUNT(*) INTO n FROM citizen_location_pref; expect(n,2,'protected original saved preferences');
 SELECT COUNT(*) INTO n FROM contact_lookup_audit; expect(n,18,'protected original lookup audit');
 SELECT COUNT(*) INTO n FROM user_errors; expect(n,0,'compilation errors');
 SELECT COUNT(*) INTO n FROM user_objects WHERE status='INVALID'; expect(n,0,'invalid objects');
 SELECT COUNT(*) INTO n FROM dba_tab_privs WHERE grantee='ABANY_WEB' AND owner=USER AND table_name IN ('PKG_P5_WORKFLOW','PKG_P5_ROSTER','PKG_ABANYERONDO','PKG_P5_PERSONNEL_INTAKE'); expect(n,0,'private package grants to citizen');
 DBMS_OUTPUT.PUT_LINE('PASS: Final integrity, original records, application permissions and scoped cleanup');
END;
/
SELECT grantee,table_name,privilege FROM user_tab_privs_made WHERE grantee IN ('ABANY_WEB','ABANY_AUTH_ADMIN','ABANY_AUTH_SUP') ORDER BY grantee,table_name;
SPOOL OFF
