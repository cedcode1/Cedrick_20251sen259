-- File: 06_pr_p5_enroll_one.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: First-time synthetic officer enrollment; IN, OUT and IN OUT
-- Oracle 21c | Run as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- No COMMIT in stored subprograms; caller controls transactions.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

CREATE OR REPLACE PROCEDURE pr_p5_enroll_one(
 p_source_code IN personnel_source.source_code%TYPE,
 p_external_ref IN officer_reference.external_officer_ref%TYPE,
 p_alias IN OUT officer_reference.public_alias%TYPE,
 p_village_id IN village.village_id%TYPE,
 p_external_event_id IN personnel_event.external_event_id%TYPE,
 p_effective_at IN TIMESTAMP WITH TIME ZONE,
 p_officer_id OUT officer_reference.officer_id%TYPE
) AUTHID DEFINER IS
 v_rows pkg_p5_personnel_intake.t_input_rows;
 v_created PLS_INTEGER;
 v_skipped PLS_INTEGER;
 v_normalized officer_reference.public_alias%TYPE;
BEGIN
 SAVEPOINT p5_single_enroll;
 v_normalized:=TRIM(p_alias);
 v_rows(1).external_ref:=p_external_ref;
 v_rows(1).public_alias:=v_normalized;
 v_rows(1).village_id:=p_village_id;
 v_rows(1).external_event_id:=p_external_event_id;
 v_rows(1).effective_at:=p_effective_at;
 pkg_p5_personnel_intake.import_demo_batch(p_source_code,v_rows,v_created,v_skipped);
 SELECT officer_id,public_alias INTO p_officer_id,p_alias FROM officer_reference
  WHERE source_code=p_source_code AND external_officer_ref=TRIM(p_external_ref);
 -- IN OUT returns the actual stored alias, including for idempotently skipped imports.
EXCEPTION
 WHEN OTHERS THEN
  ROLLBACK TO p5_single_enroll;
  IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
  RAISE_APPLICATION_ERROR(-20840,'Officer enrollment failed; no partial changes retained.',TRUE);
END pr_p5_enroll_one;
/
SHOW ERRORS PROCEDURE pr_p5_enroll_one
