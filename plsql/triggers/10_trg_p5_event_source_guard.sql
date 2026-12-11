-- File: 10_trg_p5_event_source_guard.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Source consistency trigger (additional project safeguard)
-- Oracle 21c | Run as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- No COMMIT in stored subprograms; caller controls transactions.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

-- Optional but useful: one official event must not claim another source's officer.
-- This rule spans two tables and cannot be expressed by the existing independent FKs.
CREATE OR REPLACE TRIGGER trg_p5_event_source_guard
BEFORE INSERT OR UPDATE OF source_code,officer_id ON personnel_event
FOR EACH ROW
DECLARE
 v_officer_source officer_reference.source_code%TYPE;
BEGIN
 SELECT source_code INTO v_officer_source
 FROM officer_reference WHERE officer_id=:NEW.officer_id;
 IF v_officer_source<>:NEW.source_code THEN
  RAISE_APPLICATION_ERROR(-20880,'Personnel event source does not own the referenced officer.');
 END IF;
EXCEPTION
 WHEN NO_DATA_FOUND THEN
  RAISE_APPLICATION_ERROR(-20881,'Personnel event references an unknown officer.');
END trg_p5_event_source_guard;
/
SHOW ERRORS TRIGGER trg_p5_event_source_guard
