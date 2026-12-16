-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO | Owner-approved single operator; scheduled duty is NOT attendance.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
DECLARE n NUMBER;
 PROCEDURE col(t VARCHAR2,c VARCHAR2,d VARCHAR2) IS BEGIN
  SELECT COUNT(*) INTO n FROM user_tab_columns WHERE table_name=t AND column_name=c;
  IF n=0 THEN EXECUTE IMMEDIATE 'ALTER TABLE '||t||' ADD ('||c||' '||d||')'; END IF;
 END;
 PROCEDURE ck(t VARCHAR2,c VARCHAR2,d VARCHAR2) IS BEGIN
  SELECT COUNT(*) INTO n FROM user_constraints WHERE constraint_name=c;
  IF n=0 THEN EXECUTE IMMEDIATE 'ALTER TABLE '||t||' ADD CONSTRAINT '||c||' '||d; END IF;
 END;
BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN RAISE_APPLICATION_ERROR(-20895,'Wrong PDB or schema'); END IF;
 col('OFFICER_REFERENCE','REPORTED_UNAVAILABLE_AT','TIMESTAMP WITH TIME ZONE');
 col('OFFICER_REFERENCE','REPORTED_UNAVAILABLE_REASON','VARCHAR2(400 CHAR)');
 ck('OFFICER_REFERENCE','CK_OP_HOLD','CHECK ((reported_unavailable_at IS NULL AND reported_unavailable_reason IS NULL) OR (reported_unavailable_at IS NOT NULL AND reported_unavailable_reason IS NOT NULL))');
 col('PATROL_POST','AUTO_CELL_ID','VARCHAR2(100 CHAR)');
 ck('PATROL_POST','UQ_OP_AUTO_CELL','UNIQUE(auto_cell_id) USING INDEX TABLESPACE abany_idx');
 ck('PATROL_POST','FK_OP_AUTO_CELL','FOREIGN KEY(auto_cell_id) REFERENCES cell(cell_id)');
 col('DUTY_SHIFT','AUTO_DAY','DATE');
 col('DUTY_SHIFT','AUTO_SLOT','NUMBER(1)');
 ck('DUTY_SHIFT','CK_OP_AUTO_SLOT','CHECK ((auto_day IS NULL AND auto_slot IS NULL) OR (auto_day IS NOT NULL AND auto_day=TRUNC(auto_day) AND auto_slot IS NOT NULL AND auto_slot IN (1,2)))');
 ck('DUTY_SHIFT','UQ_OP_AUTO_SHIFT','UNIQUE(auto_day,auto_slot) USING INDEX TABLESPACE abany_idx');
 col('P5_PLAN_TARGET','LAST_ATTEMPT_AT','TIMESTAMP WITH TIME ZONE');
 col('P5_OPER_LOCK','OPERATOR_ENABLED','CHAR(1) DEFAULT ''N'' CONSTRAINT nn_op_enabled NOT NULL');
 col('P5_OPER_LOCK','MORNING_START_MIN','NUMBER(4) DEFAULT 360 CONSTRAINT nn_op_morning NOT NULL');
 col('P5_OPER_LOCK','EVENING_START_MIN','NUMBER(4) DEFAULT 840 CONSTRAINT nn_op_evening NOT NULL');
 col('P5_OPER_LOCK','EVENING_END_MIN','NUMBER(4) DEFAULT 1320 CONSTRAINT nn_op_end NOT NULL');
 ck('P5_OPER_LOCK','CK_OP_ENABLED','CHECK(operator_enabled IN (''Y'',''N''))');
 ck('P5_OPER_LOCK','CK_OP_WINDOWS','CHECK(morning_start_min>=0 AND morning_start_min<evening_start_min AND evening_start_min<evening_end_min AND evening_end_min<=1440)');
END;
/
