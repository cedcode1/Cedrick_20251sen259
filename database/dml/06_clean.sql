-- 06_clean.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase IV - Oracle 21c, target PDB: MON_20251SEN259_CEDRICK_AB_DB
-- Connect as CEDRICK_ADMIN to this PDB, not SYS/CDB$ROOT.

SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET VERIFY OFF
SET LINESIZE 185
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK


-- Only staging is changed. Original JSON stays byte-identical in data/raw/.
-- Exact source IDs remain distinct. Do NOT delete seven same-cell name groups;
-- those records have unique IDs and may describe genuinely distinct villages.
SPOOL screenshots/phase4_cleaning_output.txt
SELECT USER AS connected_user, SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
 TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS captured_at FROM dual;
PROMPT === PRE-CLEAN RAW DATA QUALITY AUDIT ===
SELECT COUNT(*) AS loaded_units FROM stg_raw_unit;
SELECT COUNT(*) AS loaded_source_files FROM stg_raw_source;
SELECT raw_level,COUNT(*) AS rows_loaded FROM stg_raw_unit GROUP BY raw_level ORDER BY raw_level;
SELECT COUNT(*) AS rows_that_need_trimming FROM stg_raw_unit
 WHERE raw_id<>TRIM(raw_id) OR raw_name<>TRIM(raw_name)
 OR raw_parent_id<>TRIM(raw_parent_id);
SELECT COUNT(*) AS duplicate_raw_ids FROM
 (SELECT raw_id FROM stg_raw_unit GROUP BY raw_id HAVING COUNT(*)>1);
SELECT COUNT(*) AS uppercase_sector_names_preserved FROM stg_raw_unit
 WHERE raw_level='sector' AND raw_name=UPPER(raw_name);
SELECT COUNT(*) AS repeated_village_name_groups FROM (
 SELECT raw_parent_id, UPPER(TRIM(raw_name)) AS lookup_name
 FROM stg_raw_unit WHERE raw_level='village'
 GROUP BY raw_parent_id,UPPER(TRIM(raw_name)) HAVING COUNT(*)>1
);
SELECT COUNT(*) AS bad_source_dates FROM stg_raw_source
 WHERE VALIDATE_CONVERSION(source_date_text AS DATE,'YYYY-MM-DD')<>1;

-- Fail closed on unexpected snapshot, key, missing parent, or NEP values.
DECLARE
  n NUMBER;
BEGIN
  SELECT COUNT(*) INTO n FROM stg_raw_unit;
  IF n<>17409 THEN RAISE_APPLICATION_ERROR(-20100,'Expected 17,409 original administrative objects'); END IF;
  SELECT COUNT(*) INTO n FROM stg_raw_source;
  IF n<>5 THEN RAISE_APPLICATION_ERROR(-20101,'Expected exactly 5 original source files'); END IF;
  SELECT COUNT(*) INTO n FROM
    (SELECT raw_id FROM stg_raw_unit GROUP BY raw_id HAVING COUNT(*)>1);
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20102,'Duplicate source IDs: do not silently remove them'); END IF;
  SELECT COUNT(*) INTO n FROM stg_raw_unit
   WHERE raw_id IS NULL OR TRIM(raw_id) IS NULL OR raw_name IS NULL OR TRIM(raw_name) IS NULL;
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20103,'Missing IDs or names'); END IF;
  SELECT COUNT(*) INTO n FROM stg_raw_source
    WHERE VALIDATE_CONVERSION(source_date_text AS DATE,'YYYY-MM-DD')<>1;
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20104,'Invalid source date text'); END IF;
  SELECT COUNT(*) INTO n FROM stg_raw_unit
    WHERE raw_level='village' AND raw_nep NOT IN ('GE','Microgrid','SAS');
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20105,'Unknown source NEP category'); END IF;
  SELECT COUNT(*) INTO n
  FROM stg_raw_unit child
  WHERE child.raw_level IN ('district','sector','cell','village')
    AND NOT EXISTS (SELECT 1 FROM stg_raw_unit parent
                    WHERE parent.raw_id=child.raw_parent_id
                      AND parent.raw_level=CASE child.raw_level
                        WHEN 'district' THEN 'province'
                        WHEN 'sector' THEN 'district'
                        WHEN 'cell' THEN 'sector'
                        WHEN 'village' THEN 'cell' END);
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20106,'Stage has orphan parent references'); END IF;
  DBMS_OUTPUT.PUT_LINE('CLEAN-PREFLIGHT PASS: real IDs, source dates, NEP and parents validated');
END;
/

-- Preserve raw columns. Populate the parallel clean columns with TRIM.
-- The actual number of changed values is reported ABOVE (expected 0 for 2019 source).
UPDATE stg_raw_unit SET clean_id=TRIM(raw_id), clean_name=TRIM(raw_name),
 clean_parent_id=TRIM(raw_parent_id);
COMMIT;

PROMPT === CLEANING DECISIONS ===
PROMPT Source IDs renamed: 0; duplicate source ID rows removed: 0.
PROMPT Spelling merges: 0 (not independently verified; do not merge same-cell names).
PROMPT 44 uppercase sector names preserved in original case; search uses UPPER() index.
PROMPT 7 same-cell repeated-name GROUPS are flagged for follow-up, not deleted.
PROMPT Source dates remain TEXT in staging and convert via TO_DATE in final load.
SPOOL OFF

