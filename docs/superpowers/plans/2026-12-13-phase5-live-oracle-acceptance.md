# Phase V Live Oracle Acceptance Plan

> **For agentic workers:** execute this plan inline, task by task. Keep results on `phase5-operational-hardening`; do not merge to `main` before owner review.

**Goal:** Execute and verify the unified Phase V contract on the existing Oracle 21c PDB and real local citizen and authority websites, preserving the Phase IV schema and geography.

**Architecture:** Use the additive migration and existing packages in this review branch. Keep Oracle as the authority for workflow state and run the existing tests against the owner’s actual local PDB; fix only observed failures without changing approved boundaries.

**Tech Stack:** Oracle 21c PL/SQL, SQL*Plus, Node.js, Express/Handlebars, Windows local servers.

**Spec:** `plsql/PHASE5_COMPLETION_CONTRACT.md`, `plsql/PHASE5_AGENT_HANDOFF.md`, `plsql/README.md`, `docs/requirements/project_scope.md`, `tests/phase5/README.md`.

## Global Constraints

- Use the actual PDB `MON_20251SEN259_CEDRICK_AB_DB`; do not recreate it or change ARCHIVELOG.
- Run as the documented accounts; never reset existing account passwords automatically.
- Preserve original 20 Phase IV application tables, their 26 FK rules, and all 17,409 geography objects.
- Apply only additive Phase V DDL; inspect current object definitions and stop on unexpected live changes.
- Use synthetic personnel, aliases, posts, and non-callable duty channels only.
- Keep `ABANY_WEB` restricted to `PKG_ABANY_PUBLIC`; do not expose authority packages or credentials.
- Keep the citizen search no-login/no-GPS path and preserve saved-home preference during alternate searches.
- No Phase V PASS claim without actual SQL*Plus, Oracle, HTTP, and test output; owner screenshots remain pending until captured by the owner.
- The owner authorized uploading the results to the requested Phase V branch. Push this branch only; do not merge it into `main` before the owner reviews the verification results.

## Review Focus

- Schema drift before DDL: compare actual definitions, object errors, grants, and synthetic records against expected state; stop on unexplained differences.
- Transaction safety: prove self-rollback and caller-level commit/cleanup without deleting unknown data.
- Time and ordering boundaries: test exact due-event, future, stale, replay, conflict, and shift-overlap semantics against Oracle time.
- Citizen disclosure: verify both websites use real Oracle connections and only show verified synthetic aliases after independent approval and attendance.
- Recovery and concurrency: verify release-first recovery, stopped-worker fail-closed behavior, resume, and no duplicate live post/shift duties.

## Task Sequence

### Task 1: Establish live baseline and migration safety

Record branch/commit, PDB identity, session user, timestamp, Oracle version, current objects/errors/grants, P5 demo rows, and counts for the original 17,409 geographic records. Compare the current live object definitions with the review branch migration. Back up the relevant owner schema/evidence before DDL. Do not mutate Oracle until identity and schema match the contract; stop on unexpected P5 objects, operational rows, or source drift.

**Verification:** saved read-only SQL*Plus output shows the expected PDB and user, all Phase IV base tables/FKs, original geography counts, current P5 state, and the exact migration preconditions.

### Task 2: Compile additive migration and verify schema

Run `@plsql/00_run_order.sql` and `@tests/phase5/04_verify_compilation.sql`; inspect every `USER_ERRORS` row and object status. Run `@tests/phase5/08_verify_roster_objects.sql` and `@tests/phase5/11_verify_workflow_schema.sql`. If a real implementation failure appears, reproduce it, add a failing test first, make the smallest contract-compatible fix, and rerun dependent compile/tests.

**Verification:** all expected Phase V objects are `VALID`, zero compile errors, correct grants, extension objects present, original Phase IV tables/FKs retained, and geography unchanged.

### Task 3: Run academic and operational Oracle acceptance

Run the original acceptance SQL scripts `01`, `02`, `03`, `05`, `06`, and `07`, then operational `09_roster_lifecycle.sql` and unified `10_workflow_acceptance.sql`. Record expected and actual values, including four analytics, batch idempotency, rollback, signed roster validation, supervisor flow, due-event fail-closed state, cancellation/replacement/uncovered results, and cleanup. Never remove unrecognized rows.

**Verification:** each SQL*Plus script exits successfully and emits its specified PASS/result assertions; fixtures roll back or are explicitly cleaned and verified.

### Task 4: Regress Phase IV and verify both websites with Oracle

Run Phase IV constraint/deletion/geography/citizen/role regressions with new evidence filenames. Run citizen Node checks, normal Oracle HTTP integration, opt-in roster HTTP integration, and authority-role integration using distinct actual database logins. Start the citizen server and separate authority server locally; verify login role binding, source preview/import, target/proposal/approval/arrival, public search, exception/release, recovery, no-candidate fallback, alternate search/home preservation, worker outage/resume, and concurrent same-post/shift/roster operations.

**Verification:** real HTTP responses reflect Oracle state, both servers connect using least-privilege accounts, all agreed integration tests pass, no secrets leak, and original Phase IV schema/geography remain unchanged.

### Task 5: Reconcile evidence and owner capture guide

Update only Phase V evidence, status documentation, and identified test/code corrections. Preserve all Phase IV screenshots. Provide exact owner screenshot filenames, UI/SQL steps, expected visible results, and PDB/time context. Leave manual rows `MANUAL_OWNER_PENDING` until the owner reports genuine captures. Produce a final report with exact commit and any blocked or failed acceptance gates; do not merge.

**Verification:** evidence checklist agrees with saved raw outputs and actual runtime observations; no fabricated outputs/screenshots or unsupported PASS claims.
