-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO | Owner-approved single operator; scheduled duty is NOT attendance.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON SIZE UNLIMITED
@plsql/upgrade/21_single_operator_schema.sql
@plsql/upgrade/23_operator_views.sql
@plsql/upgrade/24_operator_core_api.sql
@database/ddl/11_public_citizen_api.sql
@plsql/upgrade/25_operator_eligibility.sql
@plsql/upgrade/26_operator_workflow.sql
@plsql/upgrade/22_single_operator_api.sql
@plsql/upgrade/27_overnight_schedule.sql
@plsql/upgrade/28_overnight_transition.sql
@plsql/upgrade/30_multiple_current_officers.sql
@plsql/upgrade/31_citizen_availability_revision.sql
@plsql/upgrade/32_remove_unused_legacy_objects.sql
@plsql/upgrade/33_remove_legacy_intake.sql
-- Replacing the public and operational packages invalidates dependent objects.
EXEC DBMS_UTILITY.COMPILE_SCHEMA(schema=>USER,compile_all=>FALSE);
SELECT object_name,object_type,status FROM user_objects WHERE status<>'VALID';
SELECT name,type,line,position,text FROM user_errors;
DECLARE n NUMBER; BEGIN SELECT COUNT(*) INTO n FROM user_objects WHERE status='INVALID'; IF n<>0 THEN RAISE_APPLICATION_ERROR(-20895,'Resolve compilation errors before use.'); END IF; END;
/
