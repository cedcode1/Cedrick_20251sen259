-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Additive Phase VI schema, run as owner in existing PDB; DDL commits.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
DECLARE n NUMBER; BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN RAISE_APPLICATION_ERROR(-20895,'Wrong PDB or schema'); END IF;
 SELECT COUNT(*) INTO n FROM user_tables WHERE table_name='HOLIDAYS';
 IF n=0 THEN EXECUTE IMMEDIATE 'CREATE TABLE holidays (holiday_date DATE CONSTRAINT pk_p6_holidays PRIMARY KEY USING INDEX TABLESPACE abany_idx, holiday_name VARCHAR2(150 CHAR) CONSTRAINT nn_p6_holiday_name NOT NULL, source_note VARCHAR2(400 CHAR) CONSTRAINT nn_p6_holiday_source NOT NULL, CONSTRAINT ck_p6_holiday_midnight CHECK(holiday_date=TRUNC(holiday_date))) TABLESPACE abany_data'; END IF;
 SELECT COUNT(*) INTO n FROM user_tables WHERE table_name='P6_DML_AUDIT';
 IF n=0 THEN EXECUTE IMMEDIATE 'CREATE TABLE p6_dml_audit (audit_id NUMBER GENERATED ALWAYS AS IDENTITY CONSTRAINT pk_p6_dml_audit PRIMARY KEY USING INDEX TABLESPACE abany_idx, db_user VARCHAR2(128 CHAR) CONSTRAINT nn_p6_audit_user NOT NULL, attempted_at TIMESTAMP WITH TIME ZONE CONSTRAINT nn_p6_audit_time NOT NULL, policy_day DATE CONSTRAINT nn_p6_audit_day NOT NULL, table_name VARCHAR2(128 CHAR) CONSTRAINT nn_p6_audit_table NOT NULL, operation VARCHAR2(6 CHAR) CONSTRAINT nn_p6_audit_op NOT NULL, result VARCHAR2(7 CHAR) CONSTRAINT nn_p6_audit_result NOT NULL, reason VARCHAR2(100 CHAR) CONSTRAINT nn_p6_audit_reason NOT NULL, affected_rows NUMBER, CONSTRAINT ck_p6_audit_op CHECK(operation IN (''INSERT'',''UPDATE'',''DELETE'')), CONSTRAINT ck_p6_audit_result CHECK(result IN (''ALLOWED'',''DENIED''))) TABLESPACE abany_data'; END IF;
END;
/
