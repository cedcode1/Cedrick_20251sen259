# Phase V owner screenshot guide

All screenshots below remain `MANUAL_OWNER_PENDING`. Begin capture only after the controlled correction record declares technical acceptance PASS and the code is frozen. Save PNG files in the branch checkout’s `screenshots` folder:

`C:\Users\Cedcode\AppData\Local\Temp\Abanyerondo-phase5-operational-hardening\screenshots`

Use **Win+Shift+S**, capture the relevant app area, paste into Paint, and save the exact filename listed below. Keep passwords, signing keys, and real personal data out of the images. Start the local sites at [citizen site](http://127.0.0.1:3000) and [authority site](http://127.0.0.1:3001) using the commands below.

## Start the local sites from CMD

After code freeze, open two Command Prompt windows. In each, run:

```cmd
cd /d "C:\Users\Cedcode\AppData\Local\Temp\Abanyerondo-phase5-operational-hardening\innovation\citizen-web"
```

In the first window:

```cmd
npm start
```

In the second:

```cmd
npm run authority
```

Use `ABANY_AUTH_ADMIN_PASSWORD` for the Integration administrator role and `ABANY_AUTH_SUP_PASSWORD` for Duty supervisor. Their values are in the ignored local file `innovation\citizen-web\.env.authority`; these are website passwords, distinct from the Oracle passwords. Do not paste them into chat or screenshots.

## Prepare the synthetic scenario once

Capture the SQL evidence first. Open CMD in the repository root, run `sqlplus /nolog`, then `CONNECT cedrick_admin@//localhost:1521/MON_20251SEN259_CEDRICK_AB_DB` and enter the local owner password at its prompt. Start each capture with `SELECT USER, SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, SYSTIMESTAMP FROM dual;`. Keep that identity visible together with the actual result. The scripts use synthetic fixtures and caller rollback, except the explicit COMMIT example, which removes its own source. Read the current test index and stop on any unexpected error.

| Filename | Exact command and preparation | Expected result and lecturer requirement |
|---|---|---|
| `phase5_sql_01_compile.png` | `@tests/phase5/04_verify_compilation.sql`, then `SELECT COUNT(*) AS compile_errors FROM user_errors;` | Eleven rubric objects VALID and zero compiler errors. Compilation proof. |
| `phase5_sql_02_normal_bulk.png` | `@tests/phase5/01_normal_and_citizen_acceptance.sql` | Enrollment with normalized IN OUT alias, generated ID, batch inserts and duplicate skips, function results and verified visibility PASS. Procedures, functions and normal inputs. |
| `phase5_sql_03_bulk_source.png` | `SELECT line,text FROM user_source WHERE name='PKG_P5_PERSONNEL_INTAKE' AND type='PACKAGE BODY' AND (UPPER(text) LIKE '%CURSOR%' OR UPPER(text) LIKE '%BULK COLLECT%' OR UPPER(text) LIKE '%FORALL%') ORDER BY line;` | Actual compiled package source shows cursor and bulk processing. Keep PDB identity and the normal test's bulk PASS output visible. |
| `phase5_sql_04_invalid.png` | `@tests/phase5/02_invalid_and_boundary.sql` and `@tests/phase5/15_alias_validation.sql` | Expected domain errors and rollback PASS. Invalid, NULL, empty and whitespace inputs. |
| `phase5_sql_05_rollback.png` | `@tests/phase5/03_mid_batch_rollback.sql` | Mid-batch collision leaves no partial officers/events and caller rollback removes fixtures. SAVEPOINT and transaction atomicity. |
| `phase5_sql_06_commit_cleanup.png` | `@tests/phase5/07_caller_commit_example.sql` | Committed inert source count 1, explicit cleanup count 0. Caller COMMIT. |
| `phase5_sql_07_rank.png` | `@plsql/analytics/11_district_village_rank.sql` | Real district village ranking with ROW_NUMBER. |
| `phase5_sql_08_previous_shift.png` | `@plsql/analytics/12_previous_officer_shift.sql` | Genuine LAG query output. An empty operational result is valid after fixture cleanup. |
| `phase5_sql_09_running_total.png` | `@plsql/analytics/13_running_sector_coverage.sql` | Real cumulative mapped-village totals with SUM OVER. |
| `phase5_sql_10_demand.png` | `@plsql/analytics/14_citizen_search_demand_rank.sql` | Genuine district-granularity search demand and DENSE_RANK. Empty output remains honest if there are no matching searches. |
| `phase5_sql_11_roles_targets.png` | `@tests/phase5/12_roles_and_draft_targets.sql` | Supervisor decisions succeed, integration admin denied, draft proposal cancellation and protected confirmed duty PASS. C01/C05. |
| `phase5_sql_12_pending_upgrade.png` | `@tests/phase5/13_pending_upgrade.sql` | Populated predecessor cutoff backfill, future/due visibility, multiple pending events and repeated migration PASS. C02. |
| `phase5_sql_13_rest.png` | `@tests/phase5/14_attended_rest.sql` | Worked/cancelled/released/absent, exact rest boundary and overnight overlap PASS. C03. |
| `phase5_sql_14_validity.png` | `@tests/phase5/16_validity_deadlines.sql` | Exact shift/contact/source/officer/pending deadline assertions PASS. C04. |
| `phase5_sql_15_integrity.png` | After all test/browser fixtures are cleaned, `@database/tests/10_validation.sql` and `@tests/phase5/17_final_integrity.sql` | Original 17,409 geography objects and 26 Phase IV FKs, zero invalid objects or compiler errors, protected original preferences/history and zero test fixtures. |

For `phase5_web_13_recovery_proof.png`, use a third CMD in `innovation\citizen-web` and run `node test\workflow-http.integration.js`. Capture its actual PDB identity and PASS lines for the stopped worker, effective boundary, processed suspension and independently verified replacement. This command starts the existing websites on its own ports 3400/3401 and cleans its own records. Run it before preparing the manual browser fixture below, while no operational fixtures exist and the normal authority process is stopped. Each screenshot may show a readable section of the output with the session identity visible. The manual browser states below show the two user interfaces.

1. Sign in at the authority site as Integration administrator.
2. In **2 · Source, post and approved channel configuration**, choose **Register source**, set A to `P5_ROSTER_LOCAL`, and apply.
3. Choose **Create synthetic post**, set A to `Phase5 owner demo post` and B to `village-11010102`, then apply. The real location chain is Umujyi wa Kigali → Nyarugenge → Gitega → Akabahizi → Gihanga.
4. Choose **Add coverage**, set A to the returned post ID and B to `village-11010102`, then apply.
5. Choose **Create synthetic contact**, set A to that post ID and B to `SYNTHETIC non-callable duty channel`, then apply. Record the returned contact ID.
6. In **4 · Supervisor decisions and attendance**, sign in separately as Duty supervisor and choose **Approve duty channel** with A equal to the contact ID. The channel value is the fixed `NOT-A-REAL-NUMBER` test string.
7. In a Command Prompt window with the same `innovation\citizen-web` working directory, create a fresh signed two-officer file. This does not change Oracle data:

   ```cmd
   node tools\create-owner-demo-roster.js
   ```

   The output is `screenshots\phase5_owner_roster_active.signed.json`. The key stays in `.env.authority`; the tool never prints or writes it. It creates two synthetic aliases in the selected village with a current timestamp. Use `node tools\create-owner-demo-roster.js all-suspended` for image 09 and `node tools\create-owner-demo-roster.js one-active` for image 10; each writes a separate signed file with that state in its name.

8. Immediately before image 11, create fresh signed event examples by running `node tools\create-owner-demo-events.js`. It writes future, conflicting-replay, and stale-event envelopes in `screenshots`. Submit the future event and capture its pending state before the displayed effective time, replay the exact same file, then submit the conflict and stale files. The conflicting payload is rejected with a conflict notice and Audit entry while the original event row is retained. No signing key is printed or written.

9. For a shift start five minutes ago and end 45 minutes from now, run these separately in CMD and enter each printed timestamp in the shift form:

   ```cmd
   powershell -NoProfile -Command "(Get-Date).AddMinutes(-5).ToString('yyyy-MM-ddTHH:mm:sszzz')"
   powershell -NoProfile -Command "(Get-Date).AddMinutes(45).ToString('yyyy-MM-ddTHH:mm:sszzz')"
   ```

   The generated values use the computer’s local UTC offset. Do not use an old timestamp example.

## Capture the 12 required images

| Filename | Steps | Expected evidence |
|---|---|---|
| `phase5_authority_01_signin.png` | Open `http://127.0.0.1:3001/` before login. | Local authority workspace title, role selector, sign-in form, no session. |
| `phase5_authority_02_document_preview.png` | As administrator, select `screenshots\phase5_owner_roster_active.signed.json`, check **Snapshot preview only**, submit. | Valid signed synthetic source, 2 created, 0 updated/absent; preview reports rollback and no document history or officers are saved. |
| `phase5_authority_03_document_history.png` | Submit the same signed file with preview unchecked; refresh the dashboard. | Current document ID and two synthetic officers appear in history; no assignment or public contact is created automatically. |
| `phase5_authority_04_target_plan.png` | Create the shift using the timestamps above. Add **Add explicit post target** with A=shift ID and B=post ID. Click **Reassess coverage**. | One explicit target and one `PROPOSED` assignment are visible; the other eligible synthetic officer remains available. |
| `phase5_authority_05_approval_hidden.png` | As supervisor, choose **Approve proposal** with A=assignment ID; do not record arrival. Open the citizen site and search the full Gihanga location chain. | Authority shows `APPROVED` with no attendance; citizen result stays at 0 verified contacts and shows official 112 fallback. |
| `phase5_authority_06_verified.png` | As supervisor, record **Presence (B=Y)** for that assignment and approve the channel. Search Gihanga again on the citizen site. | Citizen page shows exactly the synthetic alias and `NOT-A-REAL-NUMBER`; no personal or callable number. |
| `phase5_authority_07_exception.png` | As supervisor, choose **Release** for that assignment with reason `Synthetic demo release`. Search Gihanga again. | Old duty is released and no longer public; citizen site shows 0 verified contacts and 112 fallback. |
| `phase5_authority_08_recovery.png` | Refresh the authority dashboard after the recovery worker runs (within 30 seconds). Do not approve/record arrival for the replacement yet. | Existing target has a replacement `PROPOSED`; the dashboard shows a recent successful worker timestamp; citizen contact remains hidden. |
| `phase5_authority_09_uncovered.png` | Generate `all-suspended`, submit `screenshots\phase5_owner_roster_all-suspended.signed.json`, then click **Reassess coverage**. Search Gihanga. | Target is explicitly `UNCOVERED`, not falsely assigned; citizen sees no verified contact and 112 fallback. |
| `phase5_authority_10_document_update.png` | Generate `one-active`, submit `screenshots\phase5_owner_roster_one-active.signed.json`, review the missing-person impact and check its confirmation before applying the snapshot. | New document version and roster-present/eligibility state are visible; omission is an operational hold, not invented dismissal or public availability. |
| `phase5_authority_11_events.png` | Use the envelopes from `create-owner-demo-events.js`: submit the future event and capture before its effective time, replay it, then submit the conflicting same-ID payload and stale event. Show the notice, Events and Audit reports. | Future event is pending until effective; exact replay is idempotent; conflict is recorded in Audit with the original event retained; stale event does not overwrite newer state. |
| `phase5_authority_12_privileges.png` | In CMD run `sqlplus /nolog`, then connect as `CEDRICK_ADMIN` to `//localhost:1521/MON_20251SEN259_CEDRICK_AB_DB`. At the password prompt enter the private PDB password. Run the SQL below. | Correct owner and PDB, all Phase V objects `VALID`, zero compile errors, ABANY_WEB only has geography SELECT plus `PKG_ABANY_PUBLIC` EXECUTE, and each authority DB user has only session/workflow-package access. |

For screenshot 12, run:

```sql
SET LINESIZE 180
SELECT USER, SYS_CONTEXT('USERENV','CON_NAME'), SYSTIMESTAMP FROM dual;
SELECT object_name, object_type, status FROM user_objects WHERE object_name LIKE 'PKG_P5_%' OR object_name LIKE 'FN_P5_%' OR object_name LIKE 'PR_P5_%' OR object_name='TRG_P5_EVENT_SOURCE_GUARD' ORDER BY object_name, object_type;
SELECT COUNT(*) AS compile_errors FROM user_errors;
SELECT grantee, table_name, privilege FROM user_tab_privs_made WHERE grantee IN ('ABANY_WEB','ABANY_AUTH_ADMIN','ABANY_AUTH_SUP') ORDER BY grantee, table_name;
```

Do not claim a screenshot is complete until the PNG exists and shows the expected live result. If a demo operation fails, preserve the error and inspect it; do not recreate data or use real personnel/contact details.
