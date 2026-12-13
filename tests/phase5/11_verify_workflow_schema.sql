-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Compilation and privilege boundary; run after migration and again after optional authority provisioning.
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL screenshots/phase5_workflow_schema.txt
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME'),SYSTIMESTAMP FROM dual;
SELECT object_name,object_type,status FROM user_objects WHERE object_name IN
 ('PKG_P5_WORKFLOW','P5_OPER_LOCK','P5_SEARCH_RESULT','PERSONNEL_ROSTER_DOCUMENT','P5_PLAN_TARGET','P5_FEED_EVENT','P5_WORKFLOW_AUDIT') ORDER BY object_name,object_type;
SELECT name,type,line,position,text FROM user_errors ORDER BY name,sequence;
SELECT grantee,table_name,privilege FROM user_tab_privs_made WHERE grantee IN ('ABANY_WEB','ABANY_AUTH_ADMIN','ABANY_AUTH_SUP') ORDER BY grantee,table_name,privilege;
DECLARE n NUMBER; BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN RAISE_APPLICATION_ERROR(-20895,'Wrong PDB/schema'); END IF;
 SELECT COUNT(*) INTO n FROM user_objects WHERE object_name IN ('PKG_P5_WORKFLOW','P5_OPER_LOCK','P5_SEARCH_RESULT','PERSONNEL_ROSTER_DOCUMENT','P5_PLAN_TARGET','P5_FEED_EVENT','P5_WORKFLOW_AUDIT') AND object_type IN ('TABLE','PACKAGE','PACKAGE BODY') AND status='VALID';
 IF n<>8 THEN RAISE_APPLICATION_ERROR(-20895,'Workflow extension object missing or invalid'); END IF;
 SELECT COUNT(*) INTO n FROM user_errors;
 IF n<>0 THEN RAISE_APPLICATION_ERROR(-20895,'Schema compile errors exist'); END IF;
 SELECT COUNT(*) INTO n FROM user_tab_privs_made WHERE grantee='ABANY_WEB' AND table_name IN ('PKG_P5_WORKFLOW','PKG_P5_ROSTER','PKG_P5_PERSONNEL_INTAKE','PKG_ABANYERONDO','PERSONNEL_ROSTER_DOCUMENT','P5_PLAN_TARGET','P5_FEED_EVENT','P5_WORKFLOW_AUDIT','P5_SEARCH_RESULT','P5_OPER_LOCK');
 IF n<>0 THEN RAISE_APPLICATION_ERROR(-20895,'Citizen authority access is forbidden'); END IF;
 SELECT COUNT(*) INTO n FROM user_tab_privs_made WHERE grantee IN ('ABANY_AUTH_ADMIN','ABANY_AUTH_SUP') AND NOT(table_name='PKG_P5_WORKFLOW' AND privilege='EXECUTE');
 IF n<>0 THEN RAISE_APPLICATION_ERROR(-20895,'Unexpected authority object privilege'); END IF;
 SELECT COUNT(*) INTO n FROM p5_oper_lock WHERE mutex_id=1;
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20895,'Operational serialization row missing'); END IF;
 SELECT COUNT(*) INTO n FROM village;
 IF n<>14816 THEN RAISE_APPLICATION_ERROR(-20895,'Original geography changed'); END IF;
 DBMS_OUTPUT.PUT_LINE('PASS: workflow objects, compilation, existing geography and configured object grants');
END;
/
SPOOL OFF
