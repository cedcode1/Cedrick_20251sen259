# Phase V test evidence (source prepared, execution pending)

All tests target Oracle 21c PDB `MON_20251SEN259_CEDRICK_AB_DB`, as `CEDRICK_ADMIN`.
**No local Oracle execution or screenshot capture has occurred in this conversation.**
An uploaded text log or screenshot becomes evidence only once a real Oracle session generated it.

| Script | Evidence file generated after actual execution | Expected |
|---|---|---|
| 01_normal_and_citizen_acceptance.sql | screenshots/phase5_normal_results.txt | Enrollment, duplicate/idempotent import, 4 functions, all procedures, proposed/approved/active/released visibility and rollback |
| 02_invalid_and_boundary.sql | screenshots/phase5_invalid_results.txt | User-friendly errors and rollback for bad IDs/supervisors/empty batch |
| 03_mid_batch_rollback.sql | screenshots/phase5_rollback_proof.txt | Source unique event conflict after officer FORALL; no partial new officers/events |
| 04_verify_compilation.sql | screenshots/phase5_compile_evidence.txt | All 11 new objects VALID, zero USER_ERRORS |
| 05_analytics_results.sql | screenshots/phase5_analytics_output.txt | Four genuine analytic query results; operational queries may be empty |
| 06_public_privilege_regression.sql | screenshots/phase5_privilege_evidence.txt | ABANY_WEB no EXECUTE on personnel intake/authority packages |
| 07_caller_commit_example.sql | screenshots/phase5_commit_example_output.txt | COMMIT persists inert source; cleanup COMMIT removes it |

**Owner manual screenshot checklist (all MANUAL_OWNER_PENDING until owner reports):**

- [ ] PDB name, session user, current timestamp and all Phase V object statuses
- [ ] One successful enrollment, `IN OUT` normalized alias and distinct generated officer ID
- [ ] A batch with 2 inserts, repeat import with 2 skips, and zero public contacts before duty
- [ ] Proposed/approved duty hidden; confirmed attendance + public approval visible
- [ ] Emergency release immediately hides the contact
- [ ] Invalid tests showing actual Oracle -208xx/-205xx codes
- [ ] Mid-batch FORALL conflict with SAVEPOINT rollback proof
- [ ] Explicit cursor and bulk-processing code, genuine test output
- [ ] All four analytic queries and their real results
- [ ] Privilege check: citizen web database user cannot execute personnel intake
- [ ] Real COMMIT then explicit cleanup, source table remains otherwise unchanged
- [ ] All synthetic fixtures rolled back; original 17,409 geography objects unchanged

Do not edit the prior Phase IV screenshot files. No fake screenshot placeholders.

## Operational hardening review tests (execution pending)
- `08_verify_roster_objects.sql`: additional package, view/facade, restricted grants.
- `09_roster_lifecycle.sql`: full-document import, exact replay, conflicting ID, duplicate/future input, missing-record confirmation, hold instead of dismissal, cancellation, proposed replacement, arrival, suspension and rollback. Requires isolated academic PDB without existing operational officers.
- Opt-in `ABANY_TEST_ROSTER=1 node test/oracle.integration.js` (from citizen-web) tests the imported roster lifecycle across Oracle and actual HTTP, with separate Phase V evidence. Re-run normal Phase IV HTTP mode as well; preserve original evidence via backup. No Phase V runtime results are claimed.

## Unified workflow acceptance (not yet executed)
- `10_workflow_acceptance.sql`: self-rollback test of preview, admin/supervisor roles, explicit target, rest, override, verified lookup, pending/effective event, conflicting replay, replacement, uncovered target, confirmed empty roster and cleanup.
- `11_verify_workflow_schema.sql`: extra objects, actual compiler status, restricted grants and unchanged village count.
- `node test/authority-roles.integration.js`: actual separate authority/citizen Oracle logins and forbidden direct reads/impersonation.
- Use the [completion contract](../../plsql/PHASE5_COMPLETION_CONTRACT.md) for owner UI evidence; do not overwrite Phase IV screenshots. Run all original Phase V grading tests too.
