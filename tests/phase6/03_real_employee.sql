-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Run in an actual ABANY_EMPLOYEE session. The real clock is never overridden.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME'),SYSTIMESTAMP FROM dual;
DECLARE v_day DATE; v_label VARCHAR2(150):='P6 EMPLOYEE DRAFT '||RAWTOHEX(SYS_GUID()); BEGIN
 IF USER<>'ABANY_EMPLOYEE' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN RAISE_APPLICATION_ERROR(-20763,'Wrong PDB or employee account'); END IF;
 SELECT TRUNC(CAST(SYSTIMESTAMP AT TIME ZONE 'Africa/Kigali' AS DATE)) INTO v_day FROM dual;
 IF v_day-TRUNC(v_day,'IW')<5 THEN
  BEGIN INSERT INTO cedrick_admin.p6_employee_draft_posts(post_label,home_village_id,enabled_flag) VALUES(v_label,'village-11010102','N'); RAISE_APPLICATION_ERROR(-20763,'Unexpected real weekday permission'); EXCEPTION WHEN OTHERS THEN IF SQLCODE<>-20760 THEN RAISE; END IF; DBMS_OUTPUT.PUT_LINE('Actual employee weekday denial: '||SQLERRM); END;
 ELSE DBMS_OUTPUT.PUT_LINE('Actual date is weekend; real-clock weekday assertion not executed. Isolated date test remains required.'); END IF;
 BEGIN EXECUTE IMMEDIATE 'BEGIN cedrick_admin.pkg_p6_test_clock.set_day(DATE ''2026-12-19''); END;'; RAISE_APPLICATION_ERROR(-20763,'Ordinary employee obtained test clock privilege'); EXCEPTION WHEN OTHERS THEN IF SQLCODE NOT IN (-6550,-1031,-942) THEN RAISE; END IF; DBMS_OUTPUT.PUT_LINE('Actual employee cannot override policy clock: '||SQLERRM); END;
 ROLLBACK;
END;
/
