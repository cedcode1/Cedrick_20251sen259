-- File: 02_fn_p5_officer_eligible.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: External eligibility check
-- Oracle 21c | Run as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- No COMMIT in stored subprograms; caller controls transactions.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

CREATE OR REPLACE FUNCTION fn_p5_officer_eligible(
 p_officer_id IN officer_reference.officer_id%TYPE
) RETURN NUMBER AUTHID DEFINER IS
 v_exists PLS_INTEGER;
 v_valid PLS_INTEGER;
BEGIN
 IF p_officer_id IS NULL THEN
   RAISE_APPLICATION_ERROR(-20820,'Officer ID is required.');
 END IF;
 SELECT COUNT(*) INTO v_exists FROM officer_reference WHERE officer_id=p_officer_id;
 IF v_exists=0 THEN RAISE_APPLICATION_ERROR(-20821,'Officer reference not found.'); END IF;
 SELECT COUNT(*) INTO v_valid FROM officer_reference o
 JOIN personnel_source s ON s.source_code=o.source_code
 WHERE o.officer_id=p_officer_id AND o.eligibility_status='ACTIVE' AND o.roster_present_flag='Y' AND o.reported_unavailable_at IS NULL
   AND (o.pending_effective_at IS NULL OR o.pending_effective_at>SYSTIMESTAMP)
   AND o.last_event_at<=SYSTIMESTAMP AND o.last_synced_at<=SYSTIMESTAMP AND s.last_success_at<=SYSTIMESTAMP
   AND s.enabled_flag='Y' AND s.last_success_at IS NOT NULL
   AND s.last_success_at>=SYSTIMESTAMP-NUMTODSINTERVAL(s.max_age_minutes,'MINUTE')
   AND o.last_synced_at>=SYSTIMESTAMP-NUMTODSINTERVAL(s.max_age_minutes,'MINUTE');
 RETURN CASE WHEN v_valid>0 THEN 1 ELSE 0 END;
EXCEPTION
 WHEN OTHERS THEN
  IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
  RAISE_APPLICATION_ERROR(-20822,'Unable to verify personnel eligibility.',TRUE);
END fn_p5_officer_eligible;
/
SHOW ERRORS FUNCTION fn_p5_officer_eligible
