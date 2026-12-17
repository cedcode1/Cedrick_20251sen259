## Final schema cleanup

The final installation applies upgrades 32 and 33 to remove unused legacy standalone routines, reporting views and the old intake package. The definitions are preserved in `plsql/archive/`. Historical Phase V tests that call these objects need the archived definitions restored in an isolated academic schema. Reapply the guarded cleanup afterward. Do not remove operational data or audit history.

The plain-English guide is `output/pdf/ABANYERONDO_Database_Guide.pdf`. Rebuild it with `python tools/build_database_guide.py` (requires ReportLab).

# ABANYERONDO — Phase V PL/SQL Development

**Student:** IRAKOZE PEACE CEDRICK · **ID:** 20251SEN259 · **Group:** Monday Group I  
**Course:** INSY 8311 — Database Development with PL/SQL · Instructor: Eric Maniraguha  
**PDB:** `MON_20251SEN259_CEDRICK_AB_DB` · Oracle 21c · Execute as `CEDRICK_ADMIN`.

**Status: Live Oracle compilation, SQL acceptance, Phase IV regressions, two-session concurrency, and both Oracle-backed websites were verified on 13 December 2026. Owner GUI screenshots remain `MANUAL_OWNER_PENDING`; this branch is not merged.** The Phase III PDB and Phase IV tables are reused; no underlying physical schema is replaced, no original geographic records are modified, and no actual security personnel are impersonated. The Phase IV `PKG_ABANYERONDO` and public `PKG_ABANY_PUBLIC` remain the owners of shift state and verified citizen search. Detailed generated outputs are indexed in [Phase V runtime evidence](../tests/phase5/README.md).

## Lecturer's eight design questions — answered before execution

The final C01–C09 controlled acceptance passed on 14 December 2026. The [correction record](../tests/phase5/CONTROLLED_CORRECTIONS.md) maps each change and regression to actual evidence. Independent supervisor decisions, populated pending-event backfill, retained worked intervals, exact browser expiry, atomic draft-target correction, duplicate village identifiers and blank-alias validation are verified. The existing four procedures, four functions, bulk package, trigger and analytical demonstrations continue passing. Implementation is frozen for the [owner screenshot checklist](../tests/phase5/OWNER_SCREENSHOT_GUIDE.md), whose uncaptured items remain MANUAL_OWNER_PENDING.

### 1. What business problem does every procedure/function solve, and why in Oracle?

| Phase V object | Role / call site | Why the rule belongs in the database |
|---|---|---|
| `PR_P5_ENROLL_ONE` | Simulated trusted feed adapter / SQL*Plus test; `IN` source/refs/village/event/time, `IN OUT` alias, `OUT` generated officer ID | Enforce source identity, unique external refs, atomic personnel/event creation consistently for every client |
| `PR_P5_PREPARE_PLAN` | Authority scheduler or scheduled job, `IN` shift and two `OUT` counts | Reuse the already tested overlap/eligibility checks of `PKG_ABANYERONDO.GENERATE_DUTY_PLAN` |
| `PR_P5_CONFIRM_ATTENDANCE` | Authenticated supervisor session in a future authority backend; `IN` assignment/supervisor/presence, `OUT` resulting state | Confirming actual presence must be atomic with the duty status transition and log |
| `PR_P5_RELEASE_DUTY` | Authenticated supervisor/emergency exception process; `IN` assignment/supervisor/reason, `OUT` new state | Citizen lookup must stop displaying revoked duty immediately and consistently |
| `FN_P5_OFFICER_ELIGIBLE` | Scheduling validation and demo tests; `IN` officer, `RETURN NUMBER` (1/0) | Centralize source freshness/status and avoid stale eligible officers |
| `FN_P5_POST_COVERS` | Authority post configuration/tests; `IN` post/village, `RETURN NUMBER` (1/0) | Coverage must match the authoritative `POST_COVERAGE` junction |
| `FN_P5_VILLAGE_CONTACT_COUNT` | Citizen availability reports/tests; `IN` village, `RETURN NUMBER` | Query only the protected `VW_VERIFIED_DUTY_CONTACTS` gate, not unconfirmed schedules |
| `FN_P5_SHIFT_MINUTES_LEFT` | Scheduler/supervisor planning; `IN` shift, `RETURN NUMBER` | UTC-aware calculation from exact Oracle shift timestamps, including midnight rollovers |
| `PKG_P5_PERSONNEL_INTAKE.IMPORT_DEMO_BATCH` | Trusted local synthetic feed simulator only | One all-or-nothing source-controlled intake, with unique keys, events and bulk DML; never exposed through citizen web |
| `TRG_P5_EVENT_SOURCE_GUARD` | Automatically when `PERSONNEL_EVENT` is inserted or its source/owner changed | An event's source must own its officer, a cross-table invariant not covered by independent FKs |

The 4 new standalone procedures and 4 new standalone functions fulfill the lecturer's range of **3–5 each**. The one new related package has both specification and body and a **private** source validator. The trigger is an additional justified safeguard, **not** a claimed Phase V rubric requirement.

