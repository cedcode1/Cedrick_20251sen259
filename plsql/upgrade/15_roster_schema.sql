-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Additive migration. Oracle DDL commits; take a schema backup and run with no pending DML.
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE n NUMBER; v_constraint VARCHAR2(128); BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN
   RAISE_APPLICATION_ERROR(-20895,'Wrong project schema or PDB.');
 END IF;
 SELECT COUNT(*) INTO n FROM user_tab_columns WHERE table_name='OFFICER_REFERENCE' AND column_name='ROSTER_PRESENT_FLAG';
 IF n=0 THEN
   EXECUTE IMMEDIATE 'ALTER TABLE officer_reference ADD (roster_present_flag CHAR(1) DEFAULT ''Y'' CONSTRAINT nn_or_roster_present NOT NULL CONSTRAINT ck_or_roster_present CHECK (roster_present_flag IN (''Y'',''N'')))';
 END IF;
 SELECT COUNT(*) INTO n FROM user_tab_columns WHERE table_name='OFFICER_REFERENCE' AND column_name='PENDING_EFFECTIVE_AT';
 IF n=0 THEN EXECUTE IMMEDIATE 'ALTER TABLE officer_reference ADD (pending_effective_at TIMESTAMP WITH TIME ZONE)'; END IF;
 SELECT COUNT(*) INTO n FROM user_tables WHERE table_name='P5_OPER_LOCK';
 IF n=0 THEN EXECUTE IMMEDIATE 'CREATE TABLE p5_oper_lock (mutex_id NUMBER(1) CONSTRAINT nn_p5_mutex NOT NULL, min_rest_minutes NUMBER(4) DEFAULT 0 CONSTRAINT nn_p5_rest NOT NULL, CONSTRAINT pk_p5_oper_lock PRIMARY KEY(mutex_id) USING INDEX TABLESPACE abany_idx, CONSTRAINT ck_p5_oper_lock CHECK (mutex_id=1), CONSTRAINT ck_p5_rest CHECK(min_rest_minutes BETWEEN 0 AND 1440)) TABLESPACE abany_data'; END IF;
 SELECT COUNT(*) INTO n FROM user_tab_columns WHERE table_name='P5_OPER_LOCK' AND column_name='MIN_REST_MINUTES';
 IF n=0 THEN EXECUTE IMMEDIATE 'ALTER TABLE p5_oper_lock ADD (min_rest_minutes NUMBER(4) DEFAULT 0 CONSTRAINT nn_p5_rest NOT NULL CONSTRAINT ck_p5_rest CHECK(min_rest_minutes BETWEEN 0 AND 1440))'; END IF;
 SELECT COUNT(*) INTO n FROM user_tables WHERE table_name='P5_SEARCH_RESULT';
 IF n=0 THEN EXECUTE IMMEDIATE 'CREATE GLOBAL TEMPORARY TABLE p5_search_result (post_id NUMBER(12), post_label VARCHAR2(150 CHAR), contact_id NUMBER(12), contact_label VARCHAR2(150 CHAR), contact_value VARCHAR2(100 CHAR), channel_type VARCHAR2(20 CHAR), last_verified_at TIMESTAMP WITH TIME ZONE, demo_officer_aliases VARCHAR2(4000 BYTE), earliest_shift_end TIMESTAMP WITH TIME ZONE) ON COMMIT DELETE ROWS'; END IF;
 SELECT COUNT(*) INTO n FROM user_tab_columns WHERE table_name='P5_SEARCH_RESULT' AND column_name='KNOWN_VALID_UNTIL';
 IF n=0 THEN EXECUTE IMMEDIATE 'ALTER TABLE p5_search_result ADD (known_valid_until TIMESTAMP WITH TIME ZONE)'; END IF;
 EXECUTE IMMEDIATE 'MERGE INTO p5_oper_lock t USING (SELECT 1 mutex_id FROM dual) s ON (t.mutex_id=s.mutex_id) WHEN NOT MATCHED THEN INSERT(mutex_id) VALUES(s.mutex_id)';
 COMMIT;
 SELECT COUNT(*) INTO n FROM user_tables WHERE table_name='PERSONNEL_ROSTER_DOCUMENT';
 IF n=0 THEN
   EXECUTE IMMEDIATE 'CREATE TABLE personnel_roster_document (
     source_code VARCHAR2(50 CHAR) CONSTRAINT nn_p5_doc_source NOT NULL,
     document_id VARCHAR2(80 CHAR) CONSTRAINT nn_p5_doc_id NOT NULL,
     effective_at TIMESTAMP WITH TIME ZONE CONSTRAINT nn_p5_doc_effective NOT NULL,
     imported_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP CONSTRAINT nn_p5_doc_imported NOT NULL,
     officer_count NUMBER(6) CONSTRAINT nn_p5_doc_count NOT NULL,
     absent_count NUMBER(6) CONSTRAINT nn_p5_doc_absent NOT NULL,
     imported_by VARCHAR2(128 CHAR) CONSTRAINT nn_p5_doc_actor NOT NULL,
     payload CLOB CONSTRAINT nn_p5_doc_payload NOT NULL,
     CONSTRAINT pk_roster_document PRIMARY KEY(source_code,document_id) USING INDEX TABLESPACE abany_idx,
     CONSTRAINT fk_roster_source FOREIGN KEY(source_code) REFERENCES personnel_source(source_code),
     CONSTRAINT ck_roster_json CHECK(payload IS JSON),
     CONSTRAINT ck_roster_counts CHECK(officer_count BETWEEN 0 AND 500 AND absent_count>=0)
   ) TABLESPACE abany_data';
 END IF;
 -- Existing review-branch databases may have the original lower bound of one.
 SELECT COUNT(*) INTO n FROM user_constraints WHERE constraint_name='CK_ROSTER_COUNTS' AND search_condition_vc LIKE '%BETWEEN 1 AND 500%';
 IF n>0 THEN
  SELECT COUNT(*) INTO n FROM user_constraints WHERE constraint_name='CK_ROSTER_COUNTS_V2';
  IF n=0 THEN EXECUTE IMMEDIATE 'ALTER TABLE personnel_roster_document ADD CONSTRAINT ck_roster_counts_v2 CHECK(officer_count BETWEEN 0 AND 500 AND absent_count>=0)'; END IF;
  EXECUTE IMMEDIATE 'ALTER TABLE personnel_roster_document DROP CONSTRAINT ck_roster_counts';
 END IF;
 SELECT COUNT(*) INTO n FROM user_constraints WHERE table_name='OFFICER_REFERENCE'
  AND constraint_type='C' AND generated='GENERATED NAME'
  AND search_condition_vc LIKE '%ROSTER_PRESENT_FLAG%IS NOT NULL%';
 IF n>1 THEN RAISE_APPLICATION_ERROR(-20895,'Ambiguous system-named roster constraint.'); END IF;
 IF n=1 THEN
  SELECT constraint_name INTO v_constraint FROM user_constraints WHERE table_name='OFFICER_REFERENCE'
   AND constraint_type='C' AND generated='GENERATED NAME'
   AND search_condition_vc LIKE '%ROSTER_PRESENT_FLAG%IS NOT NULL%';
  EXECUTE IMMEDIATE 'ALTER TABLE officer_reference RENAME CONSTRAINT '||v_constraint||' TO nn_or_roster_present';
 END IF;
END;
/
