-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Additive migration. Oracle DDL commits; take a schema backup and run with no pending DML.
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE n NUMBER; BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN
   RAISE_APPLICATION_ERROR(-20895,'Wrong project schema or PDB.');
 END IF;
 SELECT COUNT(*) INTO n FROM user_tab_columns WHERE table_name='OFFICER_REFERENCE' AND column_name='ROSTER_PRESENT_FLAG';
 IF n=0 THEN
   EXECUTE IMMEDIATE 'ALTER TABLE officer_reference ADD (roster_present_flag CHAR(1) DEFAULT ''Y'' NOT NULL CONSTRAINT ck_or_roster_present CHECK (roster_present_flag IN (''Y'',''N'')))';
 END IF;
 SELECT COUNT(*) INTO n FROM user_tables WHERE table_name='PERSONNEL_ROSTER_DOCUMENT';
 IF n=0 THEN
   EXECUTE IMMEDIATE 'CREATE TABLE personnel_roster_document (
     source_code VARCHAR2(50 CHAR) NOT NULL,
     document_id VARCHAR2(80 CHAR) NOT NULL,
     effective_at TIMESTAMP WITH TIME ZONE NOT NULL,
     imported_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP NOT NULL,
     officer_count NUMBER(6) NOT NULL,
     absent_count NUMBER(6) NOT NULL,
     imported_by VARCHAR2(128 CHAR) NOT NULL,
     payload CLOB NOT NULL,
     CONSTRAINT pk_roster_document PRIMARY KEY(source_code,document_id),
     CONSTRAINT fk_roster_source FOREIGN KEY(source_code) REFERENCES personnel_source(source_code),
     CONSTRAINT ck_roster_json CHECK(payload IS JSON),
     CONSTRAINT ck_roster_counts CHECK(officer_count BETWEEN 1 AND 500 AND absent_count>=0)
   ) TABLESPACE abany_data';
 END IF;
END;
/
