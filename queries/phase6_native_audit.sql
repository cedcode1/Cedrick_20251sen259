-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Audit administrator, target PDB: actual failed statements before trigger entry.
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME'),SYSTIMESTAMP FROM dual;
SELECT event_timestamp,dbusername,object_schema,object_name,action_name,return_code,unified_audit_policies FROM unified_audit_trail WHERE dbusername IN ('ABANY_EMPLOYEE','ABANY_P6_TEST') AND return_code<>0 ORDER BY event_timestamp DESC FETCH FIRST 30 ROWS ONLY;
