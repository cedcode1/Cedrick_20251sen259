-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Additive academic workflow metadata. Existing Phase IV geography and duties are preserved.
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE n NUMBER; BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN
  RAISE_APPLICATION_ERROR(-20895,'Wrong project schema or PDB.');
 END IF;
 SELECT COUNT(*) INTO n FROM user_tables WHERE table_name='P5_PLAN_TARGET';
 IF n=0 THEN EXECUTE IMMEDIATE 'CREATE TABLE p5_plan_target(
  shift_id NUMBER(12) CONSTRAINT nn_p5_target_shift NOT NULL, post_id NUMBER(12) CONSTRAINT nn_p5_target_post NOT NULL,
  created_by NUMBER(12) CONSTRAINT nn_p5_target_actor NOT NULL, created_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP CONSTRAINT nn_p5_target_created NOT NULL,
  CONSTRAINT pk_p5_plan_target PRIMARY KEY(shift_id,post_id) USING INDEX TABLESPACE abany_idx,
  CONSTRAINT fk_p5_target_shift FOREIGN KEY(shift_id) REFERENCES duty_shift(shift_id) ON DELETE CASCADE,
  CONSTRAINT fk_p5_target_post FOREIGN KEY(post_id) REFERENCES patrol_post(post_id),
  CONSTRAINT fk_p5_target_actor FOREIGN KEY(created_by) REFERENCES authority_user(user_id)
 ) TABLESPACE abany_data'; END IF;
 SELECT COUNT(*) INTO n FROM user_tables WHERE table_name='P5_FEED_EVENT';
 IF n=0 THEN EXECUTE IMMEDIATE 'CREATE TABLE p5_feed_event(
  source_code VARCHAR2(50 CHAR) CONSTRAINT nn_p5_feed_source NOT NULL, message_id VARCHAR2(100 CHAR) CONSTRAINT nn_p5_feed_id NOT NULL,
  external_ref VARCHAR2(100 CHAR) CONSTRAINT nn_p5_feed_ref NOT NULL, event_kind VARCHAR2(25 CHAR) CONSTRAINT nn_p5_feed_kind NOT NULL,
  effective_at TIMESTAMP WITH TIME ZONE CONSTRAINT nn_p5_feed_effective NOT NULL, occurred_at TIMESTAMP WITH TIME ZONE CONSTRAINT nn_p5_feed_occurred NOT NULL,
  received_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP CONSTRAINT nn_p5_feed_received NOT NULL,
  state VARCHAR2(15 CHAR) DEFAULT ''PENDING'' CONSTRAINT nn_p5_feed_state NOT NULL, detail VARCHAR2(400 CHAR),
  payload CLOB CONSTRAINT nn_p5_feed_payload NOT NULL, received_by VARCHAR2(100 CHAR) CONSTRAINT nn_p5_feed_actor NOT NULL,
  CONSTRAINT pk_p5_feed_event PRIMARY KEY(source_code,message_id) USING INDEX TABLESPACE abany_idx,
  CONSTRAINT fk_p5_feed_source FOREIGN KEY(source_code) REFERENCES personnel_source(source_code),
  CONSTRAINT ck_p5_feed_state CHECK(state IN (''PENDING'',''APPLIED'',''STALE'',''QUARANTINED'')),
  CONSTRAINT ck_p5_feed_json CHECK(payload IS JSON)
 ) TABLESPACE abany_data'; END IF;
 SELECT COUNT(*) INTO n FROM user_sequences WHERE sequence_name='SEQ_P5_WORKFLOW_AUDIT';
 IF n=0 THEN EXECUTE IMMEDIATE 'CREATE SEQUENCE seq_p5_workflow_audit START WITH 1'; END IF;
 SELECT COUNT(*) INTO n FROM user_tables WHERE table_name='P5_WORKFLOW_AUDIT';
 IF n=0 THEN EXECUTE IMMEDIATE 'CREATE TABLE p5_workflow_audit(
  audit_id NUMBER DEFAULT seq_p5_workflow_audit.NEXTVAL CONSTRAINT nn_p5_audit_id NOT NULL,
  actor_login VARCHAR2(100 CHAR) CONSTRAINT nn_p5_audit_actor NOT NULL, action_kind VARCHAR2(35 CHAR) CONSTRAINT nn_p5_audit_kind NOT NULL,
  object_ref VARCHAR2(200 CHAR), detail VARCHAR2(400 CHAR) CONSTRAINT nn_p5_audit_detail NOT NULL,
  recorded_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP CONSTRAINT nn_p5_audit_time NOT NULL,
  CONSTRAINT pk_p5_workflow_audit PRIMARY KEY(audit_id) USING INDEX TABLESPACE abany_idx
 ) TABLESPACE abany_data'; END IF;
 SELECT COUNT(*) INTO n FROM user_indexes WHERE index_name='IX_P5_TARGET_POST';
 IF n=0 THEN EXECUTE IMMEDIATE 'CREATE INDEX ix_p5_target_post ON p5_plan_target(post_id) TABLESPACE abany_idx'; END IF;
 SELECT COUNT(*) INTO n FROM user_indexes WHERE index_name='IX_P5_TARGET_ACTOR';
 IF n=0 THEN EXECUTE IMMEDIATE 'CREATE INDEX ix_p5_target_actor ON p5_plan_target(created_by) TABLESPACE abany_idx'; END IF;
 SELECT COUNT(*) INTO n FROM user_indexes WHERE index_name='IX_P5_FEED_DUE';
 IF n=0 THEN EXECUTE IMMEDIATE 'CREATE INDEX ix_p5_feed_due ON p5_feed_event(state,effective_at) TABLESPACE abany_idx'; END IF;
 -- Existing review schema may contain old un-named NOT NULL checks and default PK index placement.
 -- Normalize only these known extension tables; never touch Phase IV metadata.
 FOR r IN (SELECT table_name,constraint_name FROM user_constraints WHERE table_name IN ('PERSONNEL_ROSTER_DOCUMENT','P5_OPER_LOCK','P5_PLAN_TARGET','P5_FEED_EVENT','P5_WORKFLOW_AUDIT') AND constraint_type='C' AND generated='GENERATED NAME') LOOP
  EXECUTE IMMEDIATE 'ALTER TABLE '||r.table_name||' RENAME CONSTRAINT '||r.constraint_name||' TO P5_NN_'||SUBSTR(r.constraint_name,7);
 END LOOP;
 FOR r IN (SELECT index_name FROM user_indexes WHERE table_name IN ('PERSONNEL_ROSTER_DOCUMENT','P5_OPER_LOCK','P5_PLAN_TARGET','P5_FEED_EVENT','P5_WORKFLOW_AUDIT') AND index_type<>'LOB' AND tablespace_name<>'ABANY_IDX') LOOP
  EXECUTE IMMEDIATE 'ALTER INDEX '||r.index_name||' REBUILD TABLESPACE abany_idx';
 END LOOP;
END;
/
