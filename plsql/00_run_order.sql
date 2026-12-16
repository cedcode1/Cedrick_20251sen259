-- File: 00_run_order.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Ordered compile and verification entry point
-- Oracle 21c | Execute as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 190
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

-- Run from repository root. Additive roster migration; no DROP or geography changes.
-- SQL*Plus/SQLcl convention: an @ nested script starts relative to the caller cwd.
SELECT USER AS connected_user, SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
 TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS checked_at FROM dual;
DECLARE v_pdb VARCHAR2(128);
BEGIN
 v_pdb:=SYS_CONTEXT('USERENV','CON_NAME');
 IF v_pdb<>'MON_20251SEN259_CEDRICK_AB_DB' OR USER<>'CEDRICK_ADMIN' THEN
   RAISE_APPLICATION_ERROR(-20895,'Stop: connect as CEDRICK_ADMIN in project PDB.');
 END IF;
END;
/
-- Reviewed additive upgrade: DDL commits; use a backup and no open transactions.
@plsql/upgrade/15_roster_schema.sql
@plsql/upgrade/16_workflow_schema.sql
@plsql/upgrade/19_pending_event_backfill.sql
@plsql/upgrade/21_single_operator_schema.sql
@database/ddl/08_operational_views.sql
@database/ddl/09_operational_api.sql
@database/ddl/11_public_citizen_api.sql
@plsql/packages/01_pkg_p5_personnel_intake.sql
@plsql/functions/02_fn_p5_officer_eligible.sql
@plsql/functions/03_fn_p5_post_covers.sql
@plsql/functions/04_fn_p5_village_contact_count.sql
@plsql/functions/05_fn_p5_shift_minutes_left.sql
@plsql/procedures/06_pr_p5_enroll_one.sql
@plsql/procedures/07_pr_p5_prepare_plan.sql
@plsql/procedures/08_pr_p5_confirm_attendance.sql
@plsql/procedures/09_pr_p5_release_duty.sql
@plsql/triggers/10_trg_p5_event_source_guard.sql
@plsql/packages/15_pkg_p5_roster.sql
@plsql/upgrade/17_workflow_api.sql
@plsql/upgrade/22_single_operator_api.sql
@tests/phase5/04_verify_compilation.sql
@tests/phase5/08_verify_roster_objects.sql
@tests/phase5/11_verify_workflow_schema.sql
PROMPT Phase V scripts attempted: inspect USER_ERRORS and only proceed when VALID.
