-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
-- Run as ABANY_EMPLOYEE. A prohibited zero-row statement must fail at privilege check.
WHENEVER SQLERROR CONTINUE
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME') FROM dual;
UPDATE cedrick_admin.officer_reference SET public_alias=public_alias WHERE 1=0;
ROLLBACK;
EXIT
