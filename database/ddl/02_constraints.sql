-- 02_constraints.sql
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


-- Explicit PK / UQ constraints use ABANY_IDX for supporting indexes.
ALTER TABLE source_snapshot ADD CONSTRAINT pk_source_snapshot PRIMARY KEY(snapshot_id)
 USING INDEX TABLESPACE abany_idx ENABLE VALIDATE;
ALTER TABLE province ADD CONSTRAINT pk_province PRIMARY KEY(province_id)
 USING INDEX TABLESPACE abany_idx ENABLE VALIDATE;
ALTER TABLE district ADD CONSTRAINT pk_district PRIMARY KEY(district_id)
 USING INDEX TABLESPACE abany_idx ENABLE VALIDATE;
ALTER TABLE sector ADD CONSTRAINT pk_sector PRIMARY KEY(sector_id)
 USING INDEX TABLESPACE abany_idx ENABLE VALIDATE;
ALTER TABLE cell ADD CONSTRAINT pk_cell PRIMARY KEY(cell_id)
 USING INDEX TABLESPACE abany_idx ENABLE VALIDATE;
ALTER TABLE village ADD CONSTRAINT pk_village PRIMARY KEY(village_id)
 USING INDEX TABLESPACE abany_idx ENABLE VALIDATE;
ALTER TABLE village_review ADD CONSTRAINT pk_village_review PRIMARY KEY(review_id)
 USING INDEX TABLESPACE abany_idx ENABLE VALIDATE;

ALTER TABLE source_snapshot ADD CONSTRAINT uq_ss_filename UNIQUE(original_filename)
 USING INDEX TABLESPACE abany_idx ENABLE VALIDATE;
ALTER TABLE source_snapshot ADD CONSTRAINT uq_ss_source_url UNIQUE(source_url)
 USING INDEX TABLESPACE abany_idx ENABLE VALIDATE;
ALTER TABLE source_snapshot ADD CONSTRAINT uq_ss_gitsha UNIQUE(original_git_sha)
 USING INDEX TABLESPACE abany_idx ENABLE VALIDATE;
ALTER TABLE village_review ADD CONSTRAINT uq_vreview_village_reason UNIQUE(village_id, review_reason)
 USING INDEX TABLESPACE abany_idx ENABLE VALIDATE;

-- Keep core geography and required provenance protected against parent deletions.
ALTER TABLE province ADD CONSTRAINT fk_province_snapshot
 FOREIGN KEY(snapshot_id) REFERENCES source_snapshot(snapshot_id) ENABLE VALIDATE;
ALTER TABLE district ADD CONSTRAINT fk_district_province
 FOREIGN KEY(province_id) REFERENCES province(province_id) ENABLE VALIDATE;
ALTER TABLE sector ADD CONSTRAINT fk_sector_district
 FOREIGN KEY(district_id) REFERENCES district(district_id) ENABLE VALIDATE;
ALTER TABLE cell ADD CONSTRAINT fk_cell_sector
 FOREIGN KEY(sector_id) REFERENCES sector(sector_id) ENABLE VALIDATE;
ALTER TABLE village ADD CONSTRAINT fk_village_cell
 FOREIGN KEY(cell_id) REFERENCES cell(cell_id) ENABLE VALIDATE;

-- Source-derived review records depend on village existence, so CASCADE is safe
-- for that review ONLY. A review remains useful if source metadata is removed:
-- its optional source reference is SET NULL. The village stays protected.
ALTER TABLE village_review ADD CONSTRAINT fk_vreview_village
 FOREIGN KEY(village_id) REFERENCES village(village_id) ON DELETE CASCADE ENABLE VALIDATE;
ALTER TABLE village_review ADD CONSTRAINT fk_vreview_snapshot
 FOREIGN KEY(snapshot_id) REFERENCES source_snapshot(snapshot_id) ON DELETE SET NULL ENABLE VALIDATE;

ALTER TABLE source_snapshot ADD CONSTRAINT ck_ss_country
 CHECK(country = 'Rwanda') ENABLE VALIDATE;
ALTER TABLE village ADD CONSTRAINT ck_village_nep
 CHECK(source_nep IN ('GE','Microgrid','SAS')) ENABLE VALIDATE;
ALTER TABLE village_review ADD CONSTRAINT ck_vreview_reason
 CHECK(review_reason IN ('SAME_CELL_NAME','MANUAL_REVIEW')) ENABLE VALIDATE;
ALTER TABLE village_review ADD CONSTRAINT ck_vreview_status
 CHECK(review_status IN ('OPEN','CONFIRMED','RESOLVED')) ENABLE VALIDATE;

PROMPT Every PK, FK, UQ, CK is explicitly named, ENABLED and VALIDATED.

