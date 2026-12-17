-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
-- Legacy package definitions for historical tests.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
CREATE OR REPLACE EDITIONABLE PACKAGE "CEDRICK_ADMIN"."PKG_P5_PERSONNEL_INTAKE" AUTHID DEFINER AS
  TYPE t_input_row IS RECORD(
    external_ref officer_reference.external_officer_ref%TYPE,
    public_alias officer_reference.public_alias%TYPE,
    village_id officer_reference.current_village_id%TYPE,
    external_event_id personnel_event.external_event_id%TYPE,
    effective_at TIMESTAMP WITH TIME ZONE
  );
  TYPE t_input_rows IS TABLE OF t_input_row INDEX BY PLS_INTEGER;

  -- IN: a synthetic source and one or more source records. OUT: counts.
  -- Repeated source/external_ref -> skip; conflicting event ID -> rollback.
  PROCEDURE import_demo_batch(
    p_source_code IN personnel_source.source_code%TYPE,
    p_rows IN t_input_rows,
    p_created OUT PLS_INTEGER,
    p_skipped OUT PLS_INTEGER
  );
END pkg_p5_personnel_intake;
CREATE OR REPLACE EDITIONABLE PACKAGE BODY "CEDRICK_ADMIN"."PKG_P5_PERSONNEL_INTAKE" AS
  c_fetch_size CONSTANT PLS_INTEGER := 100;
  c_max_batch CONSTANT PLS_INTEGER := 500;
  c_demo_prefix CONSTANT VARCHAR2(8) := 'P5_DEMO_';

  TYPE t_ref_array IS TABLE OF officer_reference.external_officer_ref%TYPE INDEX BY PLS_INTEGER;
  TYPE t_alias_array IS TABLE OF officer_reference.public_alias%TYPE INDEX BY PLS_INTEGER;
  TYPE t_village_array IS TABLE OF officer_reference.current_village_id%TYPE INDEX BY PLS_INTEGER;
  TYPE t_event_array IS TABLE OF personnel_event.external_event_id%TYPE INDEX BY PLS_INTEGER;
  TYPE t_time_array IS TABLE OF TIMESTAMP WITH TIME ZONE INDEX BY PLS_INTEGER;
  TYPE t_id_array IS TABLE OF officer_reference.officer_id%TYPE INDEX BY PLS_INTEGER;
  TYPE t_seen IS TABLE OF BOOLEAN INDEX BY VARCHAR2(100);

  -- Private validation: no public interface, no trust in caller-supplied source names.
  PROCEDURE require_synthetic_source(
    p_source_code IN personnel_source.source_code%TYPE
  ) IS
    v_label personnel_source.source_label%TYPE;
    v_flag personnel_source.enabled_flag%TYPE;
  BEGIN
    IF p_source_code IS NULL OR SUBSTR(p_source_code,1,LENGTH(c_demo_prefix))<>c_demo_prefix THEN
      RAISE_APPLICATION_ERROR(-20801,'Only clearly labeled P5_DEMO_ personnel sources are allowed.');
    END IF;
    SELECT source_label,enabled_flag INTO v_label,v_flag
      FROM personnel_source WHERE source_code=p_source_code FOR UPDATE;
    IF v_flag<>'Y' OR UPPER(v_label) NOT LIKE 'SYNTHETIC%' THEN
      RAISE_APPLICATION_ERROR(-20802,'Personnel source must be enabled and marked SYNTHETIC.');
    END IF;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20803,'Synthetic personnel source was not registered.');
  END require_synthetic_source;

  PROCEDURE import_demo_batch(
    p_source_code IN personnel_source.source_code%TYPE,
    p_rows IN t_input_rows,
    p_created OUT PLS_INTEGER,
    p_skipped OUT PLS_INTEGER
  ) IS
    -- EXPLICIT CURSOR for existing external keys; bounded BULK COLLECT.
    CURSOR c_existing IS
      SELECT external_officer_ref FROM officer_reference
      WHERE source_code=p_source_code ORDER BY external_officer_ref;

    v_batch t_ref_array;
    v_refs t_ref_array;
    v_names t_alias_array;
    v_villages t_village_array;
    v_events t_event_array;
    v_times t_time_array;
    v_new_ids t_id_array;
    v_seen_refs t_seen;
    v_seen_events t_seen;
    v_exists PLS_INTEGER;
    v_n PLS_INTEGER:=0;
    v_mutex NUMBER;
    v_ref officer_reference.external_officer_ref%TYPE;
    v_event personnel_event.external_event_id%TYPE;
  BEGIN
    p_created:=0;
    p_skipped:=0;
    SAVEPOINT p5_batch_begin;
    SELECT mutex_id INTO v_mutex FROM p5_oper_lock WHERE mutex_id=1 FOR UPDATE;
    require_synthetic_source(p_source_code);

    IF p_rows.COUNT=0 THEN
      RAISE_APPLICATION_ERROR(-20804,'Empty personnel batch: no valid records to import.');
    END IF;
    IF p_rows.COUNT>c_max_batch THEN
      RAISE_APPLICATION_ERROR(-20805,'Demo batches are limited to 500 records.');
    END IF;

    OPEN c_existing;
    LOOP
      FETCH c_existing BULK COLLECT INTO v_batch LIMIT c_fetch_size;
      EXIT WHEN v_batch.COUNT=0;
      FOR i IN 1..v_batch.COUNT LOOP
        v_seen_refs(v_batch(i)):=TRUE;
      END LOOP;
    END LOOP;
    CLOSE c_existing;

    -- Validate the WHOLE request before inserting any officer.
    FOR i IN 1..p_rows.COUNT LOOP
      IF NOT p_rows.EXISTS(i) THEN
        RAISE_APPLICATION_ERROR(-20806,'Input batch must have dense 1-based indexes.');
      END IF;
      v_ref:=TRIM(p_rows(i).external_ref);
      v_event:=TRIM(p_rows(i).external_event_id);
      IF v_ref IS NULL OR v_event IS NULL OR
         REGEXP_REPLACE(p_rows(i).public_alias,'[[:space:]]','') IS NULL OR
         LENGTH(TRIM(p_rows(i).public_alias))<3 OR
         p_rows(i).village_id IS NULL OR p_rows(i).effective_at IS NULL THEN
        RAISE_APPLICATION_ERROR(-20807,'Source reference, event, alias, village, and timestamp are required.');
      END IF;
      IF p_rows(i).effective_at>SYSTIMESTAMP THEN
        RAISE_APPLICATION_ERROR(-20812,'Future-dated enrollment cannot be made ACTIVE immediately.');
      END IF;
      IF v_seen_events.EXISTS(v_event) THEN
        RAISE_APPLICATION_ERROR(-20808,'Duplicate external event ID within import batch.');
      END IF;
      v_seen_events(v_event):=TRUE;

      SELECT COUNT(*) INTO v_exists FROM village
       WHERE village_id=p_rows(i).village_id;
      IF v_exists<>1 THEN
        RAISE_APPLICATION_ERROR(-20809,'External source supplied an unknown village ID.');
      END IF;

      IF v_seen_refs.EXISTS(v_ref) THEN
        p_skipped:=p_skipped+1;  -- idempotent rerun; do not override official changes
      ELSE
        v_n:=v_n+1;
        v_refs(v_n):=v_ref;
        v_names(v_n):=TRIM(p_rows(i).public_alias);
        v_villages(v_n):=p_rows(i).village_id;
        v_events(v_n):=v_event;
        v_times(v_n):=p_rows(i).effective_at;
        v_seen_refs(v_ref):=TRUE;
      END IF;
    END LOOP;

    IF v_n>0 THEN
      -- One bulk statement for N new officers (no loops doing individual INSERTs).
      FORALL i IN 1..v_n
        INSERT INTO officer_reference(
          source_code,external_officer_ref,public_alias,current_village_id,
          eligibility_status,last_event_at,last_synced_at)
        VALUES(
          p_source_code,v_refs(i),v_names(i),v_villages(i),
          'ACTIVE',v_times(i),SYSTIMESTAMP)
        RETURNING officer_id BULK COLLECT INTO v_new_ids;

      IF v_new_ids.COUNT<>v_n THEN
        RAISE_APPLICATION_ERROR(-20810,'Bulk import identifier count mismatch.');
      END IF;

      -- Record external enrollment provenance without pretending these are real workers.
      FORALL i IN 1..v_n
        INSERT INTO personnel_event(
          source_code,external_event_id,officer_id,event_kind,
          effective_at,occurred_at,event_status,event_note)
        VALUES(
          p_source_code,v_events(i),v_new_ids(i),'ENROLLED',
          v_times(i),v_times(i),'APPLIED','SYNTHETIC PHASE V DEMO IMPORT');

      UPDATE personnel_source SET last_success_at=SYSTIMESTAMP
       WHERE source_code=p_source_code;
    END IF;
    p_created:=v_n;
    -- Not marked PUBLIC, no post, no shift, no attendance and no contact created.
  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      IF c_existing%ISOPEN THEN CLOSE c_existing; END IF;
      ROLLBACK TO p5_batch_begin;
      RAISE_APPLICATION_ERROR(-20811,'Duplicate external source/event conflict. Entire batch rolled back.');
    WHEN OTHERS THEN
      IF c_existing%ISOPEN THEN CLOSE c_existing; END IF;
      ROLLBACK TO p5_batch_begin;
      RAISE;
  END import_demo_batch;
