-- 11_public_citizen_api.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase IV: Public API facade: only citizen search and explicit saved-home methods.
-- Run as CEDRICK_ADMIN inside MON_20251SEN259_CEDRICK_AB_DB after 09_operational_api.sql.
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

-- IMPORTANT: ABANY_WEB MUST NOT have EXECUTE on PKG_ABANYERONDO.
-- That internal package also contains supervisor approval and personnel updates.
-- This definer-rights wrapper exposes ONLY citizen-safe entry points.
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
END pkg_abany_public;
/
SHOW ERRORS PACKAGE pkg_abany_public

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
END pkg_abany_public;
/
SHOW ERRORS PACKAGE BODY pkg_abany_public
SELECT object_name,object_type,status FROM user_objects
 WHERE object_name='PKG_ABANY_PUBLIC' ORDER BY object_type;
