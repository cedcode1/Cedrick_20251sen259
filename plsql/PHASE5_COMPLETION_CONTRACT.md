> Historical Phase V planning record. The implementation was merged into main and the SQL evidence was accepted. Instructions and pending statuses below describe the earlier review period. See [the current Phase V documentation](README.md) for the final assessment and the later single-operator workflow.

# ABANYERONDO — unified Phase V completion contract

Student: IRAKOZE PEACE CEDRICK · 20251SEN259 · Monday Group I.  
Source baseline: the agreed 16 November 2026 operational design, Phase I business process and permanent citizen-first scope. Lecturer Phase V minimums remain separate. This is an academic prototype; only synthetic personnel, aliases, posts and non-callable duty channels are used. No real deployment or policy claims.

## Original design → implemented pathway → acceptance gate

| Original requirement | Integrated source implementation | Required evidence |
|---|---|---|
| External personnel authority, not internal HR | Signed synthetic ROSTER/EVENT envelope, version ledger, durable event inbox and ordering; admin UI validates/imports | tampered/unknown source rejected, exact replay, conflict, stale/future and rollback |
| Replace outdated roster without losing history | Preview, explicit omission/empty confirmation, transactional reconciliation, source time and per-person watermark; no invented dismissal | old document rejected; new snapshot cancels changed duty; held officers retained |
| Hybrid scheduling for defined area | Explicit shift/post targets, bounded configured rest, overlap and post checks, least allocated-shift count then ID, authorized manual override | target only, overlap/rest rejection, no duplicate live duty; no premature publication |
| Supervisor decides actual attendance | Separate supervisor account, approve/present/absent/release; role-bound Oracle facade | unauthenticated/incorrect role rejected; proposal and approval alone hidden |
| Emergency or authoritative status change | Commit change first, then periodic/triggered reconciliation of durable targets; proposed replacement or uncovered; retry worker | no old duty resurrection; recovery after restart; independent approval and attendance |
| Citizen saved/selected-area search | Restricted ABANY_WEB facade, one session-private statement-consistent snapshot for count, audit and cursor; existing fallback/refresh | real website, no login, preserve home, only verified synthetic alias and approved non-callable contact |
| Operational visibility and history | Authority dashboard, source freshness, document/event/audit history, explicit target states, source/post disable, shift cancellation, contact expiry/revoke | source disable/re-enable requires fresh data; cancelled duties not revived; uncovered state honest |
| Lecturer PL/SQL requirements | Original 4 procedures, 4 functions, bulk intake package, four analytics and tests; additional project packages are extensions | original grading tests, all objects VALID, actual outputs, owner screenshots |

## Architectural invariants

The C01–C09 controlled corrections passed live acceptance on 14 December 2026. The implementation is frozen for owner screenshots. The [correction record](../tests/phase5/CONTROLLED_CORRECTIONS.md) traces each reproduced defect to its implementation, test and actual result. All uncaptured manual images remain `MANUAL_OWNER_PENDING`.

| Workflow capability | Integration administrator | Duty supervisor | Automatic recovery |
|---|---|---|---|
| Signed personnel ingestion, source/post/coverage configuration and rest setting | Allowed | Rejected | Existing admin identity processes due events |
| Duty approval, attendance, emergency release, manual override and public contact approval | Rejected | Allowed | Creates proposals only |
| Existing shift/target setup, contact revoke/expiry and reconciliation | Existing permissions retained | Existing permissions retained | Reconciles configured targets |

Trusted schema-owner maintenance and original academic test capabilities remain available. Application DB users have no direct grants to the lower-level management routines. Draft-target removal cancels only unconfirmed proposals, requires a reason and records the transition atomically. Confirmed attendance continues to contribute to rest after terminal duty states, with a conservative scheduled end when departure is unknown.

- External simulator is the only source of personnel status/location decisions. Admin submits signed snapshots/events; never decides actual employment. Missing rows are operational holds, not dismissal. Exact signed bytes are verified with HMAC-SHA256 using a source-specific private key. Keys are not stored in the repository. This is a **synthetic local protocol**, not integration with an actual authority.
- Current snapshot and events share one effective-time watermark. Future events remain pending until effective; superseded events cannot rewrite the current state. Conflicting event ID leaves original untouched and records a conflict. Unknown valid events are quarantined. Freshness never renewed by exact replay. A stale source restoration cancels affected old assignments rather than silently republishing old attendance.
- Planned scope is durable in P5_PLAN_TARGET, even if no eligible officer exists. Worker reconciles only configured workflow targets and synthetic officers, not every real geographic location. Operator chooses shift intervals and coverage; no invented real shift timetable. Rest minutes configurable 0–1440 for the demo; 0 means overlap-only, not an official rest policy. Candidate balancing is count of allocated shifts, not verified working hours. Proposals cannot approve themselves. The transaction mutex serializes supported authority mutation paths; direct owner SQL is trusted maintenance and must not run concurrently.
- Release, absence, cancellation and authoritative changes commit before independent recovery. If the worker fails, invalid public duty remains hidden; uncovered/pending target remains available for retry. Worker runs on the local authority process every 30 seconds, not an external always-on service. When stopped, Oracle still enforces eligibility/freshness/expiry; resume processes due events and reassesses targets.
- Public account stays ABANY_WEB with only original geography reads and public facade. Dedicated ABANY_AUTH_ADMIN and ABANY_AUTH_SUP logins have only session and workflow package access; their fixed synthetic actor is bound to DB SESSION_USER. Server-side local passwords and signed CSRF-protected sessions are separate from database credentials. No real identity, private phone, GPS, or dispatch is exposed. Owner is trusted for maintenance.
- Citizen result cursor and audit count read one consistent snapshot; cursor is consumed before commit; temporary rows disappear on commit and are session-isolated. Public results are observations, not indefinite guarantees, and the browser expires old results. Refresh re-queries Oracle.

