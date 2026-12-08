-- File: 03_tablespaces.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I (mon)
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase III: Oracle pluggable database creation
-- PDB: mon_20251sen259_cedrick_ab_db | Admin: cedrick_admin

-- Run ONCE as SYSDBA. Requires OMF for unnamed DATAFILE/TEMPFILE.
-- Do not rerun if these tablespaces already exist.
SET ECHO ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ALTER SESSION SET CONTAINER = mon_20251sen259_cedrick_ab_db;
SHOW CON_NAME
CREATE TABLESPACE abany_data
 DATAFILE SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE 1G;
CREATE TABLESPACE abany_idx
 DATAFILE SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;
CREATE TEMPORARY TABLESPACE abany_temp
 TEMPFILE SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;
ALTER USER cedrick_admin DEFAULT TABLESPACE abany_data
 TEMPORARY TABLESPACE abany_temp;
ALTER USER cedrick_admin QUOTA UNLIMITED ON abany_data;
ALTER USER cedrick_admin QUOTA UNLIMITED ON abany_idx;
SELECT username, default_tablespace, temporary_tablespace FROM dba_users
 WHERE username='CEDRICK_ADMIN';
SELECT tablespace_name, contents, status FROM dba_tablespaces
 WHERE tablespace_name IN ('ABANY_DATA','ABANY_IDX','ABANY_TEMP');
