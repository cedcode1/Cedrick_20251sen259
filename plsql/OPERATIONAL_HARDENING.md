> Historical Phase V planning record. The implementation was merged into main and the SQL evidence was accepted. Instructions and pending statuses below describe the earlier review period. See [the current Phase V documentation](README.md) for the final assessment and the later single-operator workflow.

# Phase V operational challenge — review branch, NOT live verified
Baseline: `e857717`. Student: IRAKOZE PEACE CEDRICK, 20251SEN259, Monday Group I.

| Audit finding | Proposed/implemented source correction |
|---|---|
| Existing intake accepts PL/SQL rows only; duplicate refs skipped even on changed roster | Local synthetic JSON file adapter; versioned full-snapshot replacement; exact replay does not refresh; conflicting ID, stale/future documents and duplicate rows rejected |
| Omitted people could remain available; refreshing source alone does not refresh unchanged officers | Explicit omission confirmation; operational hold not dismissal; atomic cancellation; per-person timestamp tied to document effective time |
| Phase IV event can silently ignore conflicting duplicate and apply future events now | Reject conflict, disabled/future event and roster-source mixing; local rollback |
| Public gate did not reject future-effective officer data or half-open shift boundary | Gate and scheduling eligibility hardened; source freshness maintained |
| Emergency release does not automatically choose a replacement; manual replacement can restore an old duty on failure | Separate release first and replacement proposal: commit real release independently; later propose on RELEASED/CANCELLED (including absent); no candidate returns NULL; human approval and new attendance |
| Citizen facade did not return officer aliases | Backward-compatible new search_demo_duty method; only clearly synthetic roster aliases, approved duty channels only, refresh and expiry notice; never expose private identity or real patrol locations |
| Direct auto_assign allowed multiple live assignments for one post/shift | Serialize post check; reject another live assignment; one-per-post baseline only |

## Explicit assumptions / limitations
This is an academic simulation, not a real personnel feed, and no actual roster has been supplied. JSON full snapshots only, not PDF/Excel, not delta files. Explicit source registration as CEDRICK_ADMIN, prefix P5_ROSTER_, label SYNTHETIC. No public import route or new ABANY_WEB privileges. Maximum 500 rows; reject empty documents to prevent accidental mass removal. Missing rows require explicit confirmation and are held out of operational duty, not considered dismissed. Keep all document versions in a restricted ledger; only synthetic aliases are exposed. Status/village changes cancel existing duty rather than silently moving an assignment. This is not live dispatch, authentication of real external sources, or a fairness/rest-hours roster optimizer. No claim that all gaps are closed: authority web UI, role-to-session binding beyond local owner, genuine source signatures, event quarantine/pending queue, scheduled replanning, concurrency stress, document retention policy and Excel/PDF format remain open. Existing event path is for non-document synthetic sources only. The browser refresh is a fresh Oracle read, not a live push feed.

## Deployment / exact next step
Review this branch before merging. Back up local schema (Oracle DDL auto-commits); check existing live object definitions before replacement. Stop if existing unexpected live changes or records. Run from repo root as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB:
```sql
@plsql/00_run_order.sql
@tests/phase5/09_roster_lifecycle.sql
```
Then run ALL prior Phase V and Phase IV tests, including real citizen HTTP tests. Review Phase IV test replay payloads for exact timestamps; do not weaken assertions. Check USER_ERRORS and grants; no runtime PASS until actual Oracle output. Use a fresh isolated demo source and operator-reviewed posts/coverage/shifts. Do not run migration in production.

Example local file (replace effective_at with a current authoritative ISO timestamp, not automatically on replay):
```json
{"source_code":"P5_ROSTER_LOCAL","document_id":"v1","effective_at":"2026-12-11T12:00:00+02:00","officers":[{"external_ref":"A","public_alias":"SYNTHETIC Officer A","village_id":"village-11010102","status":"ACTIVE"}]}
```
Register source once with a synthetic label, then from innovation/citizen-web run `node tools/import-roster.js /private/path/roster.json` with private ABANY_AUTH_DB_USER/PASSWORD/CONNECT. Review omissions before using `--allow-missing`. Document IDs cannot be reused for different content. Do not place roster files or credentials in GitHub.

Use existing authority API to create a shift, generate duty plan, approve and confirm actual arrival; create/approve an official synthetic duty channel. After a real emergency/absence, use existing release/attendance methods and commit release, then call `pkg_p5_roster.propose_replacement` as owner. If no candidate, keep uncovered and retain 112 fallback. Replacement is never active until separately approved and checked in. Use public search, refresh, verify stale contacts disappear after commit; saved home remains unchanged. Capture owner screenshots and evidence; mark all tests ORACLE_EXECUTION_PENDING / MANUAL_OWNER_PENDING.

## Local authority console (no public admin route)
The new `innovation/citizen-web/tools/authority.js` exposes a restricted synthetic operator workflow. Run it with the same private local admin environment as the import tool. Commands include register-source, create-supervisor, create-post, add-coverage, create-shift, plan, assignments, approve, arrive, release, replace, create-contact, approve-contact and revoke-contact. Each successful call commits separately. Use `release` then `replace`; a failed replacement must not undo a confirmed release. An absent attendance (`arrive ... N`) is also eligible for replacement. No real authentication or authority browser UI is claimed. Use only the isolated academic demo with no preexisting operational fixtures. The source code is not an authentication mechanism. Check every command and the public website against the actual Oracle database before merge.

Preview omissions with `node tools/import-roster.js /private/path/roster.json --allow-missing --preview`; it rolls the whole transaction back. Review counts before committing the same file. Counts are advisory: source locking and all validation are repeated on commit. The preview does not reserve state or renew freshness.

## Real HTTP regression (new opt-in mode)
Start the updated local citizen server as ABANY_WEB. Set private existing ABANY_TEST_ADMIN_PASSWORD and the appropriate connect string. From innovation/citizen-web, in PowerShell run `$env:ABANY_TEST_ROSTER='1'; node test/oracle.integration.js`. The test imports a synthetic document, verifies the actual website hides unassigned and unconfirmed officers, confirms the public synthetic alias, swaps an officer, imports a newer suspension document, checks the actual website again and cleans its fixtures. Output goes to `screenshots/phase5_roster_http_output.txt` (not the original Phase IV log). Run in an isolated academic database. Execution pending.

`release-and-replace ASSIGNMENT SUPERVISOR REASON` is a convenience command that commits a confirmed release BEFORE attempting the separate automatic candidate proposal. If the proposal fails, the release is intentionally not undone; the operator must review uncovered coverage. It does not create approval or attendance automatically.

## Superseding unified implementation
The initial audit above is historical. The new [completion contract](PHASE5_COMPLETION_CONTRACT.md) resolves the academic gaps through one local authority UI, signed synthetic adapter, durable event inbox, scoped plan targets, periodic recovery and actual acceptance tests. The previous command-line owner tools remain legacy/testing adapters; the new role-bound workflow is the normal academic demo path. Oracle and owner evidence pending. Real external protocol remains outside known scope.
