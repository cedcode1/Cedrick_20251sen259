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
  shift_id NUMBER(12) NOT NULL, post_id NUMBER(12) NOT NULL,
  created_by NUMBER(12) NOT NULL, created_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP NOT NULL,
  CONSTRAINT pk_p5_plan_target PRIMARY KEY(shift_id,post_id),
  CONSTRAINT fk_p5_target_shift FOREIGN KEY(shift_id) REFERENCES duty_shift(shift_id) ON DELETE CASCADE,
  CONSTRAINT fk_p5_target_post FOREIGN KEY(post_id) REFERENCES patrol_post(post_id),
  CONSTRAINT fk_p5_target_actor FOREIGN KEY(created_by) REFERENCES authority_user(user_id)
 ) TABLESPACE abany_data'; END IF;
 SELECT COUNT(*) INTO n FROM user_tables WHERE table_name='P5_FEED_EVENT';
 IF n=0 THEN EXECUTE IMMEDIATE 'CREATE TABLE p5_feed_event(
  source_code VARCHAR2(50 CHAR) NOT NULL, message_id VARCHAR2(100 CHAR) NOT NULL,
  external_ref VARCHAR2(100 CHAR) NOT NULL, event_kind VARCHAR2(25 CHAR) NOT NULL,
  effective_at TIMESTAMP WITH TIME ZONE NOT NULL, occurred_at TIMESTAMP WITH TIME ZONE NOT NULL,
  received_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP NOT NULL,
  state VARCHAR2(15 CHAR) DEFAULT ''PENDING'' NOT NULL, detail VARCHAR2(400 CHAR),
  payload CLOB NOT NULL, received_by VARCHAR2(100 CHAR) NOT NULL,
  CONSTRAINT pk_p5_feed_event PRIMARY KEY(source_code,message_id),
  CONSTRAINT fk_p5_feed_source FOREIGN KEY(source_code) REFERENCES personnel_source(source_code),
  CONSTRAINT ck_p5_feed_state CHECK(state IN (''PENDING'',''APPLIED'',''STALE'',''QUARANTINED'')),
  CONSTRAINT ck_p5_feed_json CHECK(payload IS JSON)
 ) TABLESPACE abany_data'; END IF;
 SELECT COUNT(*) INTO n FROM user_tables WHERE table_name='P5_WORKFLOW_AUDIT';
 IF n=0 THEN EXECUTE IMMEDIATE 'CREATE TABLE p5_workflow_audit(
  audit_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  actor_login VARCHAR2(100 CHAR) NOT NULL, action_kind VARCHAR2(35 CHAR) NOT NULL,
  object_ref VARCHAR2(200 CHAR), detail VARCHAR2(400 CHAR) NOT NULL,
  recorded_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP NOT NULL
 ) TABLESPACE abany_data'; END IF;
END;
/
