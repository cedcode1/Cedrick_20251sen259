-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SELECT USER AS connected_user,SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,SYSTIMESTAMP FROM dual;
SELECT object_name,object_type,status FROM user_objects WHERE object_name LIKE 'TRG_P6_%' OR object_name LIKE 'PKG_P6_%' OR object_name LIKE 'FN_P6_%' OR object_name IN ('HOLIDAYS','P6_DML_AUDIT','P6_UPCOMING_HOLIDAYS','P6_EMPLOYEE_DRAFT_POSTS') ORDER BY object_type,object_name;
SELECT name,type,line,position,text FROM user_errors WHERE name LIKE '%P6_%';
DECLARE n NUMBER; BEGIN
 SELECT COUNT(*) INTO n FROM user_triggers WHERE trigger_name LIKE 'TRG_P6_%' AND status='ENABLED';
 IF n<>26 THEN RAISE_APPLICATION_ERROR(-20762,'Missing Phase VI protected table trigger'); END IF;
 SELECT COUNT(*) INTO n FROM user_objects WHERE (object_name LIKE 'TRG_P6_%' OR object_name LIKE 'PKG_P6_%' OR object_name LIKE 'FN_P6_%' OR object_name IN ('P6_UPCOMING_HOLIDAYS','P6_EMPLOYEE_DRAFT_POSTS')) AND status<>'VALID';
 IF n<>0 THEN RAISE_APPLICATION_ERROR(-20762,'Phase VI objects invalid'); END IF;
END;
/
