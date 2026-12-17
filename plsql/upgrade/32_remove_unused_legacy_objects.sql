-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
-- Remove only unreferenced legacy routines and reporting views.
-- Their original definitions are preserved in plsql/archive/legacy_phase5_and_reporting_restore.sql.
-- No tables, data, audit history, indexes, triggers or grants are removed.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE
 TYPE item IS RECORD (kind VARCHAR2(20),name VARCHAR2(128));
 TYPE items IS TABLE OF item;
 list items:=items(
  item('PROCEDURE','PR_P5_CONFIRM_ATTENDANCE'),item('PROCEDURE','PR_P5_ENROLL_ONE'),
  item('PROCEDURE','PR_P5_PREPARE_PLAN'),item('PROCEDURE','PR_P5_RELEASE_DUTY'),
  item('FUNCTION','FN_P5_POST_COVERS'),item('FUNCTION','FN_P5_SHIFT_MINUTES_LEFT'),
  item('FUNCTION','FN_P5_VILLAGE_CONTACT_COUNT'),item('VIEW','VW_ACTIVE_COVERAGE_SUMMARY'),
  item('VIEW','VW_SUPERVISOR_DUTY_PLAN'),item('VIEW','VW_DISTRICT_COUNTS'),
  item('VIEW','P6_UPCOMING_HOLIDAYS'),item('VIEW','VW_PUBLIC_VILLAGES'),item('VIEW','VW_VILLAGE_LOCATION'));
 n NUMBER;
BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN
  RAISE_APPLICATION_ERROR(-20895,'Wrong PDB or schema'); END IF;
 -- Check the entire list before issuing any DDL. Oracle DDL commits automatically.
 FOR i IN 1..list.COUNT LOOP
  SELECT COUNT(*) INTO n FROM user_dependencies WHERE referenced_name=list(i).name AND name<>list(i).name;
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20895,'Dependent object: '||list(i).name); END IF;
  SELECT COUNT(*) INTO n FROM user_tab_privs WHERE table_name=list(i).name;
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20895,'Granted object: '||list(i).name); END IF;
 END LOOP;
 FOR i IN 1..list.COUNT LOOP
  SELECT COUNT(*) INTO n FROM user_objects WHERE object_name=list(i).name AND object_type=list(i).kind;
  IF n=1 THEN EXECUTE IMMEDIATE 'DROP '||list(i).kind||' '||DBMS_ASSERT.SIMPLE_SQL_NAME(list(i).name); END IF;
 END LOOP;
END;
/
