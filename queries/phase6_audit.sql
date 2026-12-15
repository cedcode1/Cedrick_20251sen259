-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Owner: inspect real decision records, not generated sample values.
SET LINESIZE 220
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME'),SYSTIMESTAMP FROM dual;
SELECT audit_id,db_user,attempted_at,TO_CHAR(policy_day,'YYYY-MM-DD') AS policy_date,table_name,operation,result,reason,affected_rows FROM p6_dml_audit WHERE db_user IN ('ABANY_EMPLOYEE','ABANY_P6_TEST') ORDER BY audit_id DESC FETCH FIRST 40 ROWS ONLY;
SELECT db_user,result,operation,COUNT(*) AS attempts FROM p6_dml_audit GROUP BY db_user,result,operation ORDER BY db_user,result,operation;
