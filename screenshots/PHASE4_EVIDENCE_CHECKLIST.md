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
