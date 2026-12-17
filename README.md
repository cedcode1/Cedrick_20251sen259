> **Final owner-approved direction (16 December 2026):** the single-operator scheduled-duty implementation is on this branch. Read [final delivery instructions](docs/SINGLE_OPERATOR_FINAL.md) and [current scope](docs/requirements/project_scope.md). Older attendance-based reports below are historical evidence, not the final operating policy. Live verification of the revised workflow is pending.

# ABANYERONDO: Community Security Availability and Emergency Assistance System

**Student:** IRAKOZE PEACE CEDRICK  
**Student ID:** 20251SEN259  
**Course:** INSY 8311 - Database Development with PL/SQL  
**Instructor:** Eric Maniraguha  
**Academic year:** 2026/2027, Semester I  
**Phase status:** Phase V controlled technical acceptance PASS on 14 December 2026; code frozen for owner screenshots. See the Phase V evidence index below.
**Web stack:** Node.js, Express, Handlebars; Oracle Database + PL/SQL.

## Problem
Community members may not know which approved local security duty contact to reach during danger, particularly when they are outside their saved home area. A schedule alone is not proof of availability. Irondo is a community-led security arrangement supported through local structures (Rwanda National Police, 2025). We propose a directory of **verified, currently eligible, checked-in duty contacts** with a public search by saved or selected area; the app must never replace formal emergency services.

## Proposed solution
An Oracle/PL/SQL platform receives simulated upstream personnel events (hire, transfer, suspension, dismissal) and synchronizes eligibility and assignments without itself recruiting, dismissing, paying or transferring personnel. Authorized shift confirmation establishes operational availability. A Node.js/Express backend calls Oracle PL/SQL for approved duty contacts and Handlebars renders citizen-facing location search pages. A citizen can search another location without overwriting a saved home area. A home location stays saved when searching another area. All personnel/contact and event test fixtures are **synthetic**.

## Objectives
1. Load and normalize real Rwanda geographic records and maintain source lineage.
2. Validate, deduplicate, version and audit externally supplied personnel events.
3. Enforce duty eligibility and contact visibility based on assignment, check-in, freshness and status.
4. Enable citizen saved-location and alternative-location search via a live Oracle-connected UI.

