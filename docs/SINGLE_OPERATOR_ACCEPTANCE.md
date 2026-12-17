# Single-operator acceptance

Baseline `e2ae102`, Oracle 21.3, `CEDRICK_ADMIN` in `MON_20251SEN259_CEDRICK_AB_DB`, 16 December 2026.

| Check | Observed result |
| --- | --- |
| Backup | Data Pump export `ABANY_PRE_SINGLE_20261216.DMP` completed successfully in `DATA_PUMP_DIR`. Data Pump SQLFILE read completed successfully. Full restore was not tested. |
| Migration | New packages compiled. Initial validity gate found dependent invalid objects. Schema recompilation resolved all invalid objects. Run order now includes dependency recompilation. |
| JavaScript | `npm ci`, `npm run check`, `npm test` passed, 26 tests. |
| Operator HTTP | Login and setup returned 303, invalid CSRF returned 403. Default Kigali windows 06:00–14:00 and 14:00–22:00 enabled. |
| National data | 25,958 national officers, 25,958 distinct references, 14,816 villages, 2,142 automatic posts. No stale national sources at observation. |
| Scheduling | 8,568 targets across four periods for two days. 8,569 assignment records including a released test assignment. Zero same-day multiple-slot officers and zero automatic attendance records. 2,142 posts listed at observation. |
| Availability | A synthetic report for a current non-Kigali assignment returned HTTP 200. The post's visible rows fell from 5 to 0, a replacement was approved automatically, and restoration returned 200. The report and restoration remain in audit history. |
| Constraints | Zero disabled constraints and zero invalid objects at observation. |
| Citizen HTTP | Live search returned 200 with scheduled-duty wording and physical-presence disclaimer. `node test/phase6-security.integration.js` passed. Invalid login CSRF returned 403. |

The initial scheduler spent excessive time evaluating the eligibility function. The candidate selection now uses equivalent set-based eligibility predicates. The function remains in use for assignment validation. Scheduling committed after the correction.

The rollback-only isolated SQL acceptance requires an empty copy and was not run against the populated PDB. Full isolated-copy tests, individual renewal rejection cases and manual responsive-browser inspection remain pending. Historical evidence is preserved. The national roster uses fictional channels and scheduled duty does not establish physical presence. No automatic overnight coverage is claimed.

Owner tasks include screenshots, personal feedback, the owner-drawn pipeline and live defence. The Phase VII presentation outline describes the revised process. Historical presentation files retain their original evidence.

## Outstanding-check follow-up, 16 December 2026

Tested against `2ecf670` in the same populated PDB. The following checks used the existing national records and preserved audit history.

| Check | Result |
| --- | --- |
| National renewal | PASS. Real Oracle preview and save each reported 25,958 updates. A reported hold survived renewal. A changed official status was rejected and a modified file failed validation. The synthetic test hold was restored. |
| Restart | PASS. A synthetic hold survived restarting the operator process. The officer had no live assignment and one current or upcoming replacement was observed. The test hold was then restored. |
| No eligible replacement | PASS at the public-view boundary. All eligible synthetic candidates in one cell were held within a rollback-only transaction. The automatic contact view returned zero rows. The transaction was rolled back. A browser fallback was not separately exercised. |
| Native audit | PASS. Enabled the existing `P6_EMP_FAILED_DML` policy using `66_p6_native_audit.sql`. A real denied employee UPDATE returned ORA-00942. The unified trail recorded ABANY_EMPLOYEE, UPDATE, OFFICER_REFERENCE, return code 2004 and the policy at 08:45:55. See `tests/single_operator/native_audit_denial.sql` and `native_audit_status.sql`. |
| Credential rotation | FAIL. Private configuration comparison found the authority database and website passwords unchanged from the previously exposed local configuration. A previously exposed employee credential and the owner credential still authenticated. Password-change metadata showed December 15 for the authority, web and employee accounts and December 13 for the owner. No passwords are included here. Private rotation and configuration updates remain necessary. |

The renewal and rollback checks are in `innovation/citizen-web/test/single-final-check.cjs`. They change availability and renewal history on the local academic PDB. Use only on the authorized synthetic installation. The restart modes require an explicit hold and restoration. Earlier exploratory fallback attempts rolled back after assertions; the final check scoped the view to automatic posts and passed.

## Technical closure, 16 December 2026

