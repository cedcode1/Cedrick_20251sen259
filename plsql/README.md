# Phase V — PL/SQL development

**Student** IRAKOZE PEACE CEDRICK · **ID** 20251SEN259 · **Group** Monday Group I

**University** Adventist University of Central Africa

**Course** INSY 8311 — Database Development with PL/SQL · **Instructor** Eric Maniraguha

**Project** ABANYERONDO — Community Security Availability and Emergency Assistance System

## Scope and historical context

Phase V added database rules for personnel intake, duty planning and citizen contact lookup to the Phase IV geography and tables. The lecturer’s reference is *Phase5_PLSQL_Development.pdf*, pages 1–3. The original PDF was supplied locally; it is not a tracked file in this checkout.

The examples below describe the **historical Phase V implementation**. At that time a supervisor approved a proposal, recorded attendance and approved a contact before it became public. Release removed the assignment from public results. The accepted final single-operator system later replaced routine approvals and attendance entry with automatic scheduling and reported unavailability. It uses 06:00–18:00 and 18:00–06:00 Kigali shifts and can schedule multiple officers at a location. Scheduled duty is a plan and does not prove physical presence. The citizen site shows the approved service channel separately from officer names and retains the emergency fallback.

The original Phase V scripts and evidence remain for academic review. Later cleanup removed the standalone procedures, three of the four functions and the intake package from the final schema. The eligibility function is retained. See [cleanup](upgrade/32_remove_unused_legacy_objects.sql) and [intake cleanup](upgrade/33_remove_legacy_intake.sql). The historical compilation screenshot proves the objects existed and compiled at that time; it does not prove they are installed today. The [restore scripts](archive/legacy_phase5_and_reporting_restore.sql) and [intake restore](archive/legacy_personnel_intake_restore.sql) are historical tools for a separately authorized isolated environment. Do not run the old installer or idle-baseline tests against the populated final PDB.

## Eight design questions

### 1. Which business problems belong in the database?

Enrollment validates a synthetic source and prevents duplicate personnel. Planning checks eligibility and coverage before proposing duty. Attendance and emergency release controlled historical publication. The four functions check eligibility and coverage, count verified contacts and calculate remaining shift time. Oracle keeps these rules consistent for every caller and can change related records in one transaction. The final application uses its approved current interfaces for scheduling and availability.

### 2. What happens when a column changes?

Parameters and local variables use column references such as `officer_reference.officer_id%TYPE`. Oracle derives the type and size from the column. A schema change can still invalidate dependent objects, so recompile and check errors after a change. Type anchoring does not validate business meaning or guarantee compatibility with external clients.

### 3. Which values may change?

Source freshness limits live in `personnel_source.max_age_minutes`. Coverage and enabled flags are stored in tables. The intake package uses named constants for its demo prefix, batch limit of 500 and fetch size of 100. These are implementation limits and require code review to change. Shift times and authorized sources come from stored records. Do not put passwords in SQL or documentation.

### 4. How are errors explained?

The routines raise controlled Oracle application errors with readable messages. A caller should show the safe message and retain technical details for authorized diagnosis. Functions distinguish missing or unknown IDs from a valid zero result. Procedures roll back their own work to a savepoint and preserve existing application errors. Unexpected failures receive a contextual error. The individual error ranges and recorded examples appear below.

### 5. Where should COMMIT happen?

The caller decides when the whole business operation is complete. Stored routines use savepoints and rollback on failure without committing unrelated caller work. [Test 03](../tests/phase5/03_mid_batch_rollback.sql) proves a failed batch leaves the earlier uncommitted baseline intact. [Test 07](../tests/phase5/07_caller_commit_example.sql) demonstrates a caller commit, a count of 1, explicit cleanup and a second commit with a count of 0. DDL commits implicitly in Oracle, so installation is separate from transaction testing.

### 6. What decisions do the four analyses support?

