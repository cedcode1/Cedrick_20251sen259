-- 11_citizen_flow_tests.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase IV: End-to-end DATABASE integration tests for citizen/authority workflows.
-- Run as CEDRICK_ADMIN in project PDB AFTER all geography, operational
-- tables, indexes, views, and PKG_ABANYERONDO have been built.
-- Real location IDs are used, but every officer, authority, shift and contact
-- is SYNTHETIC. No genuine worker data, personal phone or real duty created.
SET SERVEROUTPUT ON SIZE UNLIMITED
SET ECHO ON
SET LINESIZE 180
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL screenshots/phase5_phaseiv_citizen_flow_output.txt
SELECT USER AS connected_user, SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
 TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS captured_at FROM dual;

DECLARE
 v_sup NUMBER;
 v_officer_a NUMBER;
 v_officer_b NUMBER;
 v_post NUMBER;
 v_shift NUMBER;
 v_assignment_a NUMBER;
 v_assignment_b NUMBER;
 v_auto_created NUMBER;
 v_auto_missing NUMBER;
 v_cnt NUMBER;
 v_fallback CHAR(1);
 v_rows NUMBER;
 v_orig VARCHAR2(100);
 v_cell_id VARCHAR2(250);
 v_sector_id VARCHAR2(200);
 v_district_id VARCHAR2(160);
 v_cursor SYS_REFCURSOR;
 v_now TIMESTAMP WITH TIME ZONE := SYSTIMESTAMP;
 v_test_event VARCHAR2(100) := 'DEMO-SUSPEND-B';
 v_other_village VARCHAR2(100);
 v_other_post NUMBER;
 v_other_shift NUMBER;
 v_dummy NUMBER;
 r_post NUMBER; r_post_label VARCHAR2(150); r_contact NUMBER;
 r_label VARCHAR2(150); r_value VARCHAR2(100); r_type VARCHAR2(20);
 r_verified TIMESTAMP WITH TIME ZONE;
 PROCEDURE assert_it(p_true BOOLEAN,p_message VARCHAR2) IS
 BEGIN
   IF p_true IS NULL OR NOT p_true THEN
     RAISE_APPLICATION_ERROR(-20610,'FAIL: '||p_message);
   END IF;
   DBMS_OUTPUT.PUT_LINE('PASS: '||p_message);
 END;
 PROCEDURE lookup(p_level VARCHAR2,p_id VARCHAR2,p_expected NUMBER) IS
 BEGIN
   pkg_abanyerondo.search_contacts(p_level,p_id,'PHASE4_DEMO_CLIENT',
                                    v_cursor,v_cnt,v_fallback);
   v_rows:=0;
   LOOP
     FETCH v_cursor INTO r_post,r_post_label,r_contact,r_label,r_value,r_type,r_verified;
     EXIT WHEN v_cursor%NOTFOUND;
     v_rows:=v_rows+1;
   END LOOP;
   CLOSE v_cursor;
   assert_it(v_rows=v_cnt,'Fetched citizen rows match reported count');
   assert_it(v_cnt=p_expected,'Citizen '||p_level||' search: expected '||
             p_expected||' verified contact(s), actual '||v_cnt);
   assert_it(v_fallback=CASE WHEN p_expected=0 THEN 'Y' ELSE 'N' END,
             'Emergency fallback flag correct');
 END;
