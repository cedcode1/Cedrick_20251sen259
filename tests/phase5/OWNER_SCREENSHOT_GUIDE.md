> Historical Phase V record. The implementation and acceptance records are now on main. The 16 SQL screenshots are retained in the repository. The final single-operator workflow supersedes the approval and attendance workflow described below. See [Phase V documentation](../../plsql/README.md).

# Phase V owner screenshot guide

The 16 supplied SQL images have been reviewed and accepted. Authority/citizen browser images remain `MANUAL_OWNER_PENDING`. The owner requested a simpler authority interface after C01–C09 acceptance; the updated controls and verification are documented in [AUTHORITY_USABILITY.md](AUTHORITY_USABILITY.md). Save PNG files in the branch checkout’s `screenshots` folder:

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

The sign-in page lets you slide between **Manage staff and locations** and **Confirm staff on duty**; it shows one password form at a time. Use `ABANY_AUTH_ADMIN_PASSWORD` for the first card and `ABANY_AUTH_SUP_PASSWORD` for the second. Their values are in the ignored local file `innovation\citizen-web\.env.authority`; these are website passwords, distinct from the Oracle passwords. Do not paste them into chat or screenshots.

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

1. Sign in at the authority site as **Staff records administrator**. Open **Staff files** and select the fresh signed practice staff file you prepared below. Previewing the file leaves the database unchanged; saving it also connects its provider automatically.
2. Open **Locations** → **Add a duty location**, enter `Phase5 owner demo post`, and choose Umujyi wa Kigali → Nyarugenge → Gitega → Akabahizi → Gihanga. Click **Add duty location**. The selected village is covered and a practice contact is created in the same action.
3. Open **Contacts** to see the new practice contact. It uses the fixed `NOT-A-REAL-NUMBER` value and awaits supervisor approval.
4. Use **Plan duty** only after the staff file and location are ready.
5. In a separate browser profile or private window, sign in as **Duty supervisor**. Open **Contacts**, find the named contact, and click **Approve contact**. Two tabs in the same browser profile share one login; use separate profiles/private mode when comparing roles.
6. From CMD in `innovation\citizen-web`, generate a fresh signed two-officer practice file:

   ```cmd
   node tools\create-owner-demo-roster.js
   ```

   It writes `screenshots\phase5_owner_roster_active.signed.json` without changing Oracle data or exposing the signing key. Later, generate `all-suspended` for image 09 and `one-active` for image 10:

   ```cmd
   node tools\create-owner-demo-roster.js all-suspended
   node tools\create-owner-demo-roster.js one-active
   ```

   Generate each file immediately before its own capture, so its timestamp is current. Do not generate and upload old timestamps out of order.

7. Use **Staff files** → **Upload a staff file** to select each signed file. Click **Preview staff list** for a rollback preview or **Save file** to commit. A file containing individual staff changes uses **Save file**. The missing-staff confirmation is required before replacing a list that omits staff.
8. In **Plan duty**, choose a start about five minutes before now and an end about 45 minutes after now using the calendar controls. All entered times are **Kigali time (UTC+02:00)**. No CMD timestamp conversion is needed. Create the period, then choose that period and `Phase5 owner demo post` in step 2 and click **Find an officer for this location**. Add every planned location before approving any duty in that period.
9. Immediately before image 11, run `node tools\create-owner-demo-events.js`. It writes fresh signed future, conflict and stale-event files in `screenshots`. Upload the future file and capture before its effective time; replay that same file, then upload the conflict and stale files. Use **Individual staff changes** and **Workspace change history** under **Staff files** to review the real result.

## Capture the 12 required images

| Filename | Steps | Expected evidence |
|---|---|---|
| `phase5_authority_01_signin.png` | Sign out, then open `http://127.0.0.1:3001/` before login. | Local authority workspace title, the role switch and one selected sign-in form, no session. |
| `phase5_authority_02_document_preview.png` | As administrator, select `screenshots\phase5_owner_roster_active.signed.json`, click **Preview staff list**. | Valid signed synthetic source, 2 new staff, 0 updated/missing; preview says no changes saved and no staff file or officers are persisted. |
| `phase5_authority_03_document_history.png` | Select the same file again and click **Save file**. Open **Received staff files** under **Staff files**. | Current document ID and two synthetic officers appear in history; no assignment or public contact is created automatically. |
| `phase5_authority_04_target_plan.png` | Use **Plan duty** to create a period and find an officer for the named location. Open **Confirm duty** to see the proposed officer. | The planned location and one officer **Waiting for approval** are visible; the other eligible synthetic officer remains available. |
| `phase5_authority_05_approval_hidden.png` | As supervisor, open **Confirm duty** and click **Approve duty** on the named officer card; do not mark them present. Open the citizen site and search the full Gihanga location chain. | Authority shows **Attendance needed**; citizen result stays at 0 verified contacts and shows official 112 fallback. |
| `phase5_authority_06_verified.png` | As supervisor, click **Mark present** on the named officer card and approve the contact under **Contacts**. Search Gihanga again on the citizen site. | Citizen page shows exactly the synthetic alias and `NOT-A-REAL-NUMBER`; no personal or callable number. |
| `phase5_authority_07_exception.png` | As supervisor, expand **Record a departure** on the officer card, enter `Synthetic demo release` and click **Confirm departure**. Search Gihanga again. | Old duty is released and no longer public; citizen site shows 0 verified contacts and 112 fallback. |
| `phase5_authority_08_recovery.png` | Refresh the authority dashboard after the recovery worker runs (within 30 seconds). Do not approve/record arrival for the replacement yet. | Existing target has a replacement **Waiting for approval**; the Overview shows a recent **Last checked** timestamp; citizen contact remains hidden. |
| `phase5_authority_09_uncovered.png` | Generate `all-suspended`, submit `screenshots\phase5_owner_roster_all-suspended.signed.json`, then click **Check available staff now** under Home. Search Gihanga. | Plan duty shows **No officer available**, not falsely assigned; citizen sees no verified contact and 112 fallback. |
| `phase5_authority_10_document_update.png` | Generate `one-active`, select the new file, check the missing-staff confirmation, and submit `screenshots\phase5_owner_roster_one-active.signed.json`, then open **Received staff files** and **Staff list**. | New document version and roster-present/eligibility state are visible; omission is an operational hold, not invented dismissal or public availability. |
| `phase5_authority_11_events.png` | Use the envelopes from `create-owner-demo-events.js`: submit the future event and capture before its effective time, replay it, then submit the conflicting same-ID payload and stale event. Show the notice, **Individual staff changes** and **Workspace change history**. | Future event is **Scheduled for later** until effective; exact replay is idempotent; conflict is recorded in change history with the original event retained; stale event does not overwrite newer state. |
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
