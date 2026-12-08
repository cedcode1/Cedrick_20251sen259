# Phase IV - Oracle physical implementation

**Current status: PREPARED IN GITHUB, NOT EXECUTED ON YOUR ORACLE PDB.** Do not mark this phase complete until SQL*Loader, Oracle DDL/DML tests, actual plan comparison, and genuine screenshots are verified.

## Environment and source

- Student: IRAKOZE PEACE CEDRICK | 20251SEN259 | Monday Group I.
- Existing local Oracle 21c PDB from Phase III: `MON_20251SEN259_CEDRICK_AB_DB`.
- Connect as `CEDRICK_ADMIN`, not CDB root; password entered privately.
- Tablespace names: `ABANY_DATA` for data, `ABANY_IDX` for all PK/UQ/FK/search indexes.
- Five original untouched JSON files are in `data/raw/provinces/` and are verified by exact Git blob hashes.
- Phase II geographic totals: 5 provinces, 30 districts, 416 sectors, 2,142 cells, 14,816 villages (**17,409** real location records).
- The **seventh physical table** `VILLAGE_REVIEW` captures flags for 7 same-cell repeated-name groups = 14 distinct source IDs. It demonstrates CASCADE/SET NULL without destructive deletes to real geography.
- The seven target tables are 3NF; two all-text staging tables are pipeline-only.

## Run order - IMPORTANT

**Do not recreate the PDB, tablespaces or old Phase III objects. Do not rerun one-time CREATE statements after they succeed.**

1. From the **local repository root** run `python scripts/phase4_prepare_staging.py`. Requires Python 3.9+; generates `data/staging/phase4_sources.csv` (5 roots) and `data/staging/phase4_units.csv` (17,409 nested units), leaving the original JSON unchanged. The program aborts if any upstream Git hash or expected count differs. Keep the original JSON untouched.
2. In SQL*Plus or SQLcl, connect to the verified local **PDB service as CEDRICK_ADMIN**. Example (adjust listener host/port based on actual `lsnrctl status`): `sqlplus -L /nolog` then `CONNECT cedrick_admin@//localhost:1521/mon_20251sen259_cedrick_ab_db`; enter lab password only when prompted. Confirm `SELECT USER,SYS_CONTEXT('USERENV','CON_NAME') FROM dual;`.
3. `@database/ddl/01_create_tables.sql` - creates seven empty 3NF tables and one sequence in ABANY_DATA.
4. `@database/ddl/02_constraints.sql` - all named PK/FK/NN/UQ/CK ENABLE VALIDATE, constraint indexes in ABANY_IDX.
5. `@database/dml/05_staging_load.sql` - creates all-text staging tables. The script does NOT silently load JSON; SQL*Loader actually imports derived CSV.
6. Exit SQL*Plus to terminal and run **two SQL*Loader commands** (from repo root; credential prompt, no password on command line):
   ```text
   sqlldr userid=cedrick_admin@//localhost:1521/mon_20251sen259_cedrick_ab_db control=database/dml/stg_sources.ctl log=data/staging/sources.log
   sqlldr userid=cedrick_admin@//localhost:1521/mon_20251sen259_cedrick_ab_db control=database/dml/stg_locations.ctl log=data/staging/units.log
   ```
   Read the log files and ensure **0 rejected/bad rows**, 5 roots and 17,409 units. If your SQL*Loader version or quoting differs, adjust *client syntax* only; do not embed credentials in a tracked file.
7. Reconnect as CEDRICK_ADMIN. Run `SELECT COUNT(*) FROM stg_raw_unit;` (17,409), `SELECT COUNT(*) FROM stg_raw_source;` (5). Then `@database/dml/06_clean.sql` (preserves IDs, logs 0 verified duplicates, 7 repeated-name groups, 44 uppercase sectors, and source-date conversion readiness).
8. `@database/dml/07_load_tables.sql` - copies data parent-first into seven tables. Expected 5+5+30+416+2,142+14,816+14 reviews.
9. `@database/ddl/03_indexes.sql` - indexes all FK columns and demonstrates a before/after `DBMS_XPLAN` for a case-insensitive village lookup **on loaded data**.
10. `@database/ddl/04_views.sql` - reporting join, GROUP BY district counts, and `WITH READ ONLY` public location view.
11. `@database/tests/08_constraint_tests.sql` - genuine rejected inserts for PK/FK/NN/UQ/CK, plus positive DEFAULT check. Uses SAVEPOINT/ROLLBACK.
12. `@database/tests/09_cascade_tests.sql` - real Oracle CASCADE, SET NULL and NO ACTION tests using safely rolled-back fixtures only.
13. `@database/tests/10_validation.sql` and `@queries/phase4_queries.sql` - count reconciliation, orphans, ENABLED/VALIDATED, queries/views.

## Critical grading checks

- The final ERD is `docs/design/erd.png`, with editable diagram source `docs/design/erd.drawio`. The supporting DOT file is present for reproducible PNG rendering. Open the editable `.drawio` in diagrams.net and export a PNG if you need a diagram produced specifically by the approved tool.
- `docs/design/data_dictionary.md` contains the Phase II logical baseline plus the seven-table physical types, nullability, constraints, reasons, FK policies and index choices.
- Data conversion: source_date text is checked before converting to Oracle DATE. External source IDs and `nep` labels remain text.
- Verified zero duplicate **IDs**. Seven repeated village-name groups have **distinct IDs**; do **NOT** merge or delete them based solely on spelling.
- SQL*Loader control files explicitly use text columns and AL32UTF8. All source inputs are local generated CSV derived from unedited JSON; conversion files are *not* the original raw data.
- Oracle does not support `ON UPDATE CASCADE`. Source IDs should normally be immutable; changing one requires verified mapping and carefully ordered parent/child updates in an audited transaction.
- Native generated indexes from PK/UQ use `ABANY_IDX`; other FK/composite indexes are created there too.

## Genuine evidence to upload

In `screenshots/`, save actual local screenshots with **PDB name, the connected user, and date/time where possible**, plus these script-produced text logs:
`phase4_cleaning_output.txt`, `phase4_load_output.txt`,
`phase4_constraint_tests_output.txt`, `phase4_delete_rules_output.txt`,
`phase4_validation_output.txt`, `phase4_query_results.txt`.

Also capture screenshots of the ERD, executed `DBMS_XPLAN` before/after output, staging/target counts, a PK/FK/CK failure with the Oracle error, the three delete rule results, and the three queried views. Never invent results or screenshots. The assistant cannot directly run the local Oracle service from GitHub.

## Failure and recovery

- **PDB connect fails:** verify service registration and port first; do not revert to CDB$ROOT.
- **Missing ABANY_IDX:** Phase III verification already documents it. Investigate current PDB and privileges, do not recreate tablespaces casually.
- **SQL*Loader rejects rows:** inspect .log/.bad; fix parser or character encoding, **never edit the raw JSON**.
- **Tables already exist:** run read-only validation first and do not rerun 01/02/05 or 07 blindly.
- **Constraint rejects source data:** investigate true source discrepancy, do not disable/leave constraints unvalidated.
- **Optimizer chooses full scan AFTER index:** keep the genuine plan and explain why selectivity/stats can cause that, rather than fabricating an improvement.

**Phase IV status: CODE_WRITTEN; LIVE_ORACLE_PENDING; REAL_SCREENSHOTS_PENDING.**
