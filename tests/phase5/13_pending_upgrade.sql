-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- C02 populated predecessor simulation uses the existing inbox with absent derived cutoffs.
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL screenshots/phase5_hardening_pending_upgrade.txt
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME'),SYSTIMESTAMP FROM dual;
SAVEPOINT pending_upgrade_fixture;
DECLARE
 v_now TIMESTAMP WITH TIME ZONE:=SYSTIMESTAMP;
BEGIN
 INSERT INTO personnel_source(source_code,source_label,last_success_at) VALUES('P5_ROSTER_C02_MIG','SYNTHETIC populated upgrade',v_now);
 FOR i IN 1..2 LOOP
  INSERT INTO officer_reference(source_code,external_officer_ref,public_alias,current_village_id,eligibility_status,last_event_at,last_synced_at)
  VALUES('P5_ROSTER_C02_MIG',TO_CHAR(i),'SYNTHETIC upgrade '||i,'village-11010102','ACTIVE',v_now-NUMTODSINTERVAL(10,'MINUTE'),v_now);
  INSERT INTO p5_feed_event(source_code,message_id,external_ref,event_kind,effective_at,occurred_at,payload,received_by)
   VALUES('P5_ROSTER_C02_MIG','FIRST_'||i,TO_CHAR(i),'SUSPENDED',v_now+NUMTODSINTERVAL(CASE WHEN i=1 THEN -1 ELSE 10 END,'MINUTE'),v_now,'{}','C02_UPGRADE_FIXTURE');
  INSERT INTO p5_feed_event(source_code,message_id,external_ref,event_kind,effective_at,occurred_at,payload,received_by)
   VALUES('P5_ROSTER_C02_MIG','LATER_'||i,TO_CHAR(i),'DISMISSED',v_now+NUMTODSINTERVAL(20,'MINUTE'),v_now,'{}','C02_UPGRADE_FIXTURE');
 END LOOP;
END;
/
@plsql/upgrade/19_pending_event_backfill.sql
@plsql/upgrade/19_pending_event_backfill.sql
DECLARE
 v_n NUMBER; v_officer NUMBER;
BEGIN
 SELECT COUNT(*) INTO v_n FROM officer_reference o WHERE source_code='P5_ROSTER_C02_MIG'
  AND pending_effective_at=(SELECT MIN(effective_at) FROM p5_feed_event e WHERE e.source_code=o.source_code AND e.external_ref=o.external_officer_ref AND state='PENDING');
 IF v_n<>2 THEN RAISE_APPLICATION_ERROR(-20901,'FAIL: Populated predecessor cutoffs missing or wrong'); END IF;
 SELECT officer_id INTO v_officer FROM officer_reference WHERE source_code='P5_ROSTER_C02_MIG' AND external_officer_ref='1';
 IF fn_p5_officer_eligible(v_officer)<>0 THEN RAISE_APPLICATION_ERROR(-20901,'FAIL: Due event officer remained eligible with worker stopped'); END IF;
 SELECT officer_id INTO v_officer FROM officer_reference WHERE source_code='P5_ROSTER_C02_MIG' AND external_officer_ref='2';
 IF fn_p5_officer_eligible(v_officer)<>1 THEN RAISE_APPLICATION_ERROR(-20901,'FAIL: Future event prematurely hid officer'); END IF;
 DBMS_OUTPUT.PUT_LINE('PASS: Populated upgrade, earliest of multiple pending events, due hide, future eligibility and repeated backfill');
 UPDATE p5_feed_event SET state='STALE' WHERE source_code='P5_ROSTER_C02_MIG' AND message_id LIKE 'FIRST_%';
END;
/
@plsql/upgrade/19_pending_event_backfill.sql
DECLARE v_n NUMBER; BEGIN
 SELECT COUNT(*) INTO v_n FROM officer_reference o WHERE source_code='P5_ROSTER_C02_MIG'
  AND pending_effective_at=(SELECT effective_at FROM p5_feed_event e WHERE e.source_code=o.source_code AND e.external_ref=o.external_officer_ref AND message_id='LATER_'||o.external_officer_ref);
 IF v_n<>2 THEN RAISE_APPLICATION_ERROR(-20901,'FAIL: Superseded pending event cutoff persisted'); END IF;
 DBMS_OUTPUT.PUT_LINE('PASS: Supersession leaves the next applicable pending cutoff');
END;
/
ROLLBACK TO pending_upgrade_fixture;
SPOOL OFF