### 2. How does the code survive column type/size changes?

Procedure/function parameters, input-record fields, and working variables use `%TYPE` anchors from the real Phase IV tables (`OFFICER_REFERENCE`, `PERSONNEL_SOURCE`, `VILLAGE`, `DUTY_ASSIGNMENT` and `PERSONNEL_EVENT`). Public routine signatures for caller codes remain clear. PL/SQL dependent objects must still be **recompiled and retested** after a schema change; `%TYPE` reduces, but cannot eliminate, migration work. No duplicated country/village name columns have been introduced.

### 3. What values may change, and how are hard-coded values avoided?

The source maximum age is in `PERSONNEL_SOURCE.MAX_AGE_MINUTES`, source enabled state and last successful refresh are stored in the source row, duty times are in `DUTY_SHIFT`, eligibility and approval are in their respective records, and search location is an argument. The package uses named constants `C_FETCH_SIZE=100`, `C_MAX_BATCH=500`, and `C_DEMO_PREFIX='P5_DEMO_'`: these are explicit **academic safety/operational limits**, not real employment policy. A future authenticated integration would replace the demo-only entry point and obtain configurable thresholds through reviewed settings. The existing official 112 fallback is a citizen-display behavior, **not an invented officer phone number**.

### 4. What errors arise and what will the user see?

| Failure | Code/handling | User-facing interpretation |
|---|---|---|
| Source absent, disabled or not explicitly synthetic | `-20801`–`-20803` | Trusted demo source required; no import attempted |
| Empty/oversize/non-dense batch, invalid IDs/aliases/villages | `-20804`–`-20809` | Fix source input before retry |
| Conflicting event ID / uniqueness violation midway | `-20811` | Whole batch rolled back; source owners can resubmit after correcting event |
| Future-dated enrollment incorrectly becoming ACTIVE | `-20812` | Reject until official effective date, rather than publishing a premature active record |
| Officer ID missing/not found | `-20820`, `-20821` | Do not expose or schedule nonexistent staff |
| Post/village missing or invalid | `-20823`, `-20824`, `-20826`, `-20827` | Select a valid geographic location |
| Shift missing or invalid | `-20829`, `-20830`, `-20841` | Review the target shift |
| Attendance or release rejected by Phase IV policy | `-20501` etc. | Supervisor authorization, current shift and approval must be valid |
| Wrong official event source | `-20880`, `-20881` | Do not apply an event to another source's officer |
| Unexpected database failure | `-20822` etc. | Caller receives a controlled failure; only authorized server logs contain diagnostics |

Every new **stored procedure and function** has a declared exception handler. The package has an explicitly handled `NO_DATA_FOUND` and a batch handler that rolls back then reraises. It does not silently convert unknown database failures into success. The browser must not display raw ORA stacks or call internal routines as `ABANY_WEB`.

### 5. Where should COMMIT occur, and why?

**COMMIT belongs in the caller**, not in the procedures/functions/packages. The intake package establishes `SAVEPOINT P5_BATCH_BEGIN`; any mid-batch error triggers `ROLLBACK TO` that savepoint, preserving earlier legitimate caller work. Standalone mutations similarly establish local savepoints and return errors without making partial changes. The caller chooses to `COMMIT` only after verifying the whole business operation. `tests/phase5/03_mid_batch_rollback.sql` deliberately collides on a previously used external event ID **after FORALL inserted officers**, then asserts no partially added officer or event survived. `07_caller_commit_example.sql` shows COMMIT visibility and explicit cleanup using an inert synthetic-only source.

### 6. What does each window-function result mean for business decisions?

| File / Oracle analytic | Question answered | Decision supported |
|---|---|---|
| `11_district_village_rank.sql` — `ROW_NUMBER() OVER(PARTITION BY...)` | Top districts by real village count within each province | Prioritize configuring official patrol-post coverage |
| `12_previous_officer_shift.sql` — `LAG()` | Does an officer have an overlapping or back-to-back duty? | Supervisor review for assignment quality and rest |
| `13_running_sector_coverage.sql` — `SUM() OVER(ROWS...)` | Running cumulative villages for a district's sectors | Plan phased mapping / coverage setup |
| `14_citizen_search_demand_rank.sql` — `DENSE_RANK()` | Which districts have the most search attempts and fallback events? | Review where verified public coverage is missing |

The district and sector reports work immediately from existing **real source geography**. The shift and search audit reports can be empty until synthetic or authorized operational activity exists; do not fabricate entries just to obtain a nonempty screenshot.

### 7. How will compilation be proved?

Execute `@plsql/00_run_order.sql`, which checks the PDB and runs dependencies in order, then `@tests/phase5/04_verify_compilation.sql`. It queries `USER_OBJECTS`, `USER_ERRORS` and fails unless **all 11 objects** (package spec/body, four functions, four procedures and trigger) are `VALID`. Pair this with a genuine SQL*Plus/SQL Developer screenshot containing the PDB name and timestamp. GitHub static CI is **not** an Oracle compiler and must never be treated as compile evidence.

