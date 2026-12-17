-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
-- Public facade exposes only an opaque availability revision, without officer or audit details.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DECLARE n NUMBER; BEGIN
 IF USER<>'CEDRICK_ADMIN' OR SYS_CONTEXT('USERENV','CON_NAME')<>'MON_20251SEN259_CEDRICK_AB_DB' THEN RAISE_APPLICATION_ERROR(-20895,'Wrong PDB or schema'); END IF;
 SELECT COUNT(*) INTO n FROM user_objects WHERE object_name='PKG_ABANY_PUBLIC' AND object_type IN ('PACKAGE','PACKAGE BODY') AND status='VALID';
 IF n<>2 THEN RAISE_APPLICATION_ERROR(-20895,'Public API must be valid'); END IF;
END;
/
CREATE OR REPLACE PACKAGE pkg_abany_public AUTHID DEFINER AS
 PROCEDURE save_home(p_client_key IN VARCHAR2,p_village_id IN VARCHAR2);
 PROCEDURE get_home(p_client_key IN VARCHAR2,p_village_id OUT VARCHAR2);
 PROCEDURE search_contacts(p_search_level IN VARCHAR2,p_search_key IN VARCHAR2,
  p_client_key IN VARCHAR2,p_results OUT SYS_REFCURSOR,
  p_result_count OUT NUMBER,p_fallback OUT CHAR);
 PROCEDURE search_demo_duty(p_search_level IN VARCHAR2,p_search_key IN VARCHAR2,
  p_client_key IN VARCHAR2,p_results OUT SYS_REFCURSOR,p_result_count OUT NUMBER,p_fallback OUT CHAR);
 PROCEDURE search_demo_duty(p_search_level IN VARCHAR2,p_search_key IN VARCHAR2,
  p_client_key IN VARCHAR2,p_results OUT SYS_REFCURSOR,p_result_count OUT NUMBER,p_fallback OUT CHAR,p_checked_at OUT VARCHAR2);
 PROCEDURE get_availability_revision(p_revision OUT VARCHAR2);
END pkg_abany_public;
/
CREATE OR REPLACE PACKAGE BODY pkg_abany_public AS
 PROCEDURE save_home(p_client_key IN VARCHAR2,p_village_id IN VARCHAR2) IS
 BEGIN
   pkg_abanyerondo.save_home(p_client_key,p_village_id);
 END;
 PROCEDURE get_home(p_client_key IN VARCHAR2,p_village_id OUT VARCHAR2) IS
 BEGIN
   pkg_abanyerondo.get_home(p_client_key,p_village_id);
 END;
 PROCEDURE search_contacts(p_search_level IN VARCHAR2,p_search_key IN VARCHAR2,
  p_client_key IN VARCHAR2,p_results OUT SYS_REFCURSOR,
  p_result_count OUT NUMBER,p_fallback OUT CHAR) IS
 BEGIN
   pkg_abanyerondo.search_contacts(p_search_level,p_search_key,p_client_key,
    p_results,p_result_count,p_fallback);
 END;
 PROCEDURE search_demo_duty(p_search_level IN VARCHAR2,p_search_key IN VARCHAR2,
  p_client_key IN VARCHAR2,p_results OUT SYS_REFCURSOR,p_result_count OUT NUMBER,p_fallback OUT CHAR) IS
 BEGIN
   pkg_abanyerondo.search_contacts(p_search_level,p_search_key,p_client_key,p_results,p_result_count,p_fallback,'Y');
 END;
 PROCEDURE search_demo_duty(p_search_level IN VARCHAR2,p_search_key IN VARCHAR2,
  p_client_key IN VARCHAR2,p_results OUT SYS_REFCURSOR,p_result_count OUT NUMBER,p_fallback OUT CHAR,p_checked_at OUT VARCHAR2) IS
 BEGIN
   p_checked_at:=TO_CHAR(SYS_EXTRACT_UTC(SYSTIMESTAMP),'YYYY-MM-DD"T"HH24:MI:SS.FF3"Z"');
   pkg_abanyerondo.search_contacts(p_search_level,p_search_key,p_client_key,p_results,p_result_count,p_fallback,'V');
 END;
 PROCEDURE get_availability_revision(p_revision OUT VARCHAR2) IS
 BEGIN
  SELECT RAWTOHEX(STANDARD_HASH(TO_CHAR(NVL(MAX(audit_id),0)),'SHA256')) INTO p_revision
  FROM p5_workflow_audit WHERE action_kind IN ('REPORTED_UNAVAILABLE','REPORTED_RESTORED');
 END;
END pkg_abany_public;
/
DECLARE n NUMBER; BEGIN
 SELECT COUNT(*) INTO n FROM user_objects WHERE object_name='PKG_ABANY_PUBLIC' AND object_type IN ('PACKAGE','PACKAGE BODY') AND status='VALID';
 IF n<>2 THEN RAISE_APPLICATION_ERROR(-20895,'Public API compilation failed'); END IF;
END;
/
