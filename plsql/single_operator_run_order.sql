-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO | Owner-approved single operator; scheduled duty is NOT attendance.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON SIZE UNLIMITED
@plsql/upgrade/21_single_operator_schema.sql
@database/ddl/08_operational_views.sql
@database/ddl/09_operational_api.sql
@database/ddl/11_public_citizen_api.sql
@plsql/functions/02_fn_p5_officer_eligible.sql
@plsql/upgrade/17_workflow_api.sql
@plsql/upgrade/22_single_operator_api.sql
SELECT object_name,object_type,status FROM user_objects WHERE status<>'VALID';
SELECT name,type,line,position,text FROM user_errors;
DECLARE n NUMBER; BEGIN SELECT COUNT(*) INTO n FROM user_objects WHERE status='INVALID'; IF n<>0 THEN RAISE_APPLICATION_ERROR(-20895,'Resolve compilation errors before use.'); END IF; END;
/
