-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Owner read-only verification AFTER initial national save, never used to modify live data.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SELECT USER,SYS_CONTEXT('USERENV','CON_NAME'),SYSTIMESTAMP FROM dual;
DECLARE n NUMBER;
 PROCEDURE expect(p_actual NUMBER,p_expected NUMBER,p_label VARCHAR2) IS BEGIN
  DBMS_OUTPUT.PUT_LINE(p_label||' expected='||p_expected||' actual='||p_actual);
  IF p_actual<>p_expected THEN RAISE_APPLICATION_ERROR(-20763,'Mismatch: '||p_label); END IF;
 END;
BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN RAISE_APPLICATION_ERROR(-20895,'Wrong PDB/schema'); END IF;
 SELECT COUNT(*) INTO n FROM personnel_source WHERE REGEXP_LIKE(source_code,'^P5_ROSTER_NAT26_[0-9]{3}$'); expect(n,53,'National synthetic sources');
 SELECT COUNT(*) INTO n FROM personnel_roster_document WHERE REGEXP_LIKE(source_code,'^P5_ROSTER_NAT26_[0-9]{3}$') AND REGEXP_LIKE(document_id,'^NAT26_[0-9]{3}_INITIAL$'); expect(n,53,'Initial complete documents');
 SELECT COUNT(*) INTO n FROM officer_reference WHERE REGEXP_LIKE(source_code,'^P5_ROSTER_NAT26_[0-9]{3}$'); expect(n,25958,'Imported national officers');
 SELECT COUNT(DISTINCT external_officer_ref) INTO n FROM officer_reference WHERE REGEXP_LIKE(source_code,'^P5_ROSTER_NAT26_[0-9]{3}$'); expect(n,25958,'Unique officer references');
 SELECT COUNT(DISTINCT current_village_id) INTO n FROM officer_reference WHERE REGEXP_LIKE(source_code,'^P5_ROSTER_NAT26_[0-9]{3}$'); expect(n,14816,'Villages represented');
 SELECT COUNT(*) INTO n FROM cell c WHERE (SELECT COUNT(*) FROM officer_reference o JOIN village v ON v.village_id=o.current_village_id WHERE v.cell_id=c.cell_id AND REGEXP_LIKE(o.source_code,'^P5_ROSTER_NAT26_[0-9]{3}$'))<12; expect(n,0,'Cells below 12 officers');
 SELECT COUNT(*) INTO n FROM officer_reference WHERE REGEXP_LIKE(source_code,'^P5_ROSTER_NAT26_[0-9]{3}$') AND (public_alias NOT LIKE 'SYNTHETIC %' OR roster_present_flag<>'Y' OR eligibility_status<>'ACTIVE'); expect(n,0,'Unexpected initial roster state');
 SELECT COUNT(*) INTO n FROM province; expect(n,5,'Provinces');
 SELECT COUNT(*) INTO n FROM district; expect(n,30,'Districts');
 SELECT COUNT(*) INTO n FROM sector; expect(n,416,'Sectors');
 SELECT COUNT(*) INTO n FROM cell; expect(n,2142,'Cells');
 SELECT COUNT(*) INTO n FROM village; expect(n,14816,'Villages');
END;
/
