> Historical instructions below. The final PDB is populated, the test account is locked and P6_UPCOMING_HOLIDAYS was retired. Do not rerun the old write tests or restore objects for documentation. See [the current report](../../docs/phase6_report.pdf) and [read-only capture checklist](../../docs/phase6_evidence_checklist.md).

# Phase VI final acceptance and owner evidence
Status: SOURCE_IMPLEMENTED / LOCAL_ORACLE_PENDING / MANUAL_OWNER_PENDING.
Baseline: Phase V branch edd710cea632598e7a82a48f4bcdac281ddece35. Final branch: phase6-final-delivery. All Phase VI code is additive except narrow import integration and regression metadata compatibility.

## Single final verification order
- Check current branch and preserve local work, credentials, existing screenshots and the 17,409 geographic objects. Back up the schema before DDL; do not recreate the PDB.
- Review the explicit role interpretation in docs/phase6_report_draft.md. Ordinary employee DML is restricted, privileged authority workflows and citizen services remain operational. No client can set the real employee's clock.
- With an idle academic operational baseline, run @plsql/phase6_run_order.sql as CEDRICK_ADMIN. Provision accounts once with @plsql/triggers/65_p6_provision_accounts.sql; native audit policy @plsql/triggers/66_p6_native_audit.sql as authorized PDB audit administrator. Use new private passwords locally, never commit them.
- Run the original Phase IV/V tests against the upgraded schema, including live role, citizen, authority, concurrency and integrated outage/recovery tests. Preserve original fixtures and assertions; use new evidence filenames rather than overwriting historical logs. Original tests assuming an empty operational baseline must precede national import.
- Run @tests/phase6/01_calendar.sql. Record MAX(audit_id) before the isolated employee session. Reconnect as ABANY_P6_TEST and run @tests/phase6/02_employee_session.sql. Run @tests/phase6/03_real_employee.sql as ABANY_EMPLOYEE. Reconnect owner and run @tests/phase6/04_audit_gate.sql with the recorded baseline; run @queries/phase6_audit.sql. Inspect actual native denial via @queries/phase6_native_audit.sql as audit reader. Verify neither employee account has direct base-table DML, the test clock is not granted to ordinary employee, and existing application grants remain restricted.
- Execute npm ci, npm run check, npm test; with actual citizen server running execute node test/phase6-security.integration.js. Verify both unauthorized and valid requests. Trace both transactions and run TKPROF following trace/README.md. Recheck object validity and unchanged geography.
- Execute the final national file acceptance: on the existing authority site select demo-data/national-cell-roster/ABANYERONDO_National_Officers.json. Preview must report 25,958 new officers with no persisted new source or roster. Reject a tampered file and a wrong role. Save must produce 53 sources, 53 complete snapshots, 25,958 officers with at least 12 per cell and all 14,816 villages, as verified by @tests/phase6/05_national_coverage.sql. Repeat save must reject safely with no new rows. A late failure must roll back all new data; note that policy audit attempts intentionally persist. Test actual request duration, including audit overhead; CI uses a mocked transaction for commit/rollback proof, not Oracle performance proof.
- Keep the full national save after the empty-baseline grading run and Phase V owner captures, or use a recoverable isolated demo state. If local verification needs to restore the empty baseline, remove only demonstrably owned tagged test fixtures under owner-controlled backup and verify exact rows; never bulk-delete unrelated or unknown rows. Do not erase audit records.
- Test the existing workflow for two sequential shifts in a representative sector outside Kigali. Configure post/coverage, then plan morning and evening; verify distinct appropriate assignments subject to rest policy, approval and attendance. Import itself does not establish working shifts or publish unverified officers. The national seed is one-time and has the existing source freshness window; future real/synthetic updates still need a valid configured source-specific signature. The dashboard's existing staff sample is capped, so verify counts in Oracle. No production scale or 24/7 staffing guarantee.
- Freeze when required demonstrations pass. Report any remaining genuinely observed issue accurately; fix only mandatory blockers, not speculative enhancements. Owner performs screenshots and gives feedback. Do not merge main without owner review.

## Owner capture checklist
Capture the following PNGs with PDB identity visible in SQL/trace evidence. Every item remains MANUAL_OWNER_PENDING until the owner actually captures it.
| Image | Exact evidence |
|---|---|
| phase6_01_compile.png | @tests/phase6/00_verify_objects.sql; all objects VALID and 26 protected triggers |
| phase6_02_holidays.png | @tests/phase6/01_calendar.sql; HOLIDAYS / upcoming dates and year rollover |
| phase6_03_weekday.png | @tests/phase6/02_employee_session.sql; actual weekday INSERT, UPDATE, DELETE rejection messages |
| phase6_04_weekend.png | Same test; weekend allowed and holiday denied, with policy test date |
| phase6_05_audit.png | @tests/phase6/04_audit_gate.sql and @queries/phase6_audit.sql; user, time, operation, result, rollback |
| phase6_06_roles.png | @tests/phase6/03_real_employee.sql, actual privilege grants and denied direct DML; native audit |
| phase6_07_row_tkprof.png | Actual row trace path/PDB and TKPROF counts and times |
| phase6_08_set_tkprof.png | Actual set trace path/PDB and TKPROF counts and times |
| phase6_09_sql_injection.png | Actual HTTP test with identity evidence from PDB, sanitized errors and valid request |
| phase6_10_national_preview.png | Authority page; original file selected and preview result, no committed rows |
| phase6_11_national_save.png | Authority save outcome, then @tests/phase6/05_national_coverage.sql actual totals |
| phase6_12_shift_workflow.png | Actual authority and citizen results after supervisor confirms separate duty periods (additional images if needed) |

Complete earlier Phase V screenshots using its existing guide before permanent national load. Combine the evidence into docs/phase6_report.pdf with all eight answers and owner's own feedback, not the draft alone. Push actual trace/p6_row_tkprof.txt, trace/p6_set_tkprof.txt, report PDF and genuine screenshots. Lock the temporary test account after its evidence is complete. Never add private keys, passwords or real personal data to the repository.
