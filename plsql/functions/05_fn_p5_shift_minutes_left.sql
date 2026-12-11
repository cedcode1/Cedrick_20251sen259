-- File: 05_fn_p5_shift_minutes_left.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Time remaining in a shift
-- Oracle 21c | Run as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- No COMMIT in stored subprograms; caller controls transactions.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

CREATE OR REPLACE FUNCTION fn_p5_shift_minutes_left(
 p_shift_id IN duty_shift.shift_id%TYPE
) RETURN NUMBER AUTHID DEFINER IS
 v_start duty_shift.shift_start%TYPE;
 v_end duty_shift.shift_end%TYPE;
 v_minutes NUMBER;
BEGIN
 IF p_shift_id IS NULL THEN RAISE_APPLICATION_ERROR(-20829,'Shift ID is required.'); END IF;
 SELECT shift_start,shift_end INTO v_start,v_end
 FROM duty_shift WHERE shift_id=p_shift_id;
 IF SYSTIMESTAMP<v_start THEN RETURN 0; END IF; -- not on duty yet
 -- UTC comparison handles midnight rollovers; rounded to one decimal minute.
 v_minutes:=(CAST((v_end AT TIME ZONE 'UTC') AS DATE)-
             CAST((SYSTIMESTAMP AT TIME ZONE 'UTC') AS DATE))*1440;
 RETURN ROUND(GREATEST(0,v_minutes),1);
EXCEPTION
 WHEN NO_DATA_FOUND THEN RAISE_APPLICATION_ERROR(-20830,'Shift was not found.');
 WHEN OTHERS THEN
  IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
  RAISE_APPLICATION_ERROR(-20831,'Could not calculate remaining shift time.',TRUE);
END fn_p5_shift_minutes_left;
/
SHOW ERRORS FUNCTION fn_p5_shift_minutes_left