## Real dataset and limitations
- **Actual packaged dataset:** https://github.com/open-admin-data/rwanda-administrative-divisions - Open Admin Data Rwanda country repository, CC BY 4.0 as indicated in its source files; 451 validated rows = 5 province-level, 30 district, 416 sector records. The exact source files are `data/all-province.json`, `data/all-district.json`, `data/all-sector.json`. See `data/README.md` for provenance and reproducible SQL loading.
- World Bank Rwanda boundaries/villages (https://datacatalog.worldbank.org/search/dataset/0041453/rwanda-admin-boundaries-and-villages) are contextual source only; **not downloaded** into this submission. It is historical (2012). The NISR 2022 geographic service requires further license review.
- Geographic `geo.lat`/`geo.lon` values may be approximate or contain errors; **not suitable for live dispatch routing** without validation.
- No actual Irondo officer, duty, phone, emergency call or compensation records were obtained. Such demonstration records will be expressly synthetic.

## Planned normalized tables (Phase II draft)
`SOURCE_IMPORT`, `PROVINCE`, `DISTRICT`, `SECTOR`, `OFFICER_REFERENCE`, `PERSONNEL_EVENT`, `OFFICER_ASSIGNMENT`, `DUTY_SHIFT`, `DUTY_CHECKIN`, `DUTY_CONTACT`, `CITIZEN_LOCATION_PREF`, `CONTACT_LOOKUP_AUDIT`, `SYNC_AUDIT`.

## Planned PL/SQL
`PKG_SYNC.apply_event` (idempotency, event ordering, status transitions), `PKG_AVAILABILITY.find_contacts` and `is_available`, audit triggers and restrictions that block duplicate effective events, expired duty status and unauthorized contact disclosure. Exceptions and cursors for validation and area-based reporting.

## Innovation
**Node.js + Express backend with Handlebars frontend**, using `node-oracledb` to invoke Oracle PL/SQL packages (planned integration). Demo: a simulated transfer or suspension changes the real query results without any UI hardcoded answers.

## Repository layout
`docs/research/`, `docs/proposal/`, `docs/presentation/`, `docs/requirements/`, `data/`, `database/`, `innovation/`, `submission/`.

## Important boundaries
This is an academic proof of concept, **not an official Rwandan emergency hotline**. In a real emergency, use official emergency services (112 per https://www.gov.rw/emergency). No real officers' personal details are published.

## Submission status
Group I topic registration is complete (number 22, row 25), automatic check OK, and lecturer status **Approved** as verified on 12 November 2026. Project repository: https://github.com/cedcode1/Cedrick_20251sen259. Lecturer email submission is not yet verified. See `submission/STATUS.md` for remaining steps.

## References
The complete APA research log and source URLs are in `docs/research/research_log.md`.

## Phase II – Data Sourcing, Normalization and Logical Design

This phase uses five **unchanged raw JSON files** from the NISR-derived 2019 Rwanda administrative hierarchy (CC BY 4.0). The files contain **17,409** real administrative objects: 5 provinces, 30 districts, 416 sectors, 2,142 cells, and 14,816 villages. The six-table 3NF logical design is grounded in these source fields only; officer/duty records remain separate future application data.

- [Unmodified raw files and source notes](data/raw/README.md)
- [Dataset card: provenance, license, counts and quality findings](data/dataset_card.md)
- [UNF → 1NF → 2NF → 3NF examples and every field mapping](docs/design/normalization.md)
- [Original logical ERD (PNG)](docs/design/phase2_logical_erd.png) · [original source (DOT)](docs/design/phase2_logical_erd.dot)
- [Logical data dictionary (PK, FK, uniqueness and optionality)](docs/design/data_dictionary.md)
- [Five-minute demonstration guide](docs/design/README.md)

The dataset has seven repeated village-name groups within the same cell; **no raw file was modified or deduplicated**. Its 2019 source date is a limitation for current real-world operations.

## Phase III – Database (PDB) Creation

**Status: Phase III database setup, required evidence and GitHub submission verified on 8 December 2026.** Private local Oracle Enterprise Edition 21.3, CDB `ORCL`, PDB `mon_20251sen259_cedrick_ab_db`, administrator `cedrick_admin`, HTTPS port 5559. The owner confirmed the CEDRICK naming; `ab` keeps the PDB name within 30 characters.

Oracle confirmed READ WRITE mode, saved OPEN state, actual administrator login and PDB DBA role, all requested permanent/temporary file settings, defaults and unlimited quotas. With explicit owner approval, ARCHIVELOG was enabled and a real CDB restart confirmed automatic PDB reopening. Earlier project phases were preserved.

- [Verified setup, script usage and configuration](database/setup/README.md)
- [Requirement-by-requirement audit and limitations](database/setup/PHASE3_AUDIT.md)
- [Genuine screenshots and query-output index](screenshots/README.md)
- [Full Oracle verification output](screenshots/phase3_verification_output.txt)
- [EM Express login evidence](screenshots/06_em_express.png)

**Lecturer PDF reviewed:** the naming, configuration and GUI requirements are supported by actual evidence, including the EM Express tablespaces page. The replacement archive screenshot includes PDB identity as page 2 requires. Publication to main was explicitly approved and verified: [evidence commit](https://github.com/cedcode1/Cedrick_20251sen259/commit/ede974ccb81689474cea345cf90bd76c99e6c864). All Phase III audit items PASS. The new read-only archive check includes both PDB identity and CDB archive mode. No password is stored in the prepared scripts or evidence.

## Phase IV – Tables, Data Loading and Validation

**Status: live Oracle and local HTTP integration passed; remaining citizen-side browser evidence is pending.** This phase extends Rwanda location normalization into **20 permanent tables**: seven geography/provenance/review tables plus thirteen operational tables for external personnel, hybrid duties, attendance, approved duty contacts, and citizen location search. The original raw JSON is preserved without edits. The source contains 17,409 real location objects; seven same-cell repeated-name groups have distinct IDs and are flagged, not deleted.

- [Phase IV execution order and honest verification checklist](database/PHASE4_README.md)
- [Oracle table/constraint/index/view DDL](database/ddl/)
- [All-text SQL*Loader staging, cleaning and parent-first load](database/dml/)
- [PK/FK/NN/UQ/CK, CASCADE/SET NULL/NO ACTION and validation tests](database/tests/)
- [Join, GROUP BY, subquery and view examples](queries/phase4_queries.sql)
- [Expanded physical data dictionary and FK decisions](docs/design/data_dictionary.md)
- [Phase IV physical ERD](docs/design/erd.png) · [editable diagrams.net source](docs/design/erd.drawio)
- [Owner's real screenshot checklist](screenshots/PHASE4_EVIDENCE_CHECKLIST.md)

### Critical citizen-facing coverage (Phase IV correction)

The database is not complete unless citizens can locate *verified on-duty* approved contacts for selected village/cell/sector/district, while authorities separately handle automatic scheduling, manual emergency reassignment and attendance checks. The initial seven-table geography-only Phase IV draft did not meet that purpose; it has now been expanded with 13 operational tables and an Oracle citizen lookup package.

- [Permanent citizen-first project rules](docs/requirements/project_scope.md#permanent-non-negotiable-citizen-first-end-to-end-coverage)
- [Updated complete 20-table physical ERD](docs/design/erd.png) · [editable draw.io](docs/design/erd.drawio)
- [All operational table definitions, checks, and indexes](database/ddl/)
- [Verified-duty public contact view](database/ddl/08_operational_views.sql) and [hybrid scheduling / search API](database/ddl/09_operational_api.sql)
- [Synthetic self-rollback citizen-search and authority acceptance tests](database/tests/11_citizen_flow_tests.sql)
- [Complete Phase IV execution order and Oracle verification status](database/PHASE4_README.md)

**Live PDB tests passed for Phase IV.** The Node.js/Express/Handlebars citizen app connected through restricted ABANY_WEB and passed actual HTTP/Oracle tests, including verified positive synthetic results, saved home, fallback and cleanup. Homepage, 112 fallback, proposed-hidden, positive synthetic-contact and post-cleanup zero-result screenshots exist; saved-home and post-fix mobile evidence remains owner pending. It does not hardcode available officers.

- [Citizen web app: Node/Express/Handlebars + Oracle](innovation/citizen-web/) · [restricted web database user](database/ddl/10_web_app_role.sql) · [static web CI](.github/workflows/verify-citizen-web.yml)

**Public authorization boundary:** The citizen Express app accesses `PKG_ABANY_PUBLIC` only through a restricted `ABANY_WEB` database user; the internal supervisor/event methods in `PKG_ABANYERONDO` are not granted to the web account. [Facade SQL](database/ddl/11_public_citizen_api.sql) · [permission test](database/tests/12_public_role_test.sql).

## Phase V – PL/SQL Development and controlled acceptance

**Technical acceptance PASS on 14 December 2026. Controlled corrections C01–C09 are verified and code is frozen for owner screenshots.** The [correction matrix](tests/phase5/CONTROLLED_CORRECTIONS.md) records the baseline `593ae7e`, defect reproductions, passing Oracle and JavaScript regressions, connected HTTP recovery and final cleanup. The 16 Phase V SQL screenshots were accepted; the historical browser capture set is not tracked on main. This phase builds on the verified Phase IV schema and citizen-search logic.

- [Phase V design answers, all eight questions, exact run order](plsql/README.md)
- [Simulated external officer intake package with private validation, cursor, BULK COLLECT and FORALL](plsql/packages/01_pkg_p5_personnel_intake.sql)
- [Four project-specific functions](plsql/functions/) · [Four business procedures](plsql/procedures/)
- [Additional personnel-event source integrity trigger](plsql/triggers/)
- [Four business window-function analyses](plsql/analytics/)
- [Normal/edge/invalid/rollback/caller-COMMIT/permission tests](tests/phase5/)
- [Google Antigravity local Oracle handoff](plsql/PHASE5_AGENT_HANDOFF.md)

**Authority → citizen acceptance remains mandatory:** simulated personnel import does not itself make an officer discoverable. Only an eligible officer on an approved, current, supervisor-checked-in assignment with an approved public post contact appears through `VW_VERIFIED_DUTY_CONTACTS`. `ABANY_WEB` must never execute personnel-import or supervisor packages. Real personnel source integration remains a separate future authenticated adapter.

### Phase V operational review extension
See [versioned synthetic roster replacement and duty recovery](plsql/OPERATIONAL_HARDENING.md) and the [current completion contract](plsql/PHASE5_COMPLETION_CONTRACT.md) for the additive workflow extension. Historical Oracle and HTTP results are indexed in [the evidence record](tests/phase5/README.md).

### Unified Phase V academic workflow (review branch)
The original design is mapped to a synthetic authority lifecycle with a signed external feed simulator, document ledger and event inbox, explicit shift targets, recovery worker, local authority website and restricted citizen website. The actual HTTP run verified suspension at its effective boundary with the worker stopped, nonempty recovery on restart and independently confirmed replacement. See [completion contract](plsql/PHASE5_COMPLETION_CONTRACT.md), [execution evidence](tests/phase5/README.md) and the [consolidated owner screenshot guide](tests/phase5/OWNER_SCREENSHOT_GUIDE.md). Historical Phase IV evidence is preserved.


## Phase VI — final advanced programming and auditing
Source delivery branch: phase6-final-delivery. Phase VI adds HOLIDAYS, the employee calendar guard, simple/compound triggers and durable policy audit, with isolated employee date tests and SQL Trace/TKPROF scripts. It also supports a single national practice JSON upload via the existing authority form. See [local final acceptance](tests/phase6/README.md), [report draft](docs/phase6_report_draft.md), and [Codex handoff](plsql/PHASE6_FINAL_HANDOFF.md). The historical Oracle acceptance and both TKPROF reports are available. See [Phase VI report](docs/phase6_report.pdf) and [evidence checklist](docs/phase6_evidence_checklist.md) for read-only verification and remaining screenshots and personal feedback.
