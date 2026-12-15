-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Connect as ABANY_P6_TEST in target PDB; same policy and view restriction as ordinary employee, isolated session clock.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON SIZE UNLIMITED
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME'),SYSTIMESTAMP FROM dual;
DECLARE
 v_label VARCHAR2(150):='P6 TEST DRAFT '||RAWTOHEX(SYS_GUID()); v_id NUMBER; v_n NUMBER;
 PROCEDURE denied(p_op VARCHAR2,p_code NUMBER,p_msg VARCHAR2) IS BEGIN DBMS_OUTPUT.PUT_LINE(p_op||' denied: '||p_msg); IF p_code<>-20760 THEN RAISE_APPLICATION_ERROR(-20763,'Wrong error for '||p_op||': '||p_msg); END IF; END;
BEGIN
 IF USER<>'ABANY_P6_TEST' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN RAISE_APPLICATION_ERROR(-20763,'Wrong test account or PDB'); END IF;
 cedrick_admin.pkg_p6_test_clock.set_day(DATE '2026-12-15');
 BEGIN INSERT INTO cedrick_admin.p6_employee_draft_posts(post_label,home_village_id,enabled_flag) VALUES(v_label,'village-11010102','N'); RAISE_APPLICATION_ERROR(-20763,'Unexpected weekday INSERT allowed'); EXCEPTION WHEN OTHERS THEN denied('INSERT',SQLCODE,SQLERRM); END;
 BEGIN UPDATE cedrick_admin.p6_employee_draft_posts SET post_label=v_label WHERE post_label=v_label; RAISE_APPLICATION_ERROR(-20763,'Unexpected weekday UPDATE allowed'); EXCEPTION WHEN OTHERS THEN denied('UPDATE',SQLCODE,SQLERRM); END;
 BEGIN DELETE FROM cedrick_admin.p6_employee_draft_posts WHERE post_label=v_label; RAISE_APPLICATION_ERROR(-20763,'Unexpected weekday DELETE allowed'); EXCEPTION WHEN OTHERS THEN denied('DELETE',SQLCODE,SQLERRM); END;
 cedrick_admin.pkg_p6_test_clock.set_day(DATE '2026-12-19');
 INSERT INTO cedrick_admin.p6_employee_draft_posts(post_label,home_village_id,enabled_flag) VALUES(v_label,'village-11010102','N');
 SELECT post_id INTO v_id FROM cedrick_admin.p6_employee_draft_posts WHERE post_label=v_label;
 UPDATE cedrick_admin.p6_employee_draft_posts SET post_label=v_label||' updated' WHERE post_id=v_id;
 IF SQL%ROWCOUNT<>1 THEN RAISE_APPLICATION_ERROR(-20763,'Weekend UPDATE count'); END IF;
 DELETE FROM cedrick_admin.p6_employee_draft_posts WHERE post_id=v_id;
 IF SQL%ROWCOUNT<>1 THEN RAISE_APPLICATION_ERROR(-20763,'Weekend DELETE count'); END IF;
 DBMS_OUTPUT.PUT_LINE('Weekend INSERT, UPDATE, DELETE allowed for isolated draft; no live operational data touched.');
 cedrick_admin.pkg_p6_test_clock.set_day(DATE '2027-01-02');
 BEGIN INSERT INTO cedrick_admin.p6_employee_draft_posts(post_label,home_village_id,enabled_flag) VALUES(v_label,'village-11010102','N'); RAISE_APPLICATION_ERROR(-20763,'Unexpected holiday INSERT allowed'); EXCEPTION WHEN OTHERS THEN denied('HOLIDAY INSERT',SQLCODE,SQLERRM); END;
 BEGIN EXECUTE IMMEDIATE 'UPDATE cedrick_admin.officer_reference SET public_alias=public_alias WHERE 1=0'; RAISE_APPLICATION_ERROR(-20763,'Unexpected direct officer DML privilege'); EXCEPTION WHEN OTHERS THEN IF SQLCODE NOT IN (-942,-1031) THEN RAISE; END IF; DBMS_OUTPUT.PUT_LINE('Unauthorized direct table DML blocked: '||SQLERRM); END;
 cedrick_admin.pkg_p6_test_clock.clear_day;
 ROLLBACK;
 DBMS_OUTPUT.PUT_LINE('Caller rolled back. Audit must remain.');
EXCEPTION WHEN OTHERS THEN ROLLBACK; IF USER='ABANY_P6_TEST' THEN cedrick_admin.pkg_p6_test_clock.clear_day; END IF; RAISE;
END;
/