Baseline `75fc984`. Historical results above remain evidence of their original runs. The following results use the populated project PDB. No national import was repeated. The local clock was outside the configured 06:00–22:00 Kigali window during citizen testing.

| ID | Requirement / method | Expected | Observed and evidence | Status / limitation |
| --- | --- | --- | --- | --- |
| T01 | Guarded synthetic hold, restart the actual operator process, inspect affected slot | Released original, durable hold, eligible distinct replacement, no conflicts | Upcoming slot released; replacement approved and eligible after restart; zero duplicate slots or conflicting days. `single-closure.cjs` default | PASS for upcoming slot |
| T02 | Pinned-file validation and rollback-only Oracle renewal rejection tests | Specific business errors and unchanged protected records | Tamper rejected; official status, alias, village and reference rejected with 20871. Replay returned Y; conflicting ID 20852, malformed JSON 20850, invalid village/duplicate row 20855, unauthorized source 20851. Protected counts unchanged. `--sql-checks` and default | PASS |
| T03 | Observe worker through authenticated summary, sample existing assignments, test stale source in a rolled-back transaction | Repeated checks preserve valid assignments; stale source is ineligible | Two worker status times observed, 20 assignments unchanged, stale source made eligibility 0 and rollback restored 1. Restart replacement in T01. `--schedule`, `--sql-checks` | PARTIAL. New horizon creation was not independently forced |
| T04 | Actual citizen HTTP search with temporary committed synthetic holds and restoration | Correct daytime contact and replacement, no-contact 112 fallback, restored lookup | Off-hours search and 112 fallback returned without Oracle errors before, during and after holds. Browser opened citizen page. No active duty window existed. Default scenario | PARTIAL. Daytime positive and replacement browser display remain unverified |
| T05 | Private credential review and coordinated rotation | Exposed credentials invalid, new credentials work | Previous report confirmed exposed credentials still authenticate. No privileged credentials changed this session | OWNER_ACTION_REQUIRED. Security release blocker |
| T06 | Tag a denied employee UPDATE and correlate native audit SQL text and UTC timestamp | Policy enabled and matching new failure | ABANY_EMPLOYEE / UPDATE / OFFICER_REFERENCE / 2004 / P6_EMP_FAILED_DML. Enabled policy verified. `--audit` | PASS |
| T07 | Clean installation in isolated environment | Full migration, privileges and rollback-only tests on an empty copy | No separate Oracle CDB or isolated test schema was provisioned. Existing scripts enforce the project PDB and schema names. Root OS authentication succeeded, but the same PDB name cannot coexist in this CDB | BLOCKED. See isolated procedure below |
| T08 | Read-only Oracle integrity and Phase VI scripts, npm checks | Preserved baseline, valid objects, security boundaries | 25,958 unique officers, 2,142 posts, 14,816 villages, 17,409 geography records, 53 sources, 26 enabled Phase VI triggers, zero invalid objects, disabled or unvalidated table constraints, duplicate slots, conflicting days, automatic attendance or direct public table grants. Phase VI 00, 01, 05 passed; 26 JavaScript tests passed. `--integrity` | PASS for executed checks; isolated and daytime limits remain |
| T09 | Browser inspection and automated presentation tests | Clear navigation, usable forms, responsive views and correct feedback | Chrome opened citizen controls and operator sign-in; 26 automated tests passed. HTTP fallback and login verified | PARTIAL. Full interactive desktop/mobile visual review and daytime result still pending |
| T10 | Reconcile acceptance and owner tasks | Actual evidence, limitations and academic discrepancies recorded | This matrix and checklist | PASS for documentation; owner tasks pending |

### Reproduction

From `innovation/citizen-web`, supply `ABANY_TEST_ADMIN_PASSWORD` privately in the process environment. Run `node test/single-closure.cjs --integrity`, `--sql-checks`, and `--schedule` as separate commands. For `--audit`, also supply `ABANY_TEST_EMPLOYEE_PASSWORD` privately. The default command starts temporary loopback servers on 3300 and 3301 and commits temporary synthetic availability reports. It restores its own marked holds in a finally block and leaves audit history intact. Do not run alongside another acceptance worker. For a process interruption, use `--inspect` to locate the marked holds and have the authorized operator restore only the reports belonging to that run. Never remove audit history. The check requires a configured daytime window for positive citizen results.