| Analysis | Question and recorded result | Possible decision |
|---|---|---|
| `ROW_NUMBER` | Top three districts by village count in each province. The output has 15 rows. | Review coverage planning in large districts. |
| `LAG` | Compare each assignment’s start with the previous end for the same officer. The recorded run returned no rows. | Investigate overlaps or back-to-back shifts when assignments exist. Empty output provides no overlap examples. |
| Running `SUM` | Count villages cumulatively by sector within each district. The output has 416 rows. | Track how much mapped geography has been considered. |
| `DENSE_RANK` | Rank districts by search count and show fallback count. The recorded output shows Nyarugenge with 1 search and 1 fallback. | Review demand and coverage gaps. One search does not establish a trend. |

See [query scripts](analytics/) and [recorded Oracle output](../screenshots/phase5_analytics_output.txt). The ranking queries use different tie rules. `ROW_NUMBER` uses district ID as a tie breaker; `DENSE_RANK` gives equal counts the same rank.

### 7. How was compilation proved?

The historical [compile test](../tests/phase5/04_verify_compilation.sql) checked `USER_OBJECTS` and `USER_ERRORS`. The [Oracle output](../screenshots/phase5_compile_evidence.txt) reports 11 required objects valid and no compiler errors. This counts four procedures, four functions, the package specification and body, and one trigger. [Screenshot 01](../screenshots/phase5_sql_01_compile.png) shows the PDB and statuses. Current final-schema checks are separate from this historical proof.

### 8. Which naming rules were used?

`PR_P5_` names procedures, `FN_P5_` functions, `PKG_P5_` packages and `TRG_P5_` triggers. Parameters use `p_`, local variables `v_`, constants `c_` and cursors `c_`. Named application errors use the `-208xx` range for these routines and `-205xx` for delegated operational rules. Consistent names make it easier to find code, identify inputs and outputs, and interpret logs.

## Procedures

All four historical procedures use `AUTHID DEFINER`. Column-based parameters use `%TYPE` unless noted. The caller owns the commit.

| Procedure | Parameters and output | Rules and error handling | Recorded evidence |
|---|---|---|---|
| [`PR_P5_ENROLL_ONE`](procedures/06_pr_p5_enroll_one.sql) | IN source code, external reference, village ID, external event ID and effective timestamp; IN OUT alias; OUT officer ID. Returns the stored normalized alias and ID. | Calls the intake package for one synthetic record. A repeated reference is skipped without overwriting it. Rolls back to its savepoint on failure; preserves application errors such as -20809 and -20812, otherwise reports -20840. | [Normal](../screenshots/phase5_normal_results.txt) shows alias normalization and returned ID. [Invalid](../screenshots/phase5_invalid_results.txt) shows unknown village and future date rejection. |
| [`PR_P5_PREPARE_PLAN`](procedures/07_pr_p5_prepare_plan.sql) | IN shift ID; OUT created and uncovered counts. | Delegates to the historical duty generator. Eligible officers and covered posts are required; proposals remain hidden. Rolls back on failure and preserves application errors; unexpected failures return -20841. | [Normal](../screenshots/phase5_normal_results.txt) shows a proposal; [invalid](../screenshots/phase5_invalid_results.txt) records -20841 for an unknown shift. |
| [`PR_P5_CONFIRM_ATTENDANCE`](procedures/08_pr_p5_confirm_attendance.sql) | IN assignment ID, supervisor ID and Y/N presence flag; OUT new assignment status. | Delegates to the historical supervisor workflow. Supervisor must be authorized and duty approved and in its time window. Preserves delegated errors such as -20501, -20516 and -20517; unexpected failure returns -20842 after rollback. | [Normal](../screenshots/phase5_normal_results.txt) records ACTIVE and visibility checks; [invalid](../screenshots/phase5_invalid_results.txt) records unauthorized supervisor rejection. |
| [`PR_P5_RELEASE_DUTY`](procedures/09_pr_p5_release_duty.sql) | IN assignment ID, supervisor ID and reason; OUT new status. | Historical release requires an authorized supervisor, meaningful reason and releasable duty. Preserves errors such as -20501, -20518 and -20519; unexpected failure returns -20843 after rollback. | [Normal](../screenshots/phase5_normal_results.txt) records RELEASED and hidden contact; [invalid](../screenshots/phase5_invalid_results.txt) records unauthorized release rejection. |

