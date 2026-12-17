-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- ABANYERONDO | Rollback-only automatic schedule acceptance on an isolated idle academic copy.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON SIZE UNLIMITED
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME'),SYSTIMESTAMP FROM dual;
DECLARE
 n NUMBER; v_mode CHAR(1); v_cell VARCHAR2(100); v_village VARCHAR2(100);
 v_source VARCHAR2(50):='P5_ROSTER_OPTEST_'||SUBSTR(RAWTOHEX(SYS_GUID()),1,12);
 v_payload CLOB; v_root JSON_OBJECT_T; v_officers JSON_ARRAY_T; v_row JSON_OBJECT_T;
 v_posts NUMBER; v_created NUMBER; v_updated NUMBER; v_absent NUMBER; v_replay CHAR(1);
 v_pending NUMBER; v_uncovered NUMBER; v_id NUMBER; v_first NUMBER; v_second NUMBER; v_other NUMBER; v_shift NUMBER;
 v_result NUMBER; v_ref VARCHAR2(100); v_rest NUMBER; v_rows SYS_REFCURSOR; v_total NUMBER;
 PROCEDURE expect(actual NUMBER,wanted NUMBER,description VARCHAR2) IS BEGIN
  IF actual<>wanted OR actual IS NULL THEN RAISE_APPLICATION_ERROR(-20879,description||': expected '||wanted||', actual '||actual); END IF;
  DBMS_OUTPUT.PUT_LINE('PASS '||description||' = '||actual);
 END;
 PROCEDURE load_roster(p_doc VARCHAR2,p_ago NUMBER) IS BEGIN
  v_root:=JSON_OBJECT_T(); v_root.put('source_code',v_source);v_root.put('document_id',p_doc);
  v_root.put('effective_at',TO_CHAR(SYS_EXTRACT_UTC(SYSTIMESTAMP)-NUMTODSINTERVAL(p_ago,'SECOND'),'YYYY-MM-DD"T"HH24:MI:SS')||'+00:00');
  v_officers:=JSON_ARRAY_T();
  FOR i IN 1..16 LOOP
   v_row:=JSON_OBJECT_T();v_row.put('external_ref','OP_'||i);v_row.put('public_alias','SYNTHETIC OPTEST '||i);
   v_row.put('village_id',v_village);v_row.put('status','ACTIVE');v_officers.append(v_row);
  END LOOP;
  v_root.put('officers',v_officers);v_payload:=v_root.to_clob();
  pkg_p5_workflow.import_roster('P5_WORKFLOW_ADMIN',v_payload,'N','N',v_created,v_updated,v_absent,v_replay);
 END;