### Isolated installation procedure

Use a separately authorized Oracle 21c CDB with an empty project PDB named `MON_20251SEN259_CEDRICK_AB_DB` and schema `CEDRICK_ADMIN`. The project PDB in the current CDB must remain untouched. A different PDB name requires a reviewed copy of the identity checks and connection configuration. Provision the separate instance and private credentials through its administrator first. Follow `database/PHASE4_README.md` from staging preparation and SQL*Loader through its operational setup. Use `plsql/00_run_order.sql`, the documented one-time restricted account provisioning, `plsql/phase6_run_order.sql`, and the authorized native audit provisioning in `tests/phase6/README.md`. Then run `plsql/single_operator_run_order.sql` as the schema owner. Before national import, execute the applicable rollback-only Phase V tests and `tests/single_operator/01_schedule_and_availability.sql` on the idle isolated copy. Verify grants, compilation, constraints and Phase VI employee restrictions. Keep the original database and evidence unchanged.

### Private security closure

1. Obtain owner authorization for privileged rotation. Verify a separate working SYSDBA recovery connection and backup before changing the owner account. Inventory the owner, ABANY_AUTH_ADMIN, ABANY_AUTH_SUP, ABANY_WEB, ABANY_EMPLOYEE and ABANY_P6_TEST accounts, operator website password, session secrets and source signing keys. Include only accounts and keys actually in use or previously exposed.
2. With the authorized PDB administrator, use SQL*Plus `PASSWORD account_name` for each affected account and enter distinct new values privately at its prompts. Keep a recovery connection open. Update the ignored `.env` and `.env.authority` through a private editor, and coordinate signing-key changes with their authorized source producers. Do not put secrets in commands, screenshots or Git.
3. Restart both services. Verify the new credentials authenticate, old ones fail, citizen lookup and operator login work, employee restrictions and native audit remain enabled, and private files stay ignored. Record outcomes only. Historical Git exposure requires separate owner-led remediation and review. Security remains failed until rotation is verified.

### Owner evidence and academic checklist

- During 06:00–22:00 Kigali time, open `http://127.0.0.1:3000`, select a staffed location and search. Capture the location, scheduled contact, physical-presence disclaimer and 112. If no contact is listed, record the actual result.
- At `http://127.0.0.1:3001`, sign in privately and check Staff files, Locations, Plan duty and Contacts. Capture the dashboard and schedule settings without passwords. Use a controlled synthetic report with owner authorization, search again for the replacement or 112 fallback, then restore the report and capture the fresh result.
- Resize each site to phone width and desktop width. Check navigation, labels, form validation and feedback; capture a readable mobile view and record any issues. Keep all captures genuine.
- Review the Phase VI report PDF against its historical process. Explain that new automatic schedules do not establish attendance and that the single operator handles exceptions. Update the Phase VII slides and owner-drawn pipeline to show that change. Add personal feedback, review the report and rehearse the live defence. These tasks remain pending until completed by the owner.

Suggested capture names and evidence

| File | Action and expected evidence |
| --- | --- |
| `final_01_operator_home.png` | Sign in at port 3001 and open Home. Show actual staff, coverage and worker status without a password. |
| `final_02_duty_hours.png` | Open Plan duty and show the configured morning and evening windows. Avoid changing them for a screenshot. |
| `final_03_citizen_contact.png` | During a duty window, search a staffed village at port 3000. Show the location, scheduled contact, attendance disclaimer and 112. |
| `final_04_availability.png` | In the operator location search, choose a synthetic officer and submit an authorized unavailability report. Capture the saved notice. |
| `final_05_replacement.png` | Search the same village again after worker processing. Capture the actual replacement or 112 fallback. Restore the report in the operator workspace and capture the resulting notice. |
| `final_06_mobile.png` | In browser developer tools select a phone-width viewport on both sites. Capture readable navigation and location controls. Use a separate image for each site. |

The Phase VI report describes the historical approval and attendance workflow. Keep its original evidence and add an explanation of the later single-operator change in the final academic narrative. In the Phase VII outline, slide 5 should show automatic scheduling and exceptions, slide 8 should demonstrate the current portals, and slide 9 should use actual acceptance counts and the owner-drawn pipeline. Do not present historical attendance screenshots as evidence of automatic attendance.

### Release decision

