-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
set lines 220 pages 100
select user,sys_context('USERENV','CON_NAME') pdb from dual;
select policy_name,entity_name,success,failure from audit_unified_enabled_policies where policy_name='P6_EMP_FAILED_DML';
select policy_name from audit_unified_policies where policy_name='P6_EMP_FAILED_DML';
select privilege from session_privs where privilege like '%AUDIT%';
select count(*) failed_employee_events from unified_audit_trail where dbusername in ('ABANY_EMPLOYEE','ABANY_P6_TEST') and return_code<>0;
select to_char(event_timestamp,'YYYY-MM-DD HH24:MI:SS') event_time,dbusername,action_name,object_name,return_code,unified_audit_policies from unified_audit_trail where dbusername='ABANY_EMPLOYEE' and unified_audit_policies like '%P6_EMP_FAILED_DML%' and return_code<>0 order by event_timestamp desc fetch first 5 rows only;
select username,account_status from dba_users where username in ('CEDRICK_ADMIN','ABANY_AUTH_ADMIN','ABANY_AUTH_SUP','ABANY_WEB','ABANY_EMPLOYEE','ABANY_P6_TEST') order by username;
select username,password_change_date from dba_users where username in ('CEDRICK_ADMIN','ABANY_AUTH_ADMIN','ABANY_AUTH_SUP','ABANY_WEB','ABANY_EMPLOYEE','ABANY_P6_TEST') order by username;
exit
