# ABANYERONDO Phase IV - Local Oracle execution agent brief

**Mission:** Finish Phase IV on the student's actual Windows Oracle 21c installation. GitHub contains the complete drafted SQL, staging converter, tests, dictionary and draw.io physical ERD. **Do not repeat Phase III**, recreate the PDB, invent results, or edit the five raw files.

Student: IRAKOZE PEACE CEDRICK | ID 20251SEN259 | Monday Group I.
Repo: https://github.com/cedcode1/Cedrick_20251sen259
Local PDB: `MON_20251SEN259_CEDRICK_AB_DB`; authorized PDB account `CEDRICK_ADMIN`.
Tablespaces: `ABANY_DATA`, `ABANY_IDX`. Oracle: 21.3 Enterprise Edition, Windows.

1. Pull latest repo changes, read lecturer's Phase IV PDF, `database/PHASE4_README.md`, `docs/design/data_dictionary.md` and Phase II source profile. Confirm the actual Oracle PDB identity as `CEDRICK_ADMIN` before issuing any DDL.
2. Check that the existing seven target tables and two staging tables are absent before executing one-time scripts. If any exist, inspect their schema and contents; never drop existing records simply to rerun. Create a clear recovery plan before changes.
3. Run `python scripts/phase4_prepare_staging.py` and inspect its source-hash/count output. It must preserve all original JSON bytes. Confirm 17,409 geographic objects and five source snapshots; do not merge seven repeated-name groups (IDs differ).
4. Follow the **exact tested-order plan** in `database/PHASE4_README.md` (01 tables, 02 constraints, 05 staging creation, two SQL*Loader imports, 06 clean, 07 parent-first load, 03 indexes, 04 views, 08/09 tests, 10 validation, queries). Run from the repository root, with SQL*Plus/SQLcl and SQL*Loader authorized local connectivity. Never store the password in source or logs. Do not run against `CDB$ROOT`.
5. For every step, record the actual Oracle command, outcome, and any ORA/SQL*Loader error. Make minimal version-compatible repairs when needed, with explanation and regression check. Never claim a PASS based on code presence alone.
6. Check all PK/FK/NN/UQ/CK constraints are ENABLED/VALIDATED and have descriptive names. Demonstrate one rejected operation each for PK/FK/NN/UQ/CK, and positive DEFAULT behavior. Show genuine Oracle codes.
7. Validate CASCADE, SET NULL and default NO ACTION using the **transaction-scoped fixtures** in `09_cascade_tests.sql`. Their rollback must leave all true administrative data unchanged.
8. Confirm all FK columns indexed, including composite/function-based village lookup index; capture genuine `DBMS_XPLAN` before/after plans from real 14,816-row village table. If the optimizer prefers a full scan after index, explain honestly and do not fake an improvement.
9. Validate three views, joins, GROUP BY and subquery; compare raw staging geography count 17,409 with final levels (5,30,416,2142,14816), five metadata file roots and 14 **derived review flags** (not new geographic villages). Check no orphan rows or disabled constraints.
10. Open `docs/design/erd.drawio` using diagrams.net. Confirm cardinality/optionality, PK/FK/UQ/CK and all seven physical tables match actual schema. Export the final `docs/design/erd.png` from diagrams.net if needed; do not substitute a diagram depicting a different table design.
11. Capture **real screenshots** identifying target PDB, timestamps and applicable errors, test outputs, SQL*Loader status, query output, GUI model and plans. Upload the exact real spooled outputs in `screenshots/`. Do not create mock screenshots or invented PASS claims. **Never publish secrets.**
12. Update `database/PHASE4_README.md`, root README and an evidence index only for verified results, commit permitted fixes/evidence to main with meaningful messages, and return commit links.
13. Do not change or restart the CDB or ARCHIVELOG settings; Phase III is already complete. Seek explicit permission before destructive changes, dropping tables, altering storage or affecting other PDBs.

**End-of-run report required:** Oracle version/PDB and user; per-script actual status; stage/target counts; constraint statuses; five negative tests and three delete rules; index plan comparison; view results; actual evidence filenames; GitHub commit URL; and any FAIL/BLOCKED/MANUAL_OWNER_PENDING items. Only mark Phase IV complete when real Oracle output and genuine screenshots support all lecturer requirements.

**START NOW:** inspect the existing repo and current PDB. Do not ask the owner to re-explain already specified project settings. Ask only for access/credential input or approval when necessary.