Technical implementation: NOT ACCEPTED pending isolated installation and daytime end-to-end verification. Security: FAIL until private rotation is verified. Development freeze: NOT READY for formal acceptance; avoid new features while these gates remain. Academic submission: NOT READY pending owner evidence, report review, presentation and defence preparation.

## Overnight schedule follow-up, 17 December 2026

The owner requested 06:00–18:00 and 18:00–06:00 Kigali shifts. The lecturer PDFs reviewed do not prescribe duty hours. The previous results above describe the earlier daytime configuration.

The existing schema was exported to `ABANY_PRE_OVERNIGHT_261216.DMP` in `DATA_PUMP_DIR`. The export completed without logged errors. With the operator stopped, scripts 24, 22, 27 and 28 were applied. Future old shifts were cancelled and their assignments released with audit history retained. Past shifts and attendance were preserved. The current night's transition was scheduled from the migration time only. No earlier attendance or presence was asserted.

The operator worker was restarted. At the first check, the transition shift had 100 approved assignments and the worker was still filling the queue. An actual citizen HTTP search returned 200 with the matching scheduled alias and physical-presence disclaimer. Oracle reported zero invalid objects and zero automatic attendance records. Use `tests/single_operator/03_overnight_live.sql` to check boundaries and adjacent assignments after scheduling finishes. Current coverage can take time to fill and still depends on source freshness.

For another existing installation, back up the schema and stop both services. As the project owner, run `plsql/upgrade/24_operator_core_api.sql`, `22_single_operator_api.sql`, `27_overnight_schedule.sql` and `28_overnight_transition.sql` in that order from `plsql/upgrade`, recompile the schema, verify zero invalid objects, then restart the services. The full fresh installation run order includes these changes.

## Final freeze acceptance — 17 December 2026

Baseline 91aaf6a. This section supersedes earlier release decisions. The owner reports PASS for citizen search, operator login, unavailability reporting and viewing duty hours. These manual tests were not repeated.

| Technical check | Observed result |
|---|---|
| Overnight schedule | PASS. Read-only 03_overnight_live.sql required each current and next operating-day shift through the generated horizon. At the after-midnight observation it found three required shifts, each with 2,142 approved locations and targets. Boundaries were 06:00–18:00 and 18:00–06:00 Kigali. The current night was a migration transition scheduled from cutover only. |
| Generation and conflicts | PASS. Six AUTO_SHIFT audit entries existed, latest recorded 17 December 00:05:40 in the database session. The live grid found no missing required shifts, overlapping automatic shifts, overlapping or adjacent same-officer assignments, or ineligible/wrong-cell assignments. No automatic attendance records existed. |
| Replacement | PASS. A controlled synthetic hold immediately excluded its officer from the public view. The worker approved a distinct replacement for that slot. The test hold was restored in cleanup and audit history retained. |
| National integrity | PASS. 25,958 distinct national officers, 2,142 enabled duty locations, 14,816 villages, 17,409 administrative records, zero invalid objects, zero disabled/unvalidated constraints and 26 enabled Phase VI triggers. The existing non-national academic fixtures remain. |
| Audit | PASS. Existing workflow and Phase VI audit tables retained 221 and 182,697 records respectively at observation. The P6_EMP_FAILED_DML policy remained enabled and five employee denials were visible in the native trail, including the new denied UPDATE. |
| Regression | PASS. npm run check and 26/26 npm tests. Real rotated operator login and database-backed page succeeded. A live citizen search returned the scheduled contact and 112. Existing integrity check passed. |
| Isolated installation | NOT RUN. No separately authorized isolated project PDB was available. Other PDBs were left untouched. Follow the isolated installation procedure above on a separate authorized Oracle 21c CDB and empty project PDB. |

### Private rotation

The owner authorized rotation. The schema owner, citizen DB account, authority DB accounts, employee and locked test account were rotated. New active DB logins worked. The old owner, citizen and authority logins failed. The documented old employee login failed, and the new employee login still received a denied protected UPDATE. The test account remained locked, so its login was not independently tested. The new operator password worked and the prior documented password was rejected. Session secrets were replaced and both services restarted. Grants and native auditing were preserved.

Private app configuration stays in the ignored innovation/citizen-web/.env and .env.authority files. The operator password is the ABANY_AUTH_ADMIN_PASSWORD entry in the latter, accessible privately in an editor. Windows user-bound encrypted recovery data is stored outside Git in the workspace tmp/abany-private-rotation.xml. Never commit or screenshot these files. Historical exposure cannot be removed by rotation alone. No history rewrite was performed.

