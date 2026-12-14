-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- C02: restore the derived cutoff from the existing authoritative pending inbox.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE
 v_count NUMBER;
BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN
  RAISE_APPLICATION_ERROR(-20895,'Wrong project schema or PDB.');
 END IF;
 SELECT mutex_id INTO v_count FROM p5_oper_lock WHERE mutex_id=1 FOR UPDATE;
 UPDATE officer_reference o SET pending_effective_at=(
  SELECT MIN(e.effective_at) FROM p5_feed_event e
  WHERE e.source_code=o.source_code AND e.external_ref=o.external_officer_ref AND e.state='PENDING');
 DBMS_OUTPUT.PUT_LINE('Pending-event cutoff backfill reconciled '||SQL%ROWCOUNT||' officer rows.');
END;
/
