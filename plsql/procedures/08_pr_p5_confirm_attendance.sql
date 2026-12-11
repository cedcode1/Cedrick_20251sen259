-- File: 08_pr_p5_confirm_attendance.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Supervisor confirms attendance
-- Oracle 21c | Run as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- No COMMIT in stored subprograms; caller controls transactions.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

CREATE OR REPLACE PROCEDURE pr_p5_confirm_attendance(
 p_assignment_id IN duty_assignment.assignment_id%TYPE,
 p_supervisor_id IN authority_user.user_id%TYPE,
 p_present IN CHAR,
 p_new_status OUT duty_assignment.assignment_status%TYPE
) AUTHID DEFINER IS
BEGIN
 SAVEPOINT p5_attendance_work;
 pkg_abanyerondo.confirm_arrival(p_assignment_id,p_supervisor_id,p_present);
 SELECT assignment_status INTO p_new_status FROM duty_assignment
  WHERE assignment_id=p_assignment_id;
EXCEPTION
 WHEN OTHERS THEN
  ROLLBACK TO p5_attendance_work;
  IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
  RAISE_APPLICATION_ERROR(-20842,'Attendance could not be confirmed; no partial update retained.',TRUE);
END pr_p5_confirm_attendance;
/
SHOW ERRORS PROCEDURE pr_p5_confirm_attendance
