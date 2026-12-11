# Phase V — Google Antigravity local Oracle execution brief

**Student:** IRAKOZE PEACE CEDRICK (20251SEN259), Monday Group I.
**Project:** ABANYERONDO.
**Status:** GitHub PL/SQL source exists; local Oracle validation and genuine owner screenshots pending.

Mission: implement and prove Phase V against the lecturer's three-page `Phase5_PLSQL_Development.pdf`, without overwriting Phase IV, fabricating officers or exposing authority logic to citizens.

1. Pull current `main` and read `plsql/README.md`, all objects in `plsql/packages/`, `plsql/functions/`, `plsql/procedures/`, `plsql/triggers/`, `plsql/analytics/` and `tests/phase5/`.
2. Inspect actual PDB `MON_20251SEN259_CEDRICK_AB_DB` in Oracle 21c. Connect as `CEDRICK_ADMIN`; verify Phase IV base packages, views, tables and constraints. Never recreate the PDB or change ARCHIVELOG.
3. Check whether Phase V objects already exist. Because `CREATE OR REPLACE` can invalidate dependent objects, review existing definitions/diff before proceeding. Stop for explicit approval if previously modified live objects would be overwritten.
4. Run `@plsql/00_run_order.sql` **from repo root** and read all `SHOW ERRORS` / `USER_ERRORS` results. Fix any genuine Oracle 21c syntax/type discrepancies. Do not claim compile PASS unless all eleven P5 objects are VALID.
5. Run `01_normal_and_citizen_acceptance.sql`: verify simulated source enrollment, duplicate import skips, real area coverage, automatic plan, human approval, PRESENT attendance, explicit contact approval, citizen visibility and emergency release/hiding.
6. Run `02_invalid_and_boundary.sql`: check errors for every new routine, plus cross-source trigger rejection.
7. Run `03_mid_batch_rollback.sql`: a unique event conflict must happen **after first FORALL has inserted new officers**, then all new batch changes disappear while earlier caller work survives. This is core grading evidence.
8. Run four real analytic queries via `05_analytics_results.sql`; report actual results and explain empty operational outputs honestly.
9. Run `06_public_privilege_regression.sql` and verify `ABANY_WEB` cannot invoke officer intake or internal supervisor routines. Re-run existing Phase IV citizen tests if any feature regression is suspected.
10. Run `07_caller_commit_example.sql` only after confirming the inert source `P5_DEMO_COMMIT` is absent. Demonstrate caller COMMIT and cleanup COMMIT; clean up any interrupted inert fixture deliberately.
11. Verify all tests leave the real geography unchanged and use only synthetic source/officer/duty/contact records. No real personnel-feed credentials or private numbers.
12. Capture genuine SQL output spools from `screenshots/phase5_*.txt`. The owner personally performs all manual GUI tests and screenshots. Provide exact UI steps, SQL commands, expected outputs, and filenames; mark them `MANUAL_OWNER_PENDING` until the owner reports actual screenshots/results.
13. Reconcile `plsql/README.md`, `tests/phase5/README.md`, root README and screenshot index to **actual results**, including every failure, workaround and corrected SQL line. Preserve earlier phases and never invent evidence.
14. Commit minimal, verified changes and genuine uploaded owner screenshots to `main` only after reviewing differences; never publish passwords.
15. Final report: object name/type/status; normal/edge/invalid test outcome per routine; cursor + BULK COLLECT/FORALL evidence; 4 analytical results; SAVEPOINT/ROLLBACK and caller COMMIT; citizen visibility regression; public role verification; screenshots pending/completed; GitHub commit links; remaining blockers.

**Critical boundary:** Demo package `PKG_P5_PERSONNEL_INTAKE` accepts only explicitly synthetic source rows. Actual authenticated personnel feed integration is a future distinct adapter; it must not be falsely claimed complete. No initial import makes an officer publicly on duty. The existing Phase IV citizen-search API remains the only public interface.

**Begin with a read-only inventory and compilation plan, then run Oracle tests. Do not mark completion from SQL code presence alone.**
