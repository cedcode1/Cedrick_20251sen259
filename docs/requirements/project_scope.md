# Project boundary and operational requirements

## Owns
1. Verified administrative geographic lookup and saved/current/selected location logic.
2. External-event ingestion, validation, event history and derived eligibility state.
3. Duty check-in/availability, public-approved duty-contact access and search audit.
4. Data-freshness warnings, supervisor administrative availability views and official emergency fallback.

## Does NOT own
Hiring decisions, payroll, transfer approvals, dismissal decisions, disciplinary judgments, personal phone publication, official emergency dispatch, or RNP emergency operations.

## Event contract (simulation)
Each upstream message should contain `source_system`, `event_id`, `officer_ref`, `event_type`, `effective_at`, `occurred_at`, `payload`, `source_signature` (or authenticated channel), `received_at`. Events must be idempotent and ordered by effective time or sequence; conflicts are quarantined for human review. Data source trust is separate from event occurrence.

## Public availability rule
To show a contact: officer eligible AND currently assigned to the requested area AND checked-in for a current shift AND not suspended/dismissed AND not expired/stale AND duty contact approved for public display. A schedule alone never establishes actual availability. Return last-verified indicator. Never expose unapproved personal numbers.

## High-value acceptance tests
- Search home area returns same area after user searches Rubavu, without overwriting Kigali preference.
- Duplicate event processed once, not twice.
- Late transfer does not override a newer assignment.
- Suspension blocks public result immediately and leaves audit history.
- No check-in: no "available" public contact.
- A full day of silent upstream feed generates a freshness warning, not false confidence.
- No verified contacts -> fallback official emergency number and clear messaging.
- Citizen can select a different district/sector manually without precise GPS permission.

## PERMANENT NON-NEGOTIABLE: CITIZEN-FIRST END-TO-END COVERAGE

This rule was explicitly reinforced by the project owner after Phase IV initially
modeled **only geographic data**. **Do not repeat that mistake.**

Every subsequent architecture, database, API, frontend, test, diagram, prompt, and
phase submission MUST trace **both** the authority-side preparation of verifiable
current-duty data **and** the citizen-side retrieval of the right approved contact.

**Required citizen journey:**
1. Citizen opens Node.js/Express + Handlebars website (no login or GPS required for search).
2. Citizen chooses saved home location OR another district/sector/cell/village.
3. The selected different location must NOT overwrite saved home preference.
4. System maps selected area to explicitly configured patrol-post coverage.
5. Oracle enforces source-eligible officer, correct authorized administrative area,
   currently active shift, approved duty assignment, supervisor-confirmed arrival,
   fresh authenticated upstream information and approved/unexpired public contact.
6. Only verified duty contacts may be displayed (never personal/unapproved numbers).
7. No verified match → honest "no verified contacts" and official emergency 112 fallback.
8. Search attempts and result counts are recorded without requiring real citizen identity.

**Authority-side requirements:** external personnel management controls hiring,
dismissal, suspension, transfer and official village; our system controls automatic
shift generation, hybrid authorized overrides, patrol posts, actual attendance and
availability indexing. Emergency release must remove results immediately, propose
replacement, and require its attendance confirmation anew.

**Acceptance tests required in every future phase:** schedule without check-in hidden;
unapproved contact hidden; stale feed hidden; emergency release hidden; replacement
hidden until supervisor confirms attendance; official suspension hidden immediately;
idempotent duplicate external event; out-of-order transfer cannot override newer state;
search alternate area preserves saved home; anonymous no-result search returns fallback.
Use SYNTHETIC officers, shifts and duty contacts, never real officers or personal phones.

**Phase IV implementation paths:** `database/ddl/05_operational_tables.sql`,
`06_operational_constraints.sql`, `07_operational_indexes.sql`,
`08_operational_views.sql`, `09_operational_api.sql`, and
`database/tests/11_citizen_flow_tests.sql`. These scripts passed real Oracle execution on 8 December 2026; see the [Phase IV evidence index](../../screenshots/PHASE4_EVIDENCE_CHECKLIST.md).

**Project governance:** if a future phase only models the authority side, it is
INCOMPLETE regardless of how strong its SQL, diagrams or screenshots appear.

**Citizen website source path:** `innovation/citizen-web/` (Node.js + Express + Handlebars), which calls only the `PKG_ABANY_PUBLIC` citizen facade as restricted `ABANY_WEB`. Never grant the citizen account EXECUTE on internal `PKG_ABANYERONDO` supervisor/event routines. Phase IV live HTTP/Oracle integration passed on 8 December 2026; the Phase V rerun and roster-mode flow both passed on 13 December 2026. Phase V authority GUI screenshots are still owner-captured; see the [runtime evidence index](../../tests/phase5/README.md).

**Automatic duty plan acceptance:** `PKG_ABANYERONDO.GENERATE_DUTY_PLAN` must propose one eligible/nonoverlapping officer per covered active post in a DRAFT shift and report uncovered posts. This is a prototype scheduling baseline; duty rest/fairness policies are future decisions. A PROPOSED assignment must never appear in citizen search without supervisor approval and PRESENT attendance.

## Phase V permanent integration boundary

The project now includes `PKG_P5_PERSONNEL_INTAKE`, a separate **synthetic-only** initial officer enrollment package. It models how future official personnel records can be imported (unique source key + external officer reference + authoritative enrollment event), with batch idempotency, a private validator, explicit cursor, bounded BULK COLLECT, FORALL, and SAVEPOINT rollback. Its public entry is **not granted to ABANY_WEB**.

**This does NOT mean a real authenticated external feed has been implemented**. Integration of a trusted identity/signed channel, enrollment validation and subsequent official status events must be reviewed separately before any actual personnel are imported. The existing `PKG_ABANYERONDO` controls assignment, attendance and authoritative changes; `PKG_ABANY_PUBLIC` exposes only citizen search/home APIs. A newly imported officer can never become visible without independent duty verification and approved contact.

Phase V design, execution and screenshot instructions: [plsql/README.md](../../plsql/README.md).

## Unified academic completion contract
The approved November 16 process remains authoritative: external personnel authority; hybrid assignments; supervisor-confirmed availability; verified-only citizen search and safe fallback. See [Phase V completion contract](../../plsql/PHASE5_COMPLETION_CONTRACT.md) for the traceability and single acceptance gate. The local signed synthetic feed and authority dashboard are a simulation, not real external authority access. Live Oracle/runtime verification is recorded in the [Phase V evidence index](../../tests/phase5/README.md); owner GUI screenshots remain pending.