BEGIN
 SAVEPOINT operator_fixture;
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN RAISE_APPLICATION_ERROR(-20895,'Wrong PDB/schema.'); END IF;
 SELECT operator_enabled,min_rest_minutes INTO v_mode,v_rest FROM p5_oper_lock WHERE mutex_id=1;
 SELECT COUNT(*) INTO n FROM officer_reference;
 IF v_mode<>'N' OR n<>0 THEN RAISE_APPLICATION_ERROR(-20879,'BLOCKED: use an isolated idle copy; do not delete national personnel.'); END IF;
 SELECT COUNT(*) INTO n FROM patrol_post WHERE auto_cell_id IS NOT NULL;expect(n,0,'No pre-existing automatic posts');
 SELECT COUNT(*) INTO n FROM duty_shift WHERE auto_day IS NOT NULL;expect(n,0,'No pre-existing automatic shifts');
 SELECT cell_id,village_id INTO v_cell,v_village FROM village ORDER BY village_id FETCH FIRST 1 ROW ONLY;
 pkg_p5_workflow.configure('P5_WORKFLOW_ADMIN','REST_MINUTES','0',NULL,v_result);
 pkg_p5_workflow.configure('P5_WORKFLOW_ADMIN','SOURCE',v_source,NULL,v_result);
 load_roster('OP_INITIAL',10);expect(v_created,16,'Sixteen synthetic fixture officers');
 pkg_abany_operator.setup(360,1080,1800,v_posts);expect(v_posts,1,'One cell duty point');
 pkg_abany_operator.setup(360,1080,1800,v_posts);expect(v_posts,0,'Repeated setup does not duplicate a post');
 pkg_abany_operator.run_schedule(v_created,v_pending,v_uncovered);
 expect(v_uncovered,0,'Current staffed cell covered');
 SELECT COUNT(DISTINCT assignment_id) INTO n FROM vw_verified_duty_contacts WHERE cell_id=v_cell;expect(n,2,'Two current officers listed without check-in');
 pkg_abany_operator.find_staff(v_cell,NULL,0,v_rows,v_total,'CURRENT'); CLOSE v_rows; expect(v_total,2,'Operator current-shift search');
 SELECT da.assignment_id,da.officer_id,da.shift_id INTO v_first,v_id,v_shift FROM duty_assignment da JOIN duty_shift s ON s.shift_id=da.shift_id JOIN patrol_post p ON p.post_id=da.post_id WHERE p.auto_cell_id=v_cell AND s.shift_start<=SYSTIMESTAMP AND s.shift_end>SYSTIMESTAMP AND da.assignment_status='APPROVED' ORDER BY da.assignment_id FETCH FIRST 1 ROW ONLY;
 SELECT assignment_id INTO v_other FROM duty_assignment WHERE shift_id=v_shift AND assignment_status='APPROVED' AND assignment_id<>v_first;
 SELECT COUNT(*) INTO n FROM duty_attendance WHERE assignment_id IN (SELECT da.assignment_id FROM duty_assignment da JOIN duty_shift s ON s.shift_id=da.shift_id WHERE s.auto_day IS NOT NULL);expect(n,0,'No fabricated attendance');
 SELECT COUNT(*) INTO n FROM vw_verified_duty_contacts WHERE cell_id=v_cell AND last_verified_at IS NOT NULL;expect(n,0,'No physical-verification timestamp for schedule');
 SELECT COUNT(*) INTO n FROM (SELECT s.auto_day,da.officer_id FROM duty_assignment da JOIN duty_shift s ON s.shift_id=da.shift_id WHERE s.auto_day IS NOT NULL AND da.assignment_status='APPROVED' GROUP BY s.auto_day,da.officer_id HAVING COUNT(DISTINCT s.auto_slot)>1);expect(n,0,'Morning and evening use distinct officers');
 pkg_abany_operator.report_availability(v_id,'Y','Credible synthetic local report');
 SELECT COUNT(*) INTO n FROM vw_verified_duty_contacts WHERE cell_id=v_cell;expect(n,1,'Hold hides only the reported officer before recovery');
 pkg_abany_operator.find_staff(v_cell,NULL,0,v_rows,v_total,'CURRENT'); CLOSE v_rows; expect(v_total,1,'Current view excludes held officer');
 pkg_abany_operator.find_staff(v_cell,NULL,0,v_rows,v_total,'HELD'); CLOSE v_rows; expect(v_total,1,'Reported unavailable view contains held officer');
 SELECT COUNT(*) INTO n FROM officer_reference WHERE officer_id=v_id AND eligibility_status='ACTIVE' AND reported_unavailable_at IS NOT NULL;expect(n,1,'Official status remains separate');
 load_roster('OP_REFRESH',2);expect(v_updated,16,'Ordinary roster replacement retained all staff');
 SELECT COUNT(*) INTO n FROM officer_reference WHERE officer_id=v_id AND reported_unavailable_at IS NOT NULL;expect(n,1,'Hold survives roster replacement');
 pkg_abany_operator.run_schedule(v_created,v_pending,v_uncovered);
 SELECT da.assignment_id INTO v_second FROM duty_assignment da WHERE da.shift_id=v_shift AND da.assignment_status='APPROVED' AND da.officer_id<>v_id AND da.assignment_id<>v_other FETCH FIRST 1 ROW ONLY;
 SELECT COUNT(DISTINCT assignment_id) INTO n FROM vw_verified_duty_contacts WHERE cell_id=v_cell AND assignment_id=v_second;expect(n,1,'Replacement listed automatically');
 pkg_abany_operator.report_availability(v_id,'N','Credible synthetic return report');
 SELECT COUNT(*) INTO n FROM duty_assignment WHERE assignment_id=v_first AND assignment_status='RELEASED';expect(n,1,'Restoring hold does not resurrect old duty');
 FOR r IN (SELECT officer_id FROM officer_reference WHERE source_code=v_source AND reported_unavailable_at IS NULL) LOOP
  pkg_abany_operator.report_availability(r.officer_id,'Y','Synthetic no-candidate acceptance');
 END LOOP;
 pkg_abany_operator.run_schedule(v_created,v_pending,v_uncovered);
 SELECT COUNT(*) INTO n FROM vw_verified_duty_contacts WHERE cell_id=v_cell;expect(n,0,'No candidate means no listed contact');
 IF v_uncovered<1 THEN RAISE_APPLICATION_ERROR(-20879,'Expected uncovered cell'); END IF;
 SELECT COUNT(*) INTO n FROM duty_attendance WHERE assignment_id IN (SELECT da.assignment_id FROM duty_assignment da JOIN duty_shift s ON s.shift_id=da.shift_id WHERE s.auto_day IS NOT NULL);expect(n,0,'No attendance after replacement and release');
 ROLLBACK TO operator_fixture;
 SELECT COUNT(*) INTO n FROM officer_reference WHERE source_code=v_source;expect(n,0,'Fixture rollback');
 DBMS_OUTPUT.PUT_LINE('PASS single-operator scheduling and availability; durable Phase VI policy audit intentionally remains.');
EXCEPTION WHEN OTHERS THEN ROLLBACK;RAISE;
END;
/