### Start both websites

Open two PowerShell windows in the checked-out final-single-operator project. Keep Oracle running. Use the private local configuration above.

From the repository root in each window run

    cd innovation/citizen-web
    npm ci

In the first window run

    npm start

Open http://127.0.0.1:3000 for citizen search.

In the second window run

    npm run authority

Open http://127.0.0.1:3001 and sign in using the private operator password. Keep both windows open. Scheduled results require fresh eligible source data. Renew the unchanged original national practice file in Staff files if it becomes stale. Scheduled duty does not establish physical presence.

### Genuine academic screenshots

The owner captures in [innovation/screenshots/](../innovation/screenshots/) are preserved unchanged. They are historical evidence of the owner-reported manual PASS. They show the following.

| File | Evidence |
|---|---|
| final_01_operator_home.png | Operator workspace and counters at the time of capture. |
| final_02_duty_hours.png | Historical 06:00–14:00 and 14:00–22:00 settings. The final_02_overnight_hours.png capture shows the current 06:00–18:00 and 18:00–06:00 next-day shifts and the physical-attendance disclaimer. |
| final_03_citizen_contact.png | Scheduled synthetic contact, presence disclaimer and 112. |
| final_04_availability.png | Availability report dialog before saving. |
| final_05_replacement.png | Actual zero-contact and 112 fallback in this capture. It does not show a replacement. Replacement is verified by the controlled Oracle check above. |
| final_06_mobile.png | Citizen mobile location form. |

Use the existing Phase VI native audit, trigger, trace and TKPROF evidence for the historical Phase VI process. Keep passwords and private configuration out of screenshots. Owner feedback, personal pipeline drawing, final report export and live defence remain owner submission tasks.

### Decisions

Technical acceptance PASS for the populated installation and executed checks. Isolated clean installation remains untested. Security acceptance PASS for active credentials and documented old-password rejection, with the locked account limitation above. Development is frozen. Academic submission is ready for owner assembly. The updated hours capture is verified. Final report and presentation, personal feedback and defence remain owner tasks.

## Fictional profile presentation — 17 December 2026

The separate [fictional profile dataset](../demo-data/fictional-officer-profiles/README.md) maps 25,958 unique original references to 12,979 female and 12,979 male fictional names. The pinned national roster and Oracle schema were unchanged. The display mapping does not establish physical attendance or create callable contacts.

The generator reproducibility check and profile integrity tests passed. npm run check and 29 of 29 tests passed. The live controlled scenario passed normal citizen display, operator name search, personal-emergency reporting through the authenticated website, automatic replacement with the replacement's own name, restoration, rollback-only no-eligible fallback and an upcoming day-to-night transition. The fallback was verified through the Oracle public facade in the test transaction, not a separate browser session.

The original national roster renewal preview passed for 25,958 updates and was rolled back. Existing HTTP injection probes passed. Oracle retained 2,142 listed duty locations, 14,816 villages and 17,409 administrative records. Zero invalid objects, automatic attendance records or remaining test holds were observed. The native audit policy remained enabled. Credentials and database privileges were unchanged.

### Genuine screenshot requirements

Capture only actual results from the running sites. Avoid passwords and private configuration.

- profiles_01_operator_name_search.png — At http://127.0.0.1:3001, sign in privately, select the location through Cell, enter a displayed fictional name and choose Find officers. Show the matching name, reference and status.
- profiles_02_citizen_public_contact.png — At http://127.0.0.1:3000, search a village in that cell. Show the fictional name, plain-language local contact notice, separately labeled national enquiries number, scheduled-duty disclaimer and 112.
- profiles_03_replacement.png — During an authorized synthetic availability demonstration, capture the fresh citizen result with the replacement's own name after the worker runs. Restore the original report afterward. If no eligible replacement exists, capture the actual 112 fallback and label it accordingly.

The earlier screenshots remain historical evidence. The owner completes the final presentation and defence.
The readable contact display supersedes the earlier masked-number capture. The national enquiries number is published in the Rwanda National Police FAQ at https://www.police.gov.rw/about-us/frequently-asked-questions/. It is a headquarters contact and is not a direct line to a fictional officer.
