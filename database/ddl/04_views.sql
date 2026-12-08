-- 04_views.sql
-- Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase IV - Oracle 21c, target PDB: MON_20251SEN259_CEDRICK_AB_DB
-- Connect as CEDRICK_ADMIN to the PDB service; NOT CDB$ROOT. No credentials embedded.

SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET VERIFY OFF
SET LINESIZE 180
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK


-- View 1: readable province/district/sector/cell/village geography.
CREATE OR REPLACE VIEW vw_village_location AS
 SELECT v.village_id, v.village_name, v.source_nep, v.cell_id,
        c.cell_name, s.sector_id, s.sector_name,
        d.district_id, d.district_name, p.province_id, p.province_name
 FROM village v JOIN cell c ON c.cell_id=v.cell_id
 JOIN sector s ON s.sector_id=c.sector_id
 JOIN district d ON d.district_id=s.district_id
 JOIN province p ON p.province_id=d.province_id;

-- View 2: GROUP BY counts of real villages per district.
CREATE OR REPLACE VIEW vw_district_counts AS
 SELECT p.province_name, d.district_id, d.district_name,
        COUNT(DISTINCT s.sector_id) AS sector_count,
        COUNT(DISTINCT c.cell_id) AS cell_count,
        COUNT(v.village_id) AS village_count
 FROM district d JOIN province p ON p.province_id=d.province_id
 LEFT JOIN sector s ON s.district_id=d.district_id
 LEFT JOIN cell c ON c.sector_id=s.sector_id
 LEFT JOIN village v ON v.cell_id=c.cell_id
 GROUP BY p.province_name,d.district_id,d.district_name;

-- View 3: public/read-only geography; never expose source internals or
-- allow application users to change source rows through this view.
CREATE OR REPLACE VIEW vw_public_villages AS
 SELECT village_id, village_name, cell_id FROM village
 WITH READ ONLY CONSTRAINT ck_vw_public_villages_ro;

PROMPT === REPORTING VIEW SAMPLE ===
SELECT * FROM vw_village_location WHERE ROWNUM<=5;
PROMPT === SUMMARY VIEW SAMPLE ===
SELECT * FROM vw_district_counts WHERE ROWNUM<=5;
PROMPT === READ ONLY VIEW SAMPLE ===
SELECT * FROM vw_public_villages WHERE ROWNUM<=5;

