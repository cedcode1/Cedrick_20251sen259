-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- OPTIONAL one-time provisioning, existing PDB owner with CREATE USER privilege.
SET ECHO OFF
SET VERIFY OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE n NUMBER; BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN RAISE_APPLICATION_ERROR(-20895,'Wrong PDB/schema'); END IF;
 SELECT COUNT(*) INTO n FROM all_users WHERE username IN ('ABANY_EMPLOYEE','ABANY_P6_TEST');
 IF n<>0 THEN RAISE_APPLICATION_ERROR(-20762,'Phase VI accounts already exist; inspect grants, do not reset them.'); END IF;
END;
/
ACCEPT employee_password CHAR PROMPT 'Private random alphanumeric employee password (max 30 chars): ' HIDE
ACCEPT test_password CHAR PROMPT 'Different private random alphanumeric test password (max 30 chars): ' HIDE
CREATE USER abany_employee IDENTIFIED BY "&&employee_password" DEFAULT TABLESPACE abany_data TEMPORARY TABLESPACE abany_temp;
CREATE USER abany_p6_test IDENTIFIED BY "&&test_password" DEFAULT TABLESPACE abany_data TEMPORARY TABLESPACE abany_temp;
UNDEFINE employee_password
UNDEFINE test_password
GRANT CREATE SESSION TO abany_employee, abany_p6_test;
GRANT SELECT,INSERT,UPDATE,DELETE ON p6_employee_draft_posts TO abany_employee,abany_p6_test;
-- Oracle sequence defaults can require SELECT on the sequence for a non-owner insert.
GRANT SELECT ON seq_post TO abany_employee,abany_p6_test;
GRANT EXECUTE ON pkg_p6_test_clock TO abany_p6_test;
PROMPT Only test account can simulate date; lock it after evidence collection.
