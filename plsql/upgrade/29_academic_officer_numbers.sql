-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
-- Fictional academic numbers only. No change to eligibility or public contact channels.
-- Run as CEDRICK_ADMIN in the authorized project PDB.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE n NUMBER;
BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN
  RAISE_APPLICATION_ERROR(-20890,'Wrong schema or PDB');
 END IF;
 SELECT COUNT(*) INTO n FROM officer_reference
 WHERE REGEXP_LIKE(external_officer_ref,'^NAT26-[0-9]{8}-[0-9]{2}$') AND SUBSTR(source_code,1,10)='P5_ROSTER_';
 IF n<>25958 THEN RAISE_APPLICATION_ERROR(-20891,'Unexpected national officer count'); END IF;
 SELECT COUNT(*) INTO n FROM user_tables WHERE table_name='ACADEMIC_OFFICER_PHONE';
 IF n=0 THEN
  EXECUTE IMMEDIATE 'CREATE TABLE academic_officer_phone (
   officer_id NUMBER(12) CONSTRAINT pk_academic_officer_phone PRIMARY KEY,
   practice_number VARCHAR2(10 CHAR) NOT NULL CONSTRAINT uq_academic_phone UNIQUE,
   CONSTRAINT fk_academic_phone_officer FOREIGN KEY(officer_id) REFERENCES officer_reference(officer_id),
   CONSTRAINT ck_academic_phone CHECK (REGEXP_LIKE(practice_number,''^070[0-9]{7}$''))
  ) TABLESPACE abany_data';
 END IF;
END;
/
DECLARE n NUMBER;
BEGIN
 INSERT INTO academic_officer_phone(officer_id,practice_number)
 SELECT officer_id, '070'||LPAD(TO_CHAR(MOD((rn-1)*104729+4178093,10000000),'FM0000000'),7,'0')
 FROM (SELECT officer_id, ROW_NUMBER() OVER(ORDER BY NLSSORT(external_officer_ref,'NLS_SORT=BINARY')) rn
       FROM officer_reference WHERE REGEXP_LIKE(external_officer_ref,'^NAT26-[0-9]{8}-[0-9]{2}$') AND SUBSTR(source_code,1,10)='P5_ROSTER_')
 WHERE officer_id NOT IN (SELECT officer_id FROM academic_officer_phone);
 SELECT COUNT(*) INTO n FROM
 (SELECT officer_id,ROW_NUMBER() OVER(ORDER BY NLSSORT(external_officer_ref,'NLS_SORT=BINARY')) rn
  FROM officer_reference WHERE REGEXP_LIKE(external_officer_ref,'^NAT26-[0-9]{8}-[0-9]{2}$') AND SUBSTR(source_code,1,10)='P5_ROSTER_')
 r JOIN academic_officer_phone p ON p.officer_id=r.officer_id
 WHERE p.practice_number='070'||LPAD(TO_CHAR(MOD((r.rn-1)*104729+4178093,10000000),'FM0000000'),7,'0');
 IF n<>25958 THEN RAISE_APPLICATION_ERROR(-20892,'Academic number mapping mismatch'); END IF;
 SELECT COUNT(*) INTO n FROM academic_officer_phone;
 IF n<>25958 THEN RAISE_APPLICATION_ERROR(-20893,'Unexpected academic number count'); END IF;
 COMMIT;
END;
/