## Functions

| Function | Input and return | Rules and error handling | Caller and evidence |
|---|---|---|---|
| [`FN_P5_OFFICER_ELIGIBLE`](functions/02_fn_p5_officer_eligible.sql) | IN officer ID; NUMBER 1 for eligible, 0 for ineligible. | Checks active status, roster presence, enabled/fresh source and timestamps. A due pending event blocks eligibility. Null ID raises -20820, unknown ID -20821, unexpected failure -20822. | Historical planner and tests use the result to decide eligibility. [Normal](../screenshots/phase5_normal_results.txt) shows fresh/stale/fresh; [invalid](../screenshots/phase5_invalid_results.txt) shows null ID. |
| [`FN_P5_POST_COVERS`](functions/03_fn_p5_post_covers.sql) | IN post ID and village ID; NUMBER 1 when enabled coverage exists, otherwise 0. | Null inputs raise -20823; unknown IDs raise -20824; unexpected failure raises -20825. | Planning checks coverage. [Normal](../screenshots/phase5_normal_results.txt) shows covered and uncovered villages; [invalid](../screenshots/phase5_invalid_results.txt) shows missing post. |
| [`FN_P5_VILLAGE_CONTACT_COUNT`](functions/04_fn_p5_village_contact_count.sql) | IN village ID; NUMBER of distinct verified contacts. | Counts the historical verified-contact view. Zero is a valid fallback result. Null raises -20826, unknown village -20827, unexpected failure -20828. | Historical citizen lookup and tests use the count. [Normal](../screenshots/phase5_normal_results.txt) shows hidden, visible and released states; [invalid](../screenshots/phase5_invalid_results.txt) shows unknown village. |
| [`FN_P5_SHIFT_MINUTES_LEFT`](functions/05_fn_p5_shift_minutes_left.sql) | IN shift ID; NUMBER of active minutes remaining, rounded to one decimal. | Returns 0 before start or after end; UTC comparison handles midnight. Null raises -20829, unknown shift -20830, unexpected failure -20831. | Used for shift-time lookup in tests. [Normal](../screenshots/phase5_normal_results.txt) shows active, future and expired shifts; [invalid](../screenshots/phase5_invalid_results.txt) shows unknown shift. |

## Package, cursor and trigger

[`PKG_P5_PERSONNEL_INTAKE`](packages/01_pkg_p5_personnel_intake.sql) groups synthetic intake. Its specification exposes the record and indexed collection types and `IMPORT_DEMO_BATCH`. The body contains the private `REQUIRE_SYNTHETIC_SOURCE` validator, which locks and checks a registered enabled source with the required synthetic label and prefix. Callers cannot invoke that private routine. The public procedure accepts source and rows as IN, and returns created and skipped counts as OUT.

The explicit `C_EXISTING` cursor reads existing external references. It is opened, fetched with `BULK COLLECT ... LIMIT 100` and closed, including on errors. The procedure validates the full batch before writing. Two `FORALL` statements insert new officers and their event records. Bulk operations reduce SQL/PLSQL context switches for batches. Replays skip existing references. Invalid data, duplicate event IDs or a failed insert roll back the batch to its savepoint. The limit is 500 input rows. [Rollback proof](../screenshots/phase5_rollback_proof.txt) records a mid-batch -20811 collision and no partial inserts.

[`TRG_P5_EVENT_SOURCE_GUARD`](triggers/10_trg_p5_event_source_guard.sql) checks that an event’s source owns the officer. It raises -20880 for a mismatch and -20881 for an unknown officer. [Invalid results](../screenshots/phase5_invalid_results.txt) record the mismatch test. The trigger is an extra safeguard, not a substitute for source validation.

