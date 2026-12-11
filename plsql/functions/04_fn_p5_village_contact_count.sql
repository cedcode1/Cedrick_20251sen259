-- File: 04_fn_p5_village_contact_count.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Verified citizen contact count
-- Oracle 21c | Run as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- No COMMIT in stored subprograms; caller controls transactions.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

CREATE OR REPLACE FUNCTION fn_p5_village_contact_count(
 p_village_id IN village.village_id%TYPE
) RETURN NUMBER AUTHID DEFINER IS
 v_exists PLS_INTEGER;
 v_count PLS_INTEGER;
BEGIN
 IF p_village_id IS NULL THEN RAISE_APPLICATION_ERROR(-20826,'Village is required.'); END IF;
 SELECT COUNT(*) INTO v_exists FROM village WHERE village_id=p_village_id;
 IF v_exists=0 THEN RAISE_APPLICATION_ERROR(-20827,'Unknown village.'); END IF;
 SELECT COUNT(DISTINCT contact_id) INTO v_count
  FROM vw_verified_duty_contacts WHERE coverage_village_id=p_village_id;
 RETURN v_count; -- zero is a genuine fallback condition, not an error
EXCEPTION
 WHEN OTHERS THEN
  IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
  RAISE_APPLICATION_ERROR(-20828,'Verified contacts could not be counted.',TRUE);
END fn_p5_village_contact_count;
/
SHOW ERRORS FUNCTION fn_p5_village_contact_count