## Schema extension (additive, not a replacement)

The original 20 permanent application tables and 2 staging tables remain. Five durable extension tables: PERSONNEL_ROSTER_DOCUMENT (source, document version, payload, effective/import times), P5_FEED_EVENT (source/event key, effective/occurred/received times, pending/applied/stale/quarantined state), P5_PLAN_TARGET (shift/post scope and actor), P5_OPER_LOCK (single mutex and demo rest setting), P5_WORKFLOW_AUDIT (actor/action/object/reason/time). OFFICER_REFERENCE gains ROSTER_PRESENT_FLAG. P5_SEARCH_RESULT is a session-private global temporary table, not a permanent data store. Original Phase IV ERD and evidence remain historical; this is the extension data dictionary.

OFFICER_REFERENCE.PENDING_EFFECTIVE_AT is reconciled from the existing pending inbox by the repeatable upgrade before dependent compilation. C04 adds only KNOWN_VALID_UNTIL to the session-private search result and a public facade overload. Existing six-argument cursor consumers retain their original columns. The new overload returns Oracle observation time and the earliest shift, contact, source-freshness, officer-freshness or pending-event deadline. The website caps the resulting display lifetime at the existing 60 seconds and expires it on tab restoration. Duplicate village labels include their original ID only where disambiguation is needed.

```mermaid
flowchart TD
 S[Signed synthetic source] --> D[Versioned roster or event inbox]
 D --> O[Officer reference and personnel event history]
 T[Explicit shift/post targets] --> R[Reconcile coverage]
 O --> R
 R --> A[Proposed duty]
 A --> H[Supervisor approval and attendance]
 H --> V[Verified-contact Oracle view]
 V --> C[Restricted citizen lookup]
 D --> X[Cancel invalid duty]
 X --> R
 H --> Y[Release or absence]
 Y --> R
 R --> U[Uncovered if no candidate]
 U --> R
```

## Owner demo and evidence

After Codex confirms all Oracle objects valid, tests pass and both servers are local, provision authority accounts once. Copy .env.authority.example to .env.authority, use distinct private random credentials and source key; never commit secrets. Launch citizen website normally and `npm run authority` in another terminal. Admin registers configured P5_ROSTER_LOCAL source and synthetic post, maps known source village, creates non-callable contact. Use current authoritative timestamps, not stale examples. Synthetic source sender signs the JSON with `ABANY_FEED_SIGNING_KEY` set privately: `node tools/sign-feed.js ROSTER /private/roster.json /private/roster.signed.json`. Use the signer EVENT mode for official delta. Example snapshot shape: source_code, document_id, effective_at (ISO offset), officers array with external_ref/public_alias/village_id/status. EVENT shape: source_code, event_id, external_ref, event_kind, effective_at, occurred_at, village_id for transfer/enrollment and public_alias for enrollment only. No real personnel or phone numbers.

| Owner screenshot (all MANUAL_OWNER_PENDING) | Actual UI action / expected |
|---|---|
| phase5_authority_01_signin.png | Separate authority sign-in, no citizen admin routes |
| phase5_authority_02_document_preview.png | Admin signed document preview shows counts, no saved changes |
| phase5_authority_03_document_history.png | Commit document; version ledger visible; no automatic public contact |
| phase5_authority_04_target_plan.png | Supervisor creates shift/target; proposal and target state visible |
| phase5_authority_05_approval_hidden.png | Approve without arrival; citizen search remains hidden |
| phase5_authority_06_verified.png | Confirm actual synthetic presence + approved contact; citizen sees synthetic verified alias |
| phase5_authority_07_exception.png | Release or signed suspension; old duty hidden |
| phase5_authority_08_recovery.png | Replacement proposed, not publicly available until independently confirmed |
| phase5_authority_09_uncovered.png | No candidate: private uncovered target and public 112 fallback |
| phase5_authority_10_document_update.png | Signed replacement/omission, document history and updated eligibility |
| phase5_authority_11_events.png | Future/duplicate/stale/conflict states; no premature changes |
| phase5_authority_12_privileges.png | Actual Oracle PDB identity and restricted roles/compile evidence |

Use the owner’s verified PDB and capture genuine results. The 13 December 2026 local run verified compilation, SQL acceptance, Phase IV regressions, two-session Oracle serialization, both HTTP integrations, authority role boundaries, and the startup/30-second worker; see [generated outcomes](../tests/phase5/README.md). Owner GUI evidence remains `MANUAL_OWNER_PENDING` until the owner captures it. Real external format/identity/signature protocol, production governance/availability, operational policy and public deployment remain explicitly outside the synthetic academic implementation. This is one contract to finish, not a mandate to invent policies or repeatedly redesign approved behavior.

**Due-event fail-closed invariant:** OFFICER_REFERENCE also carries PENDING_EFFECTIVE_AT, derived from the earliest pending authoritative event for that officer. When its time arrives, Oracle eligibility, assignment validation and citizen search hide that officer even if the background worker is stopped or fails. A newer snapshot supersedes older pending events; successful processing recomputes the watermark. This prevents a worker outage from publishing an already-effective suspended/changed record. The self-rollback test explicitly checks public lookup before applying the due event.
