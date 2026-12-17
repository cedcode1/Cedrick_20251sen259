# ABANYERONDO — single-operator final delivery

**Owner approval:** 16 December 2026. Baseline Phase VI commit `2864cc9`. Branch `final-single-operator`. Source delivery, not a claim of completed local Oracle acceptance.

## Daily workflow
One interactive operator uses the current weekly password. The owner retrieves it privately using the procedure in [Weekly operator password](OPERATOR_PASSWORD_ROTATION.md). The default `npm run authority` launches the new one-login operator workspace. No supervisor login, routine approvals, daily attendance, raw IDs or manual village-by-village duty setup.

1. Staff files: choose JSON, preview or save. The 25,958 national synthetic officers were already imported on the Phase VI baseline; do not duplicate or delete them. If stale, explicitly select the original pinned national file and choose **Renew unchanged practice roster**. Renewal verifies all current official fields and refuses any source with a personnel event; it never silently overrides official changes or clears reported unavailability. Signed updated files remain the proper path for changed personnel.
2. Duty hours: the owner selected 06:00–18:00 and 18:00–06:00 the next day, Kigali time. The worker creates one synthetic duty point per staffed cell, maps its villages, and prepares current and upcoming periods in bounded batches. Adjacent automatic shifts require different officers. Coverage remains subject to eligibility and fresh sources.
3. Report availability: province → district → sector → cell → optional alias/reference; select the officer and record a credible report. The hold is durable and separate from official status. The transaction commits before recovery. Restore only after a credible return report; old duties stay ended.
4. Citizen: current scheduled duty, approved practice service channel and no reported unavailability. Not verified physical presence. New searches exclude a committed hold immediately; already-open results can remain until the existing validity deadline (max 60 seconds). 112 fallback remains.

The national fixture contains aliases, not actual phone numbers. The generated channels are explicitly fictional. Real authorized contacts and external personnel feeds are not fabricated.

## Safe migration (Codex, actual local Oracle)
- Confirm current Git checkout, preserve private local configuration, actual national roster and all prior evidence. Back up the existing PDB/schema; don't recreate it or change system clocks. Stop both old servers and competing workers. Verify the actual existing accounts and records.
- Rotate any credential found in prior committed evidence, update ignored local configuration and verify it is no longer present in the current final files. Historical Git commits are not rewritten automatically.
- As CEDRICK_ADMIN in the existing project PDB, run `@plsql/single_operator_run_order.sql` after Phase VI is installed. This is additive; the original Phase IV/V installation scripts remain for their historic mode. Do not rerun old view/package scripts after the operator migration without reinstalling the operator overrides.
- Verify compilation, grants, existing Phase VI calendar rules/audit and all original geographic relationships. Preserve historic attendance and signed feed records. The legacy supervisor UI source and DB role exist solely for old academic regression tests; the new default frontend uses one operator. Do not run the old authority server as a second production workspace. Old workflow reconciliation is disabled after automatic scheduling is enabled.
- Run `npm ci`, `npm run check`, `npm test`; run existing actual HTTP security and role tests as appropriate. Start citizen with `npm start` and operator with `npm run authority` in separate terminals from innovation/citizen-web.

## One bounded final acceptance run
Use real Oracle and real HTTP, no fabricated results. Correct only actual blockers within the approved new workflow. Keep the earlier Phase VI PASS evidence intact and record any blocked baseline-dependent tests honestly. Do not delete the national data merely to satisfy old empty-baseline assertions.
- On an isolated idle copy, run `@tests/single_operator/01_schedule_and_availability.sql`. It exercises the actual new package, automatic listing without attendance, distinct shifts, repeated setup, hold, roster replacement, replacement recovery, restoration, no-candidate behavior and rollback. It intentionally refuses a populated baseline. Do not force it to run on the national roster. Existing Phase VI autonomous audit records remain.
- On the existing national demonstration database, verify the original 25,958 unique records and 2,142 cells/14,816 villages. If stale, exercise renewal preview, save and rejection of a changed/officially updated source on a controlled fixture; verify hold persistence. Verify no duplicate staff or source. Use the original published file; do not regenerate arbitrary unsigned JSON.
- Execute actual HTTP one-login flow: reject unauthenticated or bad-CSRF requests; login once; file preview/save/renew as applicable; set hours once; verify real cell coverage and scheduled targets; confirm idempotence after repeated worker cycles/restart, actual processing duration, and accurate dashboard counters. Do not present 2,142 as currently covered until Oracle actually reports it.
- Use an actual staffed cell outside Kigali: find officers by location and alias, report an active scheduled officer unavailable, verify immediate exclusion from fresh citizen results before recovery, then automatic replacement. Verify another eligible officer covers evening, not the same officer's morning period; official suspension, stale source, future/expired duties and expired contact still hide results. Verify hold persists through worker restart and unchanged roster replacement, explicit restoration cannot revive a terminal duty or make an officially suspended officer eligible, and no-candidate fallback. No PRESENT records created by automation. Verify existing saved-home behavior and 112.
- Verify one interactive account, protected endpoints, parameterized queries, no new direct citizen table grants, no supervisor actions on automatic cell posts, and preserved Phase VI employee weekday/holiday enforcement. Confirm native audit evidence if previously missing; preserve actual outputs.
- Inspect responsive frontend and error/empty/loading states with automated browser or HTTP tests where possible; owner alone captures manual screenshots. Do not invent screenshot results.
- Report actual counts, pass/fail/blocked tests, any remaining bounded limitations and final commit. Integrate Phase VII documentation after updating it to this approved scope (old presentation and business process describe attendance-confirmation and must not be passed off as the revised design). Freeze after the mandatory tests. No additional feature phase.

## Implementation references
`plsql/upgrade/21_single_operator_schema.sql` (additive fields), `22_single_operator_api.sql` (scheduling and availability), `23–26_operator_*.sql` (compatible public/eligibility/workflow overrides), `innovation/citizen-web/tools/operator-server.js`, `operator.hbs`, `authority-assets/operator.js` and `test/operator-presentation.test.js`.

## Current shift staffing

Automatic cell posts target two distinct eligible officers per shift. The citizen search lists the eligible scheduled officers for the selected area. The operator's default search lists only officers scheduled at that cell on the current shift. Use the separate Reported unavailable view to restore an availability hold.

The scheduler fills missing positions in batches. It preserves the 06:00–18:00 and 18:00–06:00 Kigali shifts, eligibility, rest and overlap checks. A location may have fewer than two officers when no eligible replacement is available. No physical attendance is inferred.

Apply `plsql/upgrade/30_multiple_current_officers.sql` as the project schema with the operator service stopped and a verified backup. Restart the operator service to resume scheduling. The read-only overnight acceptance test checks two distinct officers per post.
