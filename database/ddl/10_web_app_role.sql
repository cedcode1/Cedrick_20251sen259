-- 10_web_app_role.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase IV: optional least-privilege Node.js citizen service account.
-- Connect as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- Run ONCE after public package compilation (11_public_citizen_api.sql); NEVER use the PDB's DBA account in Express.
SET ECHO OFF
SET VERIFY OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ACCEPT web_password CHAR PROMPT 'Choose strong local app user password (hidden): ' HIDE
CREATE USER abany_web IDENTIFIED BY "&&web_password"
 DEFAULT TABLESPACE abany_data TEMPORARY TABLESPACE abany_temp;
UNDEFINE web_password
GRANT CREATE SESSION TO abany_web;
GRANT EXECUTE ON pkg_abany_public TO abany_web;
GRANT SELECT ON province TO abany_web;
GRANT SELECT ON district TO abany_web;
GRANT SELECT ON sector TO abany_web;
GRANT SELECT ON cell TO abany_web;
GRANT SELECT ON village TO abany_web;
-- No direct SELECT on OFFICER_REFERENCE, DUTY_ASSIGNMENT,
-- PUBLIC_DUTY_CONTACT, PERSONNEL_EVENT or CITIZEN_LOCATION_PREF.
-- All approved citizen lookup and preference access passes through PUBLIC package only. Internal supervisor/authoritative event routines are NOT granted.
PROMPT Restricted ABANY_WEB account created and granted SELECT geography / EXECUTE package.
