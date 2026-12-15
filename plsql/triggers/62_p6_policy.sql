-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- NLS-independent weekday evaluation and session-isolated test date.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
CREATE OR REPLACE FUNCTION fn_p6_restriction(p_day IN DATE DEFAULT NULL) RETURN VARCHAR2 AUTHID DEFINER IS
 v_day DATE; n NUMBER;
BEGIN
 IF p_day IS NULL THEN SELECT TRUNC(CAST(SYSTIMESTAMP AT TIME ZONE 'Africa/Kigali' AS DATE)) INTO v_day FROM dual;
 ELSE v_day:=TRUNC(p_day); END IF;
 SELECT COUNT(*) INTO n FROM holidays WHERE holiday_date=v_day;
 IF n>0 THEN RETURN 'HOLIDAY'; END IF;
 IF v_day-TRUNC(v_day,'IW')<5 THEN RETURN 'WEEKDAY'; END IF;
 RETURN 'OPEN';
END;
/
SHOW ERRORS
CREATE OR REPLACE PACKAGE pkg_p6_test_clock AUTHID DEFINER AS
 PROCEDURE set_day(p_day IN DATE);
 PROCEDURE clear_day;
 FUNCTION get_day RETURN DATE;
END;
/
CREATE OR REPLACE PACKAGE BODY pkg_p6_test_clock AS
 g_day DATE;
 PROCEDURE require_test IS BEGIN
  IF SYS_CONTEXT('USERENV','SESSION_USER')<>'ABANY_P6_TEST' THEN RAISE_APPLICATION_ERROR(-20761,'Only the isolated academic test session may set a test date.'); END IF;
 END;
 PROCEDURE set_day(p_day IN DATE) IS BEGIN require_test; IF p_day IS NULL THEN RAISE_APPLICATION_ERROR(-20761,'Test date required.'); END IF; g_day:=TRUNC(p_day); END;
 PROCEDURE clear_day IS BEGIN require_test; g_day:=NULL; END;
 FUNCTION get_day RETURN DATE IS BEGIN
  IF SYS_CONTEXT('USERENV','SESSION_USER')='ABANY_P6_TEST' AND g_day IS NOT NULL THEN RETURN g_day; END IF;
  RETURN NULL;
 END;
END;
/
SHOW ERRORS
CREATE OR REPLACE PACKAGE pkg_p6_guard AUTHID DEFINER AS
 PROCEDURE check_statement(p_table IN VARCHAR2,p_operation IN VARCHAR2,p_audit_id OUT NUMBER);
 PROCEDURE finish_statement(p_audit_id IN NUMBER,p_rows IN NUMBER);
END;
/
CREATE OR REPLACE PACKAGE BODY pkg_p6_guard AS
 PROCEDURE persist_attempt(p_user VARCHAR2,p_day DATE,p_table VARCHAR2,p_op VARCHAR2,p_result VARCHAR2,p_reason VARCHAR2,p_id OUT NUMBER) IS
  PRAGMA AUTONOMOUS_TRANSACTION;
 BEGIN
  INSERT INTO p6_dml_audit(db_user,attempted_at,policy_day,table_name,operation,result,reason)
  VALUES(p_user,SYSTIMESTAMP,p_day,p_table,p_op,p_result,p_reason) RETURNING audit_id INTO p_id;
  COMMIT;
 EXCEPTION WHEN OTHERS THEN ROLLBACK; RAISE;
 END;
 PROCEDURE check_statement(p_table IN VARCHAR2,p_operation IN VARCHAR2,p_audit_id OUT NUMBER) IS
  v_user VARCHAR2(128):=SYS_CONTEXT('USERENV','SESSION_USER'); v_day DATE; v_reason VARCHAR2(100); v_result VARCHAR2(7);
 BEGIN
  v_day:=pkg_p6_test_clock.get_day;
  IF v_day IS NULL THEN SELECT TRUNC(CAST(SYSTIMESTAMP AT TIME ZONE 'Africa/Kigali' AS DATE)) INTO v_day FROM dual; END IF;
  -- Employee scope: only ordinary employee and isolated test principal. Existing authority roles are privileged service/decision roles, not employee DML accounts.
  IF v_user IN ('ABANY_EMPLOYEE','ABANY_P6_TEST') THEN
   v_reason:=fn_p6_restriction(v_day);
   IF v_reason='OPEN' THEN v_result:='ALLOWED'; ELSE v_result:='DENIED'; END IF;
  ELSE v_reason:='NON_EMPLOYEE_POLICY_SCOPE'; v_result:='ALLOWED'; END IF;
  persist_attempt(v_user,v_day,p_table,p_operation,v_result,v_reason,p_audit_id);
  IF v_result='DENIED' THEN RAISE_APPLICATION_ERROR(-20760,'Employee changes are not allowed on weekdays or public holidays (Kigali date: '||TO_CHAR(v_day,'YYYY-MM-DD')||', '||v_reason||').'); END IF;
 END;
 PROCEDURE finish_statement(p_audit_id IN NUMBER,p_rows IN NUMBER) IS
  PRAGMA AUTONOMOUS_TRANSACTION;
 BEGIN
  UPDATE p6_dml_audit SET affected_rows=p_rows WHERE audit_id=p_audit_id AND result='ALLOWED'; COMMIT;
 EXCEPTION WHEN OTHERS THEN ROLLBACK; RAISE;
 END;
END;
/
SHOW ERRORS
