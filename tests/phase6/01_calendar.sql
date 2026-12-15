-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Owner: deterministic policy tests; no OS/database clock changes.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME'),SYSTIMESTAMP FROM dual;
SELECT holiday_date,holiday_name FROM p6_upcoming_holidays ORDER BY holiday_date;
DECLARE
 v_next DATE;
 PROCEDURE expect(p_day DATE,p_result VARCHAR2) IS v VARCHAR2(20); BEGIN v:=fn_p6_restriction(p_day); IF v<>p_result THEN RAISE_APPLICATION_ERROR(-20763,'Unexpected rule: '||v); END IF; DBMS_OUTPUT.PUT_LINE(TO_CHAR(p_day,'YYYY-MM-DD')||' expected='||p_result||' actual='||v); END;
BEGIN
 expect(DATE '2026-12-15','WEEKDAY'); expect(DATE '2026-12-19','OPEN'); expect(DATE '2026-12-20','OPEN'); expect(DATE '2027-01-02','HOLIDAY');
 v_next:=TRUNC(TRUNC(DATE '2026-12-31','MM')+32,'MM'); IF v_next<>DATE '2027-01-01' THEN RAISE_APPLICATION_ERROR(-20763,'Wrong year boundary'); END IF;
 DBMS_OUTPUT.PUT_LINE('Year rollover: 2026-12-31 -> '||TO_CHAR(v_next,'YYYY-MM-DD'));
END;
/