### 8. Which naming convention, and why?

- Procedures: `PR_P5_<ACTION>`; functions: `FN_P5_<QUESTION>`; package: `PKG_P5_<DOMAIN>`; trigger: `TRG_P5_<GUARD>`.
- Cursor: `C_<PURPOSE>`; constants: `C_<PURPOSE>`; variables: `V_<PURPOSE>`; parameters: `P_<PURPOSE>`; local exceptions with clear numeric `RAISE_APPLICATION_ERROR(-20xxx,...)` codes.
- Consistency makes dependencies, tests, error traces and ownership easier to audit and prevents accidentally executing a reporting query as an authority-level mutation.

## Explicit cursor and bulk-processing proof

`PKG_P5_PERSONNEL_INTAKE` declares an **explicit cursor** `C_EXISTING` to enumerate already-imported external officer IDs, retrieves batches with `FETCH ... BULK COLLECT ... LIMIT C_FETCH_SIZE`, then uses two `FORALL` statements for officer and event insertion. Bounded fetch avoids loading an unbounded full existing-officer list into one collection at a time. Bulk DML reduces SQL/PLSQL context-switch overhead when importing many new officers. The package fails as one unit if any new event collides with an existing unique external event.

## Non-negotiable ownership and citizen safety

- The five original geography source JSON files and the 17,409 administrative objects are **not modified**.
- Simulated personnel sources must be explicitly labeled `P5_DEMO_` and `SYNTHETIC`; no real officer records or telephone numbers are being fabricated.
- The external personnel authority must eventually supply verified enrollments/events over an **authenticated** channel. This Phase V package is a **simulated intake**, not that future real integration.
- Enrollment alone creates NO patrol coverage, shift, approved duty assignment, confirmed attendance or public phone.
- An officer becomes discoverable **only** through the Phase IV gated view and restricted citizen API after all approvals; citizen searches without a verified contact still show the official emergency fallback.
- `ABANY_WEB` must retain EXECUTE on **`PKG_ABANY_PUBLIC` only**, never on intake or supervisor packages.
- The existing `PKG_ABANYERONDO` continues to own authoritative personnel events, hybrid scheduling, supervisor approval, check-in, emergency release and verified search. Avoid duplicate logic.

## Exact run order and handoff

Run in SQL*Plus/SQLcl from repository root, after verifying `SELECT USER, SYS_CONTEXT('USERENV','CON_NAME') FROM dual;`:

```text
@plsql/00_run_order.sql
@tests/phase5/01_normal_and_citizen_acceptance.sql
@tests/phase5/02_invalid_and_boundary.sql
@tests/phase5/03_mid_batch_rollback.sql
@tests/phase5/05_analytics_results.sql
@tests/phase5/06_public_privilege_regression.sql
@tests/phase5/07_caller_commit_example.sql
```

The compile step already runs `04_verify_compilation.sql`. The tests use **self-rollback fixtures**, except `07` which explicitly COMMITs and removes an inert source to prove caller-level transaction control. Its unusual cleanup requirement is documented in that file. If existing unexpected P5_DEMO records are present, investigate before rerunning, rather than deleting anything indiscriminately. Owner controls all GUI screenshots and manually records their outcome; no manual PASS is automatically granted.

- [Per-test outcomes and owner screenshot checklist](../tests/phase5/README.md)
- [Full citizen-first project scope](../docs/requirements/project_scope.md)
- [Phase IV verified contact view](../database/ddl/08_operational_views.sql)
- [Existing public-only Oracle facade](../database/ddl/11_public_citizen_api.sql)
- [Local agent execution brief](PHASE5_AGENT_HANDOFF.md)

**Current status codes:** `ORACLE_RUNTIME_VERIFIED`; `MANUAL_OWNER_PENDING`.

## Operational hardening review branch
The additional `PKG_P5_ROSTER` is a project extension, separate from the lecturer's original four procedures/four functions and bulk intake package. See [operational challenge, migration and assumptions](OPERATIONAL_HARDENING.md). `08_verify_roster_objects.sql` and `09_roster_lifecycle.sql` both passed in the live PDB; the original eleven rubric objects also compiled VALID and passed their tests.

## Unified academic lifecycle (current review branch)
The authoritative acceptance contract is [Phase V completion contract](PHASE5_COMPLETION_CONTRACT.md). The original lecturer deliverables remain (four standalone procedures, four standalone functions, bulk intake package, four analytics). Additional roster/workflow packages implement project behavior rather than inflating rubric counts. `10_workflow_acceptance.sql`, `11_verify_workflow_schema.sql`, the authority-role test, concurrent-session test, and normal/roster HTTP tests passed after compilation. The 20 Phase IV application tables remain; five durable extension tables and one session-private temporary result table are additive. Only owner GUI screenshots remain pending.

Pending effective events also have a derived officer watermark; Oracle refuses eligibility at the effective boundary even while the local worker is stopped. See the completion contract.
