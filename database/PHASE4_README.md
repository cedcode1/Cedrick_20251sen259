# Phase IV - COMPLETE ABANYERONDO schema: citizen + authority

**Status: LIVE ORACLE AND HTTP TESTS PASSED ON 8 DECEMBER 2026.** Homepage, no-result and prior mobile screenshots exist; the saved-home and post-fix mobile captures remain owner pending. The evidence index is [here](../screenshots/PHASE4_EVIDENCE_CHECKLIST.md).

## Existing environment / nonnegotiable scope

- Student: IRAKOZE PEACE CEDRICK · 20251SEN259 · Monday Group I.
- Oracle 21c PDB: `MON_20251SEN259_CEDRICK_AB_DB`; local owner account `CEDRICK_ADMIN`.
- Tablespaces: `ABANY_DATA` for permanent data, `ABANY_IDX` for constraint/search indexes. Preserve completed Phase III; do not recreate PDB or change ARCHIVELOG.
- Keep all five unchanged 2019-source JSON files (5 provinces, 30 districts, 416 sectors, 2,142 cells, 14,816 villages = 17,409 real geography records).
- The physical core contains **20 permanent tables**: **7 geography/provenance/review tables** and **13 citizen/operational tables**; 2 all-text staging tables are separate load infrastructure.
- Every officer, supervisor, patrol assignment and duty contact used for a demonstration must be **synthetic**; do not invent real public Abanyerondo numbers.
- [Permanent citizen-first design rule](../docs/requirements/project_scope.md#permanent-non-negotiable-citizen-first-end-to-end-coverage) applies to every later phase.

## Functional workflows modeled in Phase IV

**Authorities:** external personnel system supplies authoritative officers, areas and official status updates; this application creates shifts and posts, automatically proposes assignments, permits authorized supervisor overrides and emergency replacement, confirms attendance, and audits actions.

**Citizens:** select village/cell/sector/district or explicitly save home village, search a different area without overwriting home, receive only verified on-duty *approved duty-channel* contacts, or see official 112 fallback if no suitable verified contact exists. Searches are audited. The public results are produced by Oracle's `VW_VERIFIED_DUTY_CONTACTS` and `PKG_ABANYERONDO.SEARCH_CONTACTS`, **not** by reading all scheduled officers or hardcoding contacts in Express.

**Important boundary:** the local web prototype (`innovation/citizen-web/`) has passed live HTTP and Oracle integration tests using `ABANY_WEB`. This is an academic demonstration; authenticated external feeds, supervisor sessions and production deployment security remain future work.

## Run order on the local PDB (do not rerun already-created objects)

From the repository root, on your authorized Oracle installation:

1. Inspect PDB service, user, tablespaces and existing objects first. If any Phase IV tables are already present, **stop and reconcile**; do not drop/recreate them without an owner-approved migration.
2. `python scripts/phase4_prepare_staging.py`: generates the derived CSVs from unchanged JSON and verifies exact raw Git hashes / 17,409 source objects.
3. Connect to the **PDB** in SQL*Plus/SQLcl as `CEDRICK_ADMIN`, with the password entered privately. Check `SELECT USER,SYS_CONTEXT('USERENV','CON_NAME') FROM dual;`.
4. `@database/ddl/01_create_tables.sql` — seven original reference/source/review tables.
5. `@database/ddl/02_constraints.sql` — original geography constraints.
6. `@database/dml/05_staging_load.sql` — two all-text staging tables.
7. Exit to shell and run SQL*Loader for both control files, after verifying listener and host:
   ```text
   set LOCAL=//pc:1521/mon_20251sen259_cedrick_ab_db
   sqlldr userid=cedrick_admin control=database/dml/stg_sources.ctl log=screenshots/phase4_sqlldr_sources.log
   sqlldr userid=cedrick_admin control=database/dml/stg_locations.ctl log=screenshots/phase4_sqlldr_units.log
   ```
   Confirm log files show 5 root records, 17,409 location units, **zero rejected rows**. Never commit credentials.
8. `@database/dml/06_clean.sql`: preserve original IDs; validate exact duplicates, parent references and source date conversion. Seven identical-name groups have unique IDs and must **not** be merged without evidence.
9. `@database/dml/07_load_tables.sql`: parent-first load; expect 5 snapshot, 5 province, 30 district, 416 sector, 2,142 cell, 14,816 village and 14 derived review flag rows.
10. `@database/ddl/03_indexes.sql` — core FK indexes and before/after real `DBMS_XPLAN` for composite/function-based village index.
11. `@database/ddl/04_views.sql` — three original geographic reporting/summary/read-only views.
12. `@database/ddl/05_operational_tables.sql` — 13 additional operational tables; external personnel, posts/coverage, shifts, assignments, attendance, public duty contacts, citizen saved location and lookup audit.
13. `@database/ddl/06_operational_constraints.sql` — 13 more PKs; named UQ, FK, CK and NN constraints.
14. `@database/ddl/07_operational_indexes.sql` — all remaining FK/search path indexes in ABANY_IDX.
15. `@database/ddl/08_operational_views.sql` — gated citizen-visible duty contact view, internal supervisor scheduling view and coverage summary.
16. `@database/ddl/09_operational_api.sql` — package with actual automatic shift-plan proposal generator (one eligible officer per covered post), supervisor approval, actual attendance, emergency release/replacement, authoritative external status events, explicit saved-home update and safe citizen lookup.
17. `@database/tests/08_constraint_tests.sql` and `@database/tests/09_cascade_tests.sql` — original real negative constraint/delete-rule tests using safe rollback.
18. `@database/tests/11_citizen_flow_tests.sql` — **synthetic, self-rollback** end-to-end Oracle acceptance tests: no attendance => hidden; no public approval => hidden; area search; saved home preserved; fresh external data required; manual replacement requires new check-in; suspension immediately hidden; duplicate event ignored; older transfer does not overwrite new state; audit and fallback.
19. `@database/tests/10_validation.sql` and `@queries/phase4_queries.sql` — full phase verification on real geography. Add operational constraint/object status verification and genuine screenshot evidence.
20. After `PKG_ABANYERONDO` compiles VALID, run `@database/ddl/11_public_citizen_api.sql` to compile a separate definer-rights public-only facade. This facade must NOT expose personnel events or supervisor operations.
21. Run `@database/ddl/10_web_app_role.sql` once to create restricted `ABANY_WEB` login; grant EXECUTE only on `PKG_ABANY_PUBLIC`, never on the internal package (enter strong password privately).
22. Run `@database/tests/12_public_role_test.sql` to verify citizen account has no direct supervisor-package or duty/personnel table rights.
23. In `innovation/citizen-web/`, run `npm install`, `npm run check`, configure untracked `.env` for ABANY_WEB, then `npm start`. Open http://127.0.0.1:3000 and test actual Oracle location searching, saved-home behavior and honest 112 fallback. A real positive result requires an approved synthetic duty fixture; the rollback SQL tests leave no fake contacts.
24. Run `@database/tests/13_public_login_tests.sql` while connected as `ABANY_WEB`; it tests allowed geography/facade access and denied personnel, duty, internal package, DDL and DML access. Keep credentials private.
25. Commit genuine spooled text outputs showing PDB, user identity and timestamps. Follow the citizen-side evidence matrix for the remaining owner captures.

## Grading and safety checks

- Final physical ERD is [draw.io source](../docs/design/erd.drawio) and [PNG](../docs/design/erd.png), with 20 tables and 26 FKs. Original Phase II ERD remains archived separately.
- [Full Phase IV data dictionary](../docs/design/data_dictionary.md) includes all original geography and **81 operational columns** with purposes, data types, nullability and relationship decisions.
- PK, FK, NN, UQ, CK and DEFAULT behavior passed actual tests. All **table** constraints (P/U/R/C) are ENABLED/VALIDATED. Oracle's read-only **view** marker `CK_VW_PUBLIC_VILLAGES_RO` is type O, ENABLED/NOT VALIDATED; UPDATE on that view is rejected with ORA-42399. Three referential-action tests and a real plan comparison are captured.
- Public results MUST satisfy: current authorized officer, approved assignment, confirmed attendance, active shift, post coverage for selected area, public contact approval and freshness. Never equate *scheduled* with *available*.
- The external system alone decides dismissals, suspensions or transfers; ABANYERONDO imports and enforces those decisions but does not create them.
- **The internal database procedure checks authority records, but production supervisor authorization also requires a genuinely authenticated supervisor session. The citizen web account is limited to a PUBLIC-only wrapper package and geography reads.** Do not expose DBA account credentials to a citizen web backend.
- For public emergencies, absence of verified local contacts is not proof of zero available responders. Show a clear "no verified contacts" message and official number **112**.

## Honest status

**Executed locally:** 20 permanent tables and 2 staging tables, 26 FKs, 53 indexes, 6 views and 2 valid packages. SQL*Loader accepted 5 source rows and 17,409 location rows with zero rejects. The load produced 5 snapshots, 5 provinces, 30 districts, 416 sectors, 2,142 cells, 14,816 villages and 14 review flags. Negative constraints, delete rules, citizen flow, least-privilege login and local HTTP/Oracle integration passed; fixtures were rolled back or selectively cleaned. See the linked evidence index for exact files. Some genuine browser screenshots exist; positive synthetic-contact and post-cleanup visual evidence exists; saved-home and post-fix mobile checks remain pending.

**Automatic assignment detail:** call `PKG_ABANYERONDO.GENERATE_DUTY_PLAN(shift_id, created_count, uncovered_posts)` on a DRAFT shift; it makes PROPOSED assignments only, chosen from eligible officers in the post's authorized sector without overlapping another shift. Supervisor approval and independently confirmed attendance are still mandatory before the public can see approved duty contacts. This is a demonstrable baseline algorithm, not a final fair-roster/maximum-staff optimization policy.
