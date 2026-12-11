-- File: 07_caller_commit_example.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Explicit caller COMMIT and deterministic cleanup
-- Oracle 21c | Execute as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- Real geographic data remains unchanged. Every officer/source/contact fixture is SYNTHETIC.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 190
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

-- This script deliberately COMMITs a synthetic source, verifies persistence,
-- then DELETEs and COMMITs cleanup. Run only on your authorized local PDB.
-- If interrupted after the first COMMIT, inspect/remove source P5_DEMO_COMMIT
-- manually after verifying it has no dependent personnel records.
SPOOL screenshots/phase5_commit_example_output.txt
SELECT USER AS db_user,SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
DECLARE v_count NUMBER;
BEGIN
 SELECT COUNT(*) INTO v_count FROM personnel_source WHERE source_code='P5_DEMO_COMMIT';
 IF v_count<>0 THEN
  RAISE_APPLICATION_ERROR(-20950,'Previous demo source exists; do not overwrite existing records.');
 END IF;
END;
/
INSERT INTO personnel_source(source_code,source_label,enabled_flag)
 VALUES('P5_DEMO_COMMIT','SYNTHETIC PHASE V COMMIT TEST','N');
COMMIT;
SELECT COUNT(*) AS committed_synthetic_source FROM personnel_source
 WHERE source_code='P5_DEMO_COMMIT';
DELETE FROM personnel_source WHERE source_code='P5_DEMO_COMMIT';
COMMIT;
SELECT COUNT(*) AS after_committed_cleanup FROM personnel_source
 WHERE source_code='P5_DEMO_COMMIT';
PROMPT The last SELECT must be 0 and first must be 1; do not claim PASS otherwise.
SPOOL OFF