BEGIN
 SAVEPOINT phase4_demo_start;
 DBMS_OUTPUT.PUT_LINE('=== CITIZEN FIRST, SELF-ROLLBACK PHASE IV ACCEPTANCE TEST ===');
 DBMS_OUTPUT.PUT_LINE('Target PDB: '||SYS_CONTEXT('USERENV','CON_NAME'));
 assert_it(SYS_CONTEXT('USERENV','CON_NAME')='MON_20251SEN259_CEDRICK_AB_DB',
           'Connected to intended Phase III PDB');
 SELECT COUNT(*) INTO v_rows FROM village
  WHERE village_id IN ('village-11010102','village-11010103');
 assert_it(v_rows=2,'Two actual adjacent source villages exist');

 INSERT INTO personnel_source(source_code,source_label,last_success_at,max_age_minutes)
 VALUES('PHASE4_DEMO_SOURCE','Synthetic upstream personnel provider',SYSTIMESTAMP,1440);
 INSERT INTO authority_user(login_name,user_role)
 VALUES('PHASE4_DEMO_SUPERVISOR','SUPERVISOR') RETURNING user_id INTO v_sup;
 INSERT INTO officer_reference(source_code,external_officer_ref,public_alias,
 current_village_id,last_event_at,last_synced_at)
 VALUES('PHASE4_DEMO_SOURCE','FAKE-ONE','DEMO Officer A','village-11010102',
        SYSTIMESTAMP-NUMTODSINTERVAL(72,'HOUR'),SYSTIMESTAMP)
 RETURNING officer_id INTO v_officer_a;
 INSERT INTO officer_reference(source_code,external_officer_ref,public_alias,
 current_village_id,last_event_at,last_synced_at)
 VALUES('PHASE4_DEMO_SOURCE','FAKE-TWO','DEMO Officer B','village-11010103',
        SYSTIMESTAMP-NUMTODSINTERVAL(72,'HOUR'),SYSTIMESTAMP)
 RETURNING officer_id INTO v_officer_b;
 pkg_abanyerondo.apply_personnel_event('PHASE4_DEMO_SOURCE','DEMO-ENROLLED-A',
  v_officer_a,'ENROLLED',SYSTIMESTAMP-NUMTODSINTERVAL(24,'HOUR'),SYSTIMESTAMP);
 SELECT COUNT(*) INTO v_rows FROM personnel_event
  WHERE external_event_id='DEMO-ENROLLED-A' AND event_status='APPLIED';
 assert_it(v_rows=1,'Source-provisioned eligible officer enrollment recorded');
 INSERT INTO patrol_post(post_label,home_village_id)
 VALUES('DEMO PATROL POST - NOT A REAL SERVICE','village-11010102')
 RETURNING post_id INTO v_post;
 INSERT INTO post_coverage(post_id,village_id) VALUES(v_post,'village-11010102');
 INSERT INTO post_coverage(post_id,village_id) VALUES(v_post,'village-11010103');
 INSERT INTO duty_shift(shift_start,shift_end)
 VALUES(SYSTIMESTAMP-NUMTODSINTERVAL(20,'MINUTE'),
        SYSTIMESTAMP+NUMTODSINTERVAL(80,'MINUTE'))
 RETURNING shift_id INTO v_shift;
 INSERT INTO public_duty_contact(post_id,display_label,contact_value,channel_type)
 VALUES(v_post,'DEMO - NOT FOR ACTUAL EMERGENCIES','DEMO-NOT-A-REAL-NUMBER','SERVICE_PHONE');

 pkg_abanyerondo.save_home('PHASE4_DEMO_CLIENT','village-11010102');
 SELECT saved_village_id INTO v_orig FROM citizen_location_pref
 WHERE client_key='PHASE4_DEMO_CLIENT';
 assert_it(v_orig='village-11010102','Citizen saves home village');

 pkg_abanyerondo.generate_duty_plan(v_shift,v_auto_created,v_auto_missing);
 assert_it(v_auto_created=1 AND v_auto_missing=0,
   'Automatic generator selects one eligible officer for the patrol post.');
 SELECT assignment_id INTO v_assignment_a FROM duty_assignment
 WHERE shift_id=v_shift AND officer_id=v_officer_a AND assignment_origin='AUTO';
 lookup('VILLAGE','village-11010102',0); -- Automatically proposed not shown.
 BEGIN
  pkg_abanyerondo.supervisor_approve(v_assignment_a,0);
  RAISE_APPLICATION_ERROR(-20611,'Unauthorized supervisor succeeded');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE<>-20501 THEN RAISE; END IF;
  DBMS_OUTPUT.PUT_LINE('PASS: unauthorized supervisor rejected: '||SQLERRM);
 END;
 pkg_abanyerondo.supervisor_approve(v_assignment_a,v_sup);
 lookup('VILLAGE','village-11010102',0); -- Approved not arrived.
 pkg_abanyerondo.confirm_arrival(v_assignment_a,v_sup,'Y');
 lookup('VILLAGE','village-11010102',0); -- Present but contact NOT approved.
 UPDATE public_duty_contact SET approved_flag='Y', approved_by=v_sup,
   approved_at=SYSTIMESTAMP WHERE post_id=v_post;
 lookup('VILLAGE','village-11010102',1);
 -- Expired publication and stale per-officer source records must hide results.
 UPDATE public_duty_contact SET valid_until=SYSTIMESTAMP-NUMTODSINTERVAL(1,'MINUTE')
 WHERE post_id=v_post;
 lookup('VILLAGE','village-11010102',0);
 DBMS_OUTPUT.PUT_LINE('PASS: expired public contact is hidden');
 UPDATE public_duty_contact SET valid_until=NULL WHERE post_id=v_post;
 UPDATE officer_reference SET last_synced_at=SYSTIMESTAMP-NUMTODSINTERVAL(1500,'MINUTE')
 WHERE officer_id=v_officer_a;
 lookup('VILLAGE','village-11010102',0);
 DBMS_OUTPUT.PUT_LINE('PASS: stale individual officer record is hidden');
 UPDATE officer_reference SET last_synced_at=SYSTIMESTAMP WHERE officer_id=v_officer_a;
 lookup('VILLAGE','village-11010102',1);

 SAVEPOINT assignment_boundaries;
 INSERT INTO duty_shift(shift_start,shift_end)
 VALUES(SYSTIMESTAMP-NUMTODSINTERVAL(5,'MINUTE'),SYSTIMESTAMP+NUMTODSINTERVAL(60,'MINUTE'))
 RETURNING shift_id INTO v_other_shift;
 BEGIN
  pkg_abanyerondo.auto_assign(v_other_shift,v_officer_a,v_post,v_dummy);
  RAISE_APPLICATION_ERROR(-20612,'Overlapping assignment succeeded');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE<>-20513 THEN RAISE; END IF;
  DBMS_OUTPUT.PUT_LINE('PASS: overlapping assignment rejected: '||SQLERRM);
 END;
 SELECT MIN(v.village_id) INTO v_other_village FROM village v JOIN cell c ON c.cell_id=v.cell_id
 WHERE c.sector_id<>(SELECT c2.sector_id FROM village v2 JOIN cell c2 ON c2.cell_id=v2.cell_id
                    WHERE v2.village_id='village-11010102');
 INSERT INTO patrol_post(post_label,home_village_id)
 VALUES('DEMO OUTSIDE AUTHORIZED SECTOR',v_other_village) RETURNING post_id INTO v_other_post;
 INSERT INTO post_coverage(post_id,village_id) VALUES(v_other_post,v_other_village);
 BEGIN
  pkg_abanyerondo.auto_assign(v_other_shift,v_officer_b,v_other_post,v_dummy);
  RAISE_APPLICATION_ERROR(-20613,'Unauthorized sector assignment succeeded');
 EXCEPTION WHEN OTHERS THEN
  IF SQLCODE<>-20504 THEN RAISE; END IF;
  DBMS_OUTPUT.PUT_LINE('PASS: unauthorized sector assignment rejected: '||SQLERRM);
 END;
 INSERT INTO post_coverage(post_id,village_id) VALUES(v_post,v_other_village);
 lookup('VILLAGE',v_other_village,0);
 DBMS_OUTPUT.PUT_LINE('PASS: out-of-sector coverage cannot publish a contact');
 BEGIN
  pkg_abanyerondo.manual_replacement(v_assignment_a,-999,v_sup,
   'Synthetic invalid replacement must preserve original duty',v_dummy);
  RAISE_APPLICATION_ERROR(-20614,'Invalid replacement succeeded');
 EXCEPTION WHEN NO_DATA_FOUND THEN
  DBMS_OUTPUT.PUT_LINE('PASS: invalid replacement rejected: '||SQLERRM);
 END;
 SELECT COUNT(*) INTO v_rows FROM duty_assignment
 WHERE assignment_id=v_assignment_a AND assignment_status='ACTIVE' AND released_at IS NULL;
 assert_it(v_rows=1,'Failed replacement rolls back release of original officer');
 ROLLBACK TO assignment_boundaries;
 SELECT c.cell_id,c.sector_id,s.district_id
   INTO v_cell_id,v_sector_id,v_district_id
   FROM village v JOIN cell c ON c.cell_id=v.cell_id
   JOIN sector s ON s.sector_id=c.sector_id
   WHERE v.village_id='village-11010103';
 lookup('CELL',v_cell_id,1);
 lookup('SECTOR',v_sector_id,1);
 lookup('DISTRICT',v_district_id,1);
 lookup('VILLAGE','village-11010103',1); -- Different search location.
 SELECT saved_village_id INTO v_orig FROM citizen_location_pref WHERE client_key='PHASE4_DEMO_CLIENT';
 assert_it(v_orig='village-11010102','Searching another village DOES NOT overwrite saved home');

 -- Upstream silence makes results unavailable. No assumption of still on duty.
 UPDATE personnel_source SET last_success_at=SYSTIMESTAMP-NUMTODSINTERVAL(1500,'MINUTE')
  WHERE source_code='PHASE4_DEMO_SOURCE';
 lookup('VILLAGE','village-11010102',0);
 UPDATE personnel_source SET last_success_at=SYSTIMESTAMP
 WHERE source_code='PHASE4_DEMO_SOURCE';
 lookup('VILLAGE','village-11010102',1);

 -- Authorized family emergency: old duty released, replacement NOT active
 -- until the supervisor confirms their actual arrival.
 pkg_abanyerondo.manual_replacement(v_assignment_a,v_officer_b,v_sup,
   'Officer A family emergency, replacement approved.',v_assignment_b);
 lookup('VILLAGE','village-11010102',0);
 pkg_abanyerondo.confirm_arrival(v_assignment_b,v_sup,'Y');
 lookup('VILLAGE','village-11010102',1);
 SELECT COUNT(*) INTO v_rows FROM duty_change_log WHERE assignment_id=v_assignment_a
   AND new_status='RELEASED';
 assert_it(v_rows=1,'Emergency release recorded in duty change log');

 -- An official suspension comes from upstream; it is NOT an ABANYERONDO
 -- employment decision. Availability disappears immediately.
 pkg_abanyerondo.apply_personnel_event('PHASE4_DEMO_SOURCE',v_test_event,v_officer_b,
  'SUSPENDED',v_now-NUMTODSINTERVAL(10,'MINUTE'),v_now);
 lookup('VILLAGE','village-11010102',0);
 pkg_abanyerondo.apply_personnel_event('PHASE4_DEMO_SOURCE',v_test_event,v_officer_b,
  'SUSPENDED',v_now-NUMTODSINTERVAL(10,'MINUTE'),v_now);
 SELECT COUNT(*) INTO v_rows FROM personnel_event WHERE external_event_id=v_test_event
  AND source_code='PHASE4_DEMO_SOURCE';
 assert_it(v_rows=1,'Duplicate official event processed once (idempotency)');

 pkg_abanyerondo.apply_personnel_event('PHASE4_DEMO_SOURCE','DEMO-OLDER-TRANSFER',v_officer_b,
  'TRANSFERRED',SYSTIMESTAMP-NUMTODSINTERVAL(48,'HOUR'),
  SYSTIMESTAMP-NUMTODSINTERVAL(48,'HOUR'),'village-11010102');
 SELECT COUNT(*) INTO v_rows FROM personnel_event
  WHERE external_event_id='DEMO-OLDER-TRANSFER' AND event_status='STALE';
 assert_it(v_rows=1,'Late personnel event quarantined from current officer state');
 SELECT COUNT(*) INTO v_rows FROM officer_reference
  WHERE officer_id=v_officer_b AND eligibility_status='SUSPENDED';
 assert_it(v_rows=1,'Late transfer did not reactivate suspended officer');

 pkg_abanyerondo.apply_personnel_event('PHASE4_DEMO_SOURCE','DEMO-DISMISSED-B',v_officer_b,
  'DISMISSED',v_now-NUMTODSINTERVAL(5,'MINUTE'),v_now);
 SELECT COUNT(*) INTO v_rows FROM officer_reference
 WHERE officer_id=v_officer_b AND eligibility_status='DISMISSED';
 assert_it(v_rows=1,'Official dismissal recorded');
 lookup('VILLAGE','village-11010102',0);
 pkg_abanyerondo.apply_personnel_event('PHASE4_DEMO_SOURCE','DEMO-REINSTATED-B',v_officer_b,
  'REINSTATED',v_now-NUMTODSINTERVAL(4,'MINUTE'),v_now);
 SELECT COUNT(*) INTO v_rows FROM officer_reference
 WHERE officer_id=v_officer_b AND eligibility_status='ACTIVE';
 assert_it(v_rows=1,'Official reinstatement recorded');
 lookup('VILLAGE','village-11010102',0);
 DBMS_OUTPUT.PUT_LINE('PASS: reinstatement does not reactivate a cancelled duty');
 pkg_abanyerondo.apply_personnel_event('PHASE4_DEMO_SOURCE','DEMO-TRANSFER-A',v_officer_a,
  'TRANSFERRED',v_now-NUMTODSINTERVAL(3,'MINUTE'),v_now,v_other_village);
 SELECT COUNT(*) INTO v_rows FROM officer_reference
 WHERE officer_id=v_officer_a AND current_village_id=v_other_village;
 assert_it(v_rows=1,'New official transfer updates authorized location');

 SELECT COUNT(*) INTO v_rows FROM contact_lookup_audit WHERE client_key='PHASE4_DEMO_CLIENT';
 assert_it(v_rows>=10,'Citizen searches audited (including zero-result searches)');
 ROLLBACK TO phase4_demo_start; -- no fake officers/contact/service left behind
 DBMS_OUTPUT.PUT_LINE('PASS: all synthetic rows and audit lookups rolled back.');
 DBMS_OUTPUT.PUT_LINE('=== ALL CITIZEN / AUTHORITY INTEGRATION TESTS PASSED ===');
 DBMS_OUTPUT.PUT_LINE('Verified PDB: '||SYS_CONTEXT('USERENV','CON_NAME')||' at '||
  TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZH:TZM'));
EXCEPTION
 WHEN OTHERS THEN
   ROLLBACK TO phase4_demo_start;
   DBMS_OUTPUT.PUT_LINE('FAILED / ROLLED BACK: '||SQLERRM);
   RAISE;
END;
/
ROLLBACK;
SPOOL OFF
