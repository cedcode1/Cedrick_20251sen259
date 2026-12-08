OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
CHARACTERSET AL32UTF8
INFILE 'data/staging/phase4_sources.csv'
BADFILE 'data/staging/phase4_sources.bad'
INSERT INTO TABLE stg_raw_source
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
 snapshot_id CHAR(40),
 country CHAR(60),
 source_title CHAR(600),
 source_date_text CHAR(50),
 source_version CHAR(50),
 dataset_version CHAR(50),
 license CHAR(100),
 code_standard CHAR(500),
 original_filename CHAR(150),
 source_url CHAR(600),
 original_git_sha CHAR(50)
)
