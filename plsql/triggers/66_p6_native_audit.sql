-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Run as authorized PDB audit administrator (e.g. SYS in target PDB), after accounts exist.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
BEGIN
 IF SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN RAISE_APPLICATION_ERROR(-20895,'Wrong PDB'); END IF;
END;
/
-- Captures privilege/parse failures that never enter a table trigger. Native audit is separate from calendar decisions.
DECLARE n NUMBER; BEGIN
 SELECT COUNT(*) INTO n FROM audit_unified_policies WHERE policy_name='P6_EMP_FAILED_DML';
 IF n=0 THEN EXECUTE IMMEDIATE 'CREATE AUDIT POLICY p6_emp_failed_dml ACTIONS INSERT, UPDATE, DELETE'; END IF;
END;
/
AUDIT POLICY p6_emp_failed_dml BY ABANY_EMPLOYEE, ABANY_P6_TEST WHENEVER NOT SUCCESSFUL;
SELECT policy_name,entity_name,success,failure FROM audit_unified_enabled_policies WHERE policy_name='P6_EMP_FAILED_DML';