END pkg_p5_personnel_intake;
/

CREATE OR REPLACE EDITIONABLE PACKAGE BODY "CEDRICK_ADMIN"."PKG_P5_PERSONNEL_INTAKE" AS
  c_fetch_size CONSTANT PLS_INTEGER := 100;
  c_max_batch CONSTANT PLS_INTEGER := 500;
  c_demo_prefix CONSTANT VARCHAR2(8) := 'P5_DEMO_';

  TYPE t_ref_array IS TABLE OF officer_reference.external_officer_ref%TYPE INDEX BY PLS_INTEGER;
  TYPE t_alias_array IS TABLE OF officer_reference.public_alias%TYPE INDEX BY PLS_INTEGER;
  TYPE t_village_array IS TABLE OF officer_reference.current_village_id%TYPE INDEX BY PLS_INTEGER;
  TYPE t_event_array IS TABLE OF personnel_event.external_event_id%TYPE INDEX BY PLS_INTEGER;
  TYPE t_time_array IS TABLE OF TIMESTAMP WITH TIME ZONE INDEX BY PLS_INTEGER;
  TYPE t_id_array IS TABLE OF officer_reference.officer_id%TYPE INDEX BY PLS_INTEGER;
  TYPE t_seen IS TABLE OF BOOLEAN INDEX BY VARCHAR2(100);

  -- Private validation: no public interface, no trust in caller-supplied source names.
  PROCEDURE require_synthetic_source(
    p_source_code IN personnel_source.source_code%TYPE
  ) IS
    v_label personnel_source.source_label%TYPE;
    v_flag personnel_source.enabled_flag%TYPE;
  BEGIN
    IF p_source_code IS NULL OR SUBSTR(p_source_code,1,LENGTH(c_demo_prefix))<>c_demo_prefix THEN
      RAISE_APPLICATION_ERROR(-20801,'Only clearly labeled P5_DEMO_ personnel sources are allowed.');
    END IF;
    SELECT source_label,enabled_flag INTO v_label,v_flag
      FROM personnel_source WHERE source_code=p_source_code FOR UPDATE;
    IF v_flag<>'Y' OR UPPER(v_label) NOT LIKE 'SYNTHETIC%' THEN
      RAISE_APPLICATION_ERROR(-20802,'Personnel source must be enabled and marked SYNTHETIC.');
    END IF;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20803,'Synthetic personnel source was not registered.');
  END require_synthetic_source;

  PROCEDURE import_demo_batch(
    p_source_code IN personnel_source.source_code%TYPE,
    p_rows IN t_input_rows,
    p_created OUT PLS_INTEGER,
    p_skipped OUT PLS_INTEGER
  ) IS
    -- EXPLICIT CURSOR for existing external keys; bounded BULK COLLECT.
    CURSOR c_existing IS
      SELECT external_officer_ref FROM officer_reference
      WHERE source_code=p_source_code ORDER BY external_officer_ref;

    v_batch t_ref_array;
    v_refs t_ref_array;
    v_names t_alias_array;
    v_villages t_village_array;
    v_events t_event_array;
    v_times t_time_array;
    v_new_ids t_id_array;
    v_seen_refs t_seen;
    v_seen_events t_seen;
    v_exists PLS_INTEGER;
    v_n PLS_INTEGER:=0;
    v_mutex NUMBER;
    v_ref officer_reference.external_officer_ref%TYPE;
    v_event personnel_event.external_event_id%TYPE;
  BEGIN
    p_created:=0;
    p_skipped:=0;
    SAVEPOINT p5_batch_begin;
    SELECT mutex_id INTO v_mutex FROM p5_oper_lock WHERE mutex_id=1 FOR UPDATE;
    require_synthetic_source(p_source_code);

    IF p_rows.COUNT=0 THEN
      RAISE_APPLICATION_ERROR(-20804,'Empty personnel batch: no valid records to import.');
    END IF;
    IF p_rows.COUNT>c_max_batch THEN
      RAISE_APPLICATION_ERROR(-20805,'Demo batches are limited to 500 records.');
    END IF;

    OPEN c_existing;
    LOOP
      FETCH c_existing BULK COLLECT INTO v_batch LIMIT c_fetch_size;
      EXIT WHEN v_batch.COUNT=0;
      FOR i IN 1..v_batch.COUNT LOOP
        v_seen_refs(v_batch(i)):=TRUE;
      END LOOP;
    END LOOP;
    CLOSE c_existing;

    -- Validate the WHOLE request before inserting any officer.
    FOR i IN 1..p_rows.COUNT LOOP
      IF NOT p_rows.EXISTS(i) THEN
        RAISE_APPLICATION_ERROR(-20806,'Input batch must have dense 1-based indexes.');
      END IF;
      v_ref:=TRIM(p_rows(i).external_ref);
      v_event:=TRIM(p_rows(i).external_event_id);
      IF v_ref IS NULL OR v_event IS NULL OR
         REGEXP_REPLACE(p_rows(i).public_alias,'[[:space:]]','') IS NULL OR
         LENGTH(TRIM(p_rows(i).public_alias))<3 OR
         p_rows(i).village_id IS NULL OR p_rows(i).effective_at IS NULL THEN
        RAISE_APPLICATION_ERROR(-20807,'Source reference, event, alias, village, and timestamp are required.');
      END IF;
      IF p_rows(i).effective_at>SYSTIMESTAMP THEN
        RAISE_APPLICATION_ERROR(-20812,'Future-dated enrollment cannot be made ACTIVE immediately.');
      END IF;
      IF v_seen_events.EXISTS(v_event) THEN
        RAISE_APPLICATION_ERROR(-20808,'Duplicate external event ID within import batch.');
      END IF;
      v_seen_events(v_event):=TRUE;

      SELECT COUNT(*) INTO v_exists FROM village
       WHERE village_id=p_rows(i).village_id;
      IF v_exists<>1 THEN
        RAISE_APPLICATION_ERROR(-20809,'External source supplied an unknown village ID.');
      END IF;

      IF v_seen_refs.EXISTS(v_ref) THEN
        p_skipped:=p_skipped+1;  -- idempotent rerun; do not override official changes
      ELSE
        v_n:=v_n+1;
        v_refs(v_n):=v_ref;
        v_names(v_n):=TRIM(p_rows(i).public_alias);
        v_villages(v_n):=p_rows(i).village_id;
        v_events(v_n):=v_event;
        v_times(v_n):=p_rows(i).effective_at;
        v_seen_refs(v_ref):=TRUE;
      END IF;
    END LOOP;

    IF v_n>0 THEN
      -- One bulk statement for N new officers (no loops doing individual INSERTs).
      FORALL i IN 1..v_n
        INSERT INTO officer_reference(
          source_code,external_officer_ref,public_alias,current_village_id,
          eligibility_status,last_event_at,last_synced_at)
        VALUES(
          p_source_code,v_refs(i),v_names(i),v_villages(i),
          'ACTIVE',v_times(i),SYSTIMESTAMP)
        RETURNING officer_id BULK COLLECT INTO v_new_ids;

      IF v_new_ids.COUNT<>v_n THEN
        RAISE_APPLICATION_ERROR(-20810,'Bulk import identifier count mismatch.');
      END IF;

      -- Record external enrollment provenance without pretending these are real workers.
      FORALL i IN 1..v_n
        INSERT INTO personnel_event(
          source_code,external_event_id,officer_id,event_kind,
          effective_at,occurred_at,event_status,event_note)
        VALUES(
          p_source_code,v_events(i),v_new_ids(i),'ENROLLED',
          v_times(i),v_times(i),'APPLIED','SYNTHETIC PHASE V DEMO IMPORT');

      UPDATE personnel_source SET last_success_at=SYSTIMESTAMP
       WHERE source_code=p_source_code;
    END IF;
    p_created:=v_n;
    -- Not marked PUBLIC, no post, no shift, no attendance and no contact created.
  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      IF c_existing%ISOPEN THEN CLOSE c_existing; END IF;
      ROLLBACK TO p5_batch_begin;
      RAISE_APPLICATION_ERROR(-20811,'Duplicate external source/event conflict. Entire batch rolled back.');
    WHEN OTHERS THEN
      IF c_existing%ISOPEN THEN CLOSE c_existing; END IF;
      ROLLBACK TO p5_batch_begin;
      RAISE;
  END import_demo_batch;
END pkg_p5_personnel_intake;
/
