-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Owner: run after isolated employee test. Supply audit baseline ID captured immediately before the test.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
ACCEPT baseline NUMBER PROMPT 'Maximum audit_id before isolated test: '
DECLARE n NUMBER; PROCEDURE expect(p_operation VARCHAR2,p_result VARCHAR2,p_day DATE,p_expected NUMBER) IS BEGIN
 SELECT COUNT(*) INTO n FROM p6_dml_audit WHERE db_user='ABANY_P6_TEST' AND table_name='PATROL_POST' AND operation=p_operation AND result=p_result AND policy_day=p_day AND audit_id>&baseline;
 IF n<>p_expected THEN RAISE_APPLICATION_ERROR(-20763,p_operation||' '||p_result||' expected='||p_expected||' actual='||n); END IF;
 DBMS_OUTPUT.PUT_LINE(p_operation||' '||p_result||' date='||TO_CHAR(p_day,'YYYY-MM-DD')||' actual='||n);
END;
BEGIN
 expect('INSERT','DENIED',DATE '2026-12-15',1); expect('UPDATE','DENIED',DATE '2026-12-15',1); expect('DELETE','DENIED',DATE '2026-12-15',1);
 expect('INSERT','ALLOWED',DATE '2026-12-19',1); expect('UPDATE','ALLOWED',DATE '2026-12-19',1); expect('DELETE','ALLOWED',DATE '2026-12-19',1); expect('INSERT','DENIED',DATE '2027-01-02',1);
 SELECT COUNT(*) INTO n FROM patrol_post WHERE post_label LIKE 'P6 TEST DRAFT %'; IF n<>0 THEN RAISE_APPLICATION_ERROR(-20763,'Unexpected test draft residue'); END IF;
 DBMS_OUTPUT.PUT_LINE('All expected policy decisions survived caller rollback.');
END;
/
UNDEFINE baseline
