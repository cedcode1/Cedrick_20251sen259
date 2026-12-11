-- File: 09_pr_p5_release_duty.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Emergency release with status output
-- Oracle 21c | Run as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- No COMMIT in stored subprograms; caller controls transactions.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

CREATE OR REPLACE PROCEDURE pr_p5_release_duty(
 p_assignment_id IN duty_assignment.assignment_id%TYPE,
 p_supervisor_id IN authority_user.user_id%TYPE,
 p_reason IN duty_change_log.change_reason%TYPE,
 p_new_status OUT duty_assignment.assignment_status%TYPE
) AUTHID DEFINER IS
BEGIN
 SAVEPOINT p5_release_work;
 pkg_abanyerondo.emergency_release(p_assignment_id,p_supervisor_id,p_reason);
 SELECT assignment_status INTO p_new_status FROM duty_assignment
  WHERE assignment_id=p_assignment_id;
EXCEPTION
 WHEN OTHERS THEN
  ROLLBACK TO p5_release_work;
  IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
  RAISE_APPLICATION_ERROR(-20843,'Duty release failed; assignment not partially changed.',TRUE);
END pr_p5_release_duty;
/
SHOW ERRORS PROCEDURE pr_p5_release_duty
