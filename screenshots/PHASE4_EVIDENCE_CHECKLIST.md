# Phase IV - evidence checklist

**MANUAL_OWNER_PENDING** - no Phase IV Oracle output or screenshots have been produced or verified yet.

Capture **actual** local Oracle SQL*Plus/SQL Developer windows in PDB `MON_20251SEN259_CEDRICK_AB_DB` and commit the real query spools, not invented results.

- [ ] Target table schema, constraints ENABLED/VALIDATED
- [ ] Stage source roots 5; stage units 17,409; SQL*Loader .log zero rejected
- [ ] Source date conversion, raw audit counts and cleaning decisions
- [ ] Target source snapshots 5, provinces 5, districts 30, sectors 416, cells 2,142, villages 14,816; review flags 14
- [ ] PK/NN/FK/UQ/CK rejection examples with actual ORA errors
- [ ] CASCADE, SET NULL and NO ACTION demonstration, rollback confirmed
- [ ] Indexes in ABANY_IDX, `DBMS_XPLAN` BEFORE/AFTER output
- [ ] Results of join, GROUP BY, subquery and three views
- [ ] No source orphan rows or disabled/unvalidated constraints
- [ ] Physical ERD in approved tool and updated data dictionary match SQL tables
- [ ] Screenshot identifies target PDB and date/time

See [Phase IV execution guide](../database/PHASE4_README.md). Do not mark complete unless this evidence exists.

## Added required citizen-facing evidence (13 additional operational tables)

- [ ] Live Oracle `USER_TABLES` shows **20 permanent source/operational tables**, plus 2 separate staging tables.
- [ ] `USER_CONSTRAINTS` shows 26 FKs and all constraint states ENABLED/VALIDATED.
- [ ] Verified `VW_VERIFIED_DUTY_CONTACTS` and `PKG_ABANYERONDO` compile without errors.
- [ ] `database/tests/11_citizen_flow_tests.sql` genuinely runs on the owner's Oracle PDB, writes `screenshots/phase4_citizen_flow_output.txt` and shows all PASS cases.
- [ ] Screenshot demonstrates scheduled/approved officer is still hidden before supervisor attendance.
- [ ] Screenshot demonstrates approved contact is hidden until publication approval.
- [ ] Screenshot demonstrates citizen search in another location does not change saved home location.
- [ ] Screenshot demonstrates manual emergency release and new replacement attendance verification.
- [ ] Screenshot demonstrates authoritative suspension, duplicate/out-of-order event handling and upstream freshness checks.
- [ ] Screenshot shows no verified contacts => fallback indicator for official emergency 112.
- [ ] Node.js + Express + Handlebars citizen UI source is in `innovation/citizen-web/`; actual Oracle connection and manual browser/screenshot test is pending.
- [ ] Restricted ABANY_WEB account created; public website is never connected using CEDRICK_ADMIN.
- [ ] Real browser evidence of selected-area search, explicit saved home and honest emergency fallback.

Never claim these as PASS based on GitHub SQL files or simulated console text.

- [ ] `PKG_ABANY_PUBLIC` compiles VALID; `12_public_role_test.sql` demonstrates `ABANY_WEB` cannot execute the internal supervisor/official-event package or directly query operational/personnel records.
