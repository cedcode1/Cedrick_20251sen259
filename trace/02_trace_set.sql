-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Owner: trace the same 20 disabled draft inserts in a single set-based statement, rollback fixtures.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME'),SYSTIMESTAMP FROM dual;
ALTER SESSION SET TRACEFILE_IDENTIFIER='P6_SET';
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits=>TRUE,binds=>FALSE);
DECLARE v_tag VARCHAR2(100):='P6 TRACE SET '||RAWTOHEX(SYS_GUID()); BEGIN
 INSERT INTO patrol_post(post_label,home_village_id,enabled_flag) SELECT v_tag||' '||LEVEL,'village-11010102','N' FROM dual CONNECT BY LEVEL<=20;
 ROLLBACK;
EXCEPTION WHEN OTHERS THEN ROLLBACK; DBMS_SESSION.SESSION_TRACE_DISABLE; RAISE;
END;
/
EXEC DBMS_SESSION.SESSION_TRACE_DISABLE;
SELECT value AS trace_path FROM v$diag_info WHERE name='Default Trace File';