The private source validator raises -20801 for an invalid prefix, -20802 for a disabled or incorrectly labelled source, and -20803 when the source is missing. The public batch routine raises -20804 for an empty batch, -20805 for an oversized batch, -20806 for sparse indexes, -20807 for missing or invalid fields, -20808 for repeated event IDs, -20809 for an unknown village, -20810 for an ID-count mismatch, -20811 for a duplicate database key and -20812 for a future timestamp. It closes the cursor and rolls back to its savepoint on failure. The recorded tests cover selected branches.

## Testing matrix

These are recorded historical executions, not new tests. “Not separately recorded” means the cited result does not establish that particular case. Expected results are the code contract; observed results are limited to the linked output.

| Subprogram | Normal — expected / observed | Boundary — expected / observed | Invalid — expected / observed |
|---|---|---|---|
| `PR_P5_ENROLL_ONE` | Normalized alias and ID / PASS | Replay returns stored alias and ID / batch replay PASS; separate single-call replay not recorded | Unknown village -20809, future time -20812 / PASS |
| `PR_P5_PREPARE_PLAN` | Proposal and counts / PASS | No eligible candidate should be uncovered / workflow tests cover uncovered targets; standalone wrapper boundary not separately recorded | Unknown shift -20841 / PASS |
| `PR_P5_CONFIRM_ATTENDANCE` | Approved current duty becomes ACTIVE / PASS | Y or N only, current shift only / normal Y recorded; separate time-edge wrapper result not recorded | Unauthorized supervisor -20501 / PASS |
| `PR_P5_RELEASE_DUTY` | RELEASED and hidden / PASS | Only approved or active duty may release / release of active duty PASS; terminal-state wrapper test not separately recorded | Unauthorized supervisor -20501 / PASS |
| `FN_P5_OFFICER_ELIGIBLE` | Fresh active officer returns 1 / PASS | Stale source returns 0; fresh again 1 / PASS | Null ID -20820 / PASS; unknown ID -20821 not separately recorded |
| `FN_P5_POST_COVERS` | Covered returns 1 / PASS | Known uncovered returns 0 / PASS | Null post -20823 / PASS; unknown ID -20824 not separately recorded |
| `FN_P5_VILLAGE_CONTACT_COUNT` | Verified contact returns 1 / PASS | Proposed, approved-only and released return 0 / PASS | Unknown village -20827 / PASS; null village -20826 not separately recorded |
| `FN_P5_SHIFT_MINUTES_LEFT` | Active shift returns positive minutes / PASS | Future and expired shifts return 0 / PASS | Unknown shift -20830 / PASS; null shift -20829 not separately recorded |
| `IMPORT_DEMO_BATCH` | Two inserted / PASS | Replay skips two / PASS; limit 500 not separately recorded | Empty batch -20804, invalid alias -20807, collision -20811 / PASS |

Sources are [normal](../screenshots/phase5_normal_results.txt), [invalid](../screenshots/phase5_invalid_results.txt), [atomicity](../screenshots/phase5_rollback_proof.txt), [alias checks](../tests/phase5/15_alias_validation.sql), and [workflow acceptance](../tests/phase5/10_workflow_acceptance.sql). The [execution record](../tests/phase5/README.md) links later driver output. Test scripts describe additional checks; a script alone is not proof of execution.

## Evidence index

The accepted SQL image set contains **16 files**. Number 04 appears twice for different tests. These are historical captures; do not rename or replace them. Links below point to the files in main.

