# Phase V acceptance ledger

BASE: `47dfc11d17f36eb175dbc195fd3d13c4eac89f59`
Branch: `phase5-operational-hardening`
Oracle target: owner’s Oracle 21.3 PDB `MON_20251SEN259_CEDRICK_AB_DB`.

## Completed

- Read all five binding contract, handoff, scope, and test documents.
- Captured live read-only preflight and a successful schema export before DDL.
- Applied the additive migration and corrected the Oracle failures found during compile and acceptance: collection count in SQL DML, generated NOT NULL name, ISO offset parsing, and rollback test helper naming.
- All rubric, roster, workflow, boundary, rollback, analytics, privilege, caller-commit, concurrency, Phase IV regression, and cleanup acceptance passed against the live PDB.
- Citizen and authority sites passed live HTTP/Oracle integration. Separate authority roles and the scheduled recovery worker were also verified.
- Final inventory confirms original 17,409 geographic objects and 26 original FKs remain; Phase V fixtures are cleaned, with no invalid objects or compiler errors.
- Local Node syntax check passed and unit tests passed 10/10. Synthetic owner demo files were generated and their signatures verified; generated signed files were removed afterward.
- Final owner screenshot guide is `tests/phase5/OWNER_SCREENSHOT_GUIDE.md`.

## Remaining owner evidence

The 12 manual UI screenshots listed in the guide remain `MANUAL_OWNER_PENDING`; no screenshots are fabricated or inferred from SQL text logs. Both local servers remain available at `http://127.0.0.1:3000` and `http://127.0.0.1:3001` while this local checkout is running. The owner can capture them independently without reporting each file to the agent.

## Publication boundary

The owner authorized uploading results to `phase5-operational-hardening`. Push the reviewed branch only. Do not merge into `main`; the owner must review the full verification results first.
