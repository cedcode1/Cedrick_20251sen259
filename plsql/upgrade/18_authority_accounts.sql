-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- OPTIONAL one-time local academic authority account provisioning.
-- Oracle Database 21c limits database passwords to 30 bytes. Use two DIFFERENT random alphanumeric 30-character passwords.
-- No password stored in repository. Do not rerun to reset an existing account.
SET ECHO OFF
SET VERIFY OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE n NUMBER; BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN RAISE_APPLICATION_ERROR(-20895,'Wrong PDB/schema'); END IF;
 SELECT COUNT(*) INTO n FROM user_objects WHERE object_name='PKG_P5_WORKFLOW' AND status='VALID' AND object_type IN ('PACKAGE','PACKAGE BODY');
 IF n<>2 THEN RAISE_APPLICATION_ERROR(-20895,'Compile workflow API before provisioning.'); END IF;
 SELECT COUNT(*) INTO n FROM all_users WHERE username IN ('ABANY_AUTH_ADMIN','ABANY_AUTH_SUP');
 IF n<>0 THEN RAISE_APPLICATION_ERROR(-20895,'Authority account exists. Inspect grants and do not reset automatically.'); END IF;
END;
/
ACCEPT auth_admin_password CHAR PROMPT 'Random alphanumeric authority ADMIN database password (max 30 chars): ' HIDE
ACCEPT auth_sup_password CHAR PROMPT 'Different random alphanumeric authority SUPERVISOR database password (max 30 chars): ' HIDE
CREATE USER abany_auth_admin IDENTIFIED BY "&&auth_admin_password" DEFAULT TABLESPACE abany_data TEMPORARY TABLESPACE abany_temp;
CREATE USER abany_auth_sup IDENTIFIED BY "&&auth_sup_password" DEFAULT TABLESPACE abany_data TEMPORARY TABLESPACE abany_temp;
UNDEFINE auth_admin_password
UNDEFINE auth_sup_password
GRANT CREATE SESSION TO abany_auth_admin;
GRANT CREATE SESSION TO abany_auth_sup;
GRANT EXECUTE ON pkg_p5_workflow TO abany_auth_admin;
GRANT EXECUTE ON pkg_p5_workflow TO abany_auth_sup;
MERGE INTO authority_user a USING (SELECT 'P5_WORKFLOW_ADMIN' login_name,'ADMIN' user_role FROM dual UNION ALL SELECT 'P5_WORKFLOW_SUPERVISOR','SUPERVISOR' FROM dual) s
 ON (a.login_name=s.login_name) WHEN NOT MATCHED THEN INSERT(login_name,user_role) VALUES(s.login_name,s.user_role);
COMMIT;
PROMPT Inspect actual login and privileges of both accounts. No direct table SELECT/DML or citizen authority grant.
