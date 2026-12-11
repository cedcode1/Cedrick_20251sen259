-- File: 07_pr_p5_prepare_plan.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Automatic hybrid-duty plan
-- Oracle 21c | Run as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- No COMMIT in stored subprograms; caller controls transactions.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

CREATE OR REPLACE PROCEDURE pr_p5_prepare_plan(
 p_shift_id IN duty_shift.shift_id%TYPE,
 p_created OUT NUMBER,
 p_uncovered OUT NUMBER
) AUTHID DEFINER IS
 v_created PLS_INTEGER;
 v_uncovered PLS_INTEGER;
BEGIN
 SAVEPOINT p5_plan_work;
 pkg_abanyerondo.generate_duty_plan(p_shift_id,v_created,v_uncovered);
 p_created:=v_created;
 p_uncovered:=v_uncovered;
 -- Proposed assignments remain invisible to citizens until confirmed.
EXCEPTION
 WHEN OTHERS THEN
  ROLLBACK TO p5_plan_work;
  IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
  RAISE_APPLICATION_ERROR(-20841,'Could not prepare duty plan; previous state retained.',TRUE);
END pr_p5_prepare_plan;
/
SHOW ERRORS PROCEDURE pr_p5_prepare_plan
