OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
CHARACTERSET AL32UTF8
INFILE 'data/staging/phase4_units.csv'
BADFILE 'data/staging/phase4_units.bad'
INSERT INTO TABLE stg_raw_unit
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
 raw_file CHAR(150),
 raw_level CHAR(30),
 raw_id CHAR(500),
 raw_name CHAR(400),
 raw_parent_id CHAR(500),
 raw_nep CHAR(100)
)