| Image | Evidence |
|---|---|
| [01](../screenshots/phase5_sql_01_compile.png) | Compilation and PDB |
| [02](../screenshots/phase5_sql_02_normal_bulk.png) | Normal lifecycle and bulk tests |
| [03](../screenshots/phase5_sql_03_bulk_source.png) | Cursor, bulk fetch and FORALL source |
| [04 aliases](../screenshots/phase5_sql_04_aliases.png) | Alias validation and atomic rejection |
| [04 invalid](../screenshots/phase5_sql_04_invalid.png) | Invalid inputs and error codes |
| [05](../screenshots/phase5_sql_05_rollback.png) | Mid-batch rollback |
| [06](../screenshots/phase5_sql_06_commit_cleanup.png) | Caller commit and cleanup |
| [07](../screenshots/phase5_sql_07_rank.png) | District ranking |
| [08](../screenshots/phase5_sql_08_previous_shift.png) | Previous shift analysis |
| [09](../screenshots/phase5_sql_09_running_total.png) | Running village total |
| [10](../screenshots/phase5_sql_10_demand.png) | Search demand ranking |
| [11](../screenshots/phase5_sql_11_roles_targets.png) | Role and target checks |
| [12](../screenshots/phase5_sql_12_pending_upgrade.png) | Pending-event upgrade |
| [13](../screenshots/phase5_sql_13_rest.png) | Attendance and rest boundaries |
| [14](../screenshots/phase5_sql_14_validity.png) | Validity deadlines |
| [15](../screenshots/phase5_sql_15_integrity.png) | Final integrity checks |

Additional Oracle output is available for [compilation](../screenshots/phase5_compile_evidence.txt), [normal cases](../screenshots/phase5_normal_results.txt), [invalid cases](../screenshots/phase5_invalid_results.txt), [rollback](../screenshots/phase5_rollback_proof.txt), [commit](../screenshots/phase5_commit_example_output.txt), [analytics](../screenshots/phase5_analytics_output.txt) and [privileges](../screenshots/phase5_privilege_evidence.txt). Driver files in [screenshots](../screenshots/) retain later acceptance output. Browser screenshots are not part of the 16 SQL images. No Phase V authority browser PNGs are tracked in this checkout; browser HTTP logs provide technical evidence only.

## Lecturer rubric review

| Criterion | Evidence and assessment |
|---|---|
| Procedures | Meets historical requirement: four procedures with IN, OUT and IN OUT across the set; normal and rejection results recorded. |
| Functions | Meets historical requirement: four calculation, validation and lookup functions; recorded results above. |
| Package | Meets historical requirement: specification, body and private source validator compiled. |
| Cursor and bulk | Meets historical requirement: explicit cursor, bounded BULK COLLECT and FORALL; source and rollback evidence linked. |
| Window functions | Meets historical requirement: four explained analyses. LAG had no rows in the recorded analytic run. |
| Exceptions | Handling exists in each required subprogram, with controlled application errors and contextual fallbacks. Some individual error branches lack separate recorded tests. |
| Transactions | Caller COMMIT, savepoints and rollback are documented; historical output shows atomic failure and committed cleanup. |
| Testing | Normal, boundary and invalid categories are covered across the routines. Individual unrecorded cases in the matrix remain evidence gaps. |
| Design answers | Eight project-specific answers appear above. |
| Code quality | Historical compile evidence reports 11 valid objects; anchored types, naming and comments are present. Current final-schema status is a separate acceptance result. |
| Deliverable headers | The original Phase V source, run order, upgrades and tests have the required name, ID, group and project headers. The two later generated archive restore scripts lack those headers, a genuine omission. They remain unchanged because this review is documentation-only. |

## Files and safe review

The [procedures](procedures/), [functions](functions/), [packages](packages/), [trigger](triggers/10_trg_p5_event_source_guard.sql), [analytics](analytics/) and [tests](../tests/phase5/) retain the academic source. [Historical run order](00_run_order.sql) is for reference. Read the final acceptance documentation before any database operation. Historical tests 01–03 use synthetic fixtures and rollback; test 07 commits and cleans up a synthetic source. Some later tests assume an idle academic baseline. Do not execute them on the populated final PDB. No new Oracle execution or personal reflection is claimed by this documentation review.
