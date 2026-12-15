# ABANYERONDO — Community Security Availability and Emergency Assistance System

**Student:** IRAKOZE PEACE CEDRICK • **ID:** 20251SEN259 • **Group:** Monday Group I  
**Course:** INSY 8311 — Database Development with PL/SQL • **Instructor:** Eric Maniraguha  
**University:** Adventist University of Central Africa • 2026–2027 Semester I  
**Oracle:** 21c Enterprise Edition 21.3 • **PDB:** `MON_20251SEN259_CEDRICK_AB_DB` • **Owner:** `CEDRICK_ADMIN`  
**Repository:** https://github.com/cedcode1/Cedrick_20251sen259

## 1. Problem and objectives
A citizen may not know which approved local security duty contact is actually available, especially away from home. A planned duty is not proof that an officer is present. The main objective is an Oracle-backed, location-aware directory of verified duty contacts, supporting authority planning and independent attendance confirmation.

Specific objectives:
- Load and normalize real Rwandan administrative geography with source lineage.
- Receive simulated authoritative personnel snapshots and changes; preserve ordering, audit history and eligibility.
- Propose duty assignments without overlap, allow authorized supervisor decisions, and hide invalid or unconfirmed contacts.
- Provide anonymous location search, explicit home saving, and official emergency fallback.
- Demonstrate PL/SQL business logic, role separation, auditing and live Oracle interaction.

Academic prototype only: no real officer names or telephone numbers, no government integration or live dispatch. In an emergency, use official services (112).

## 2. Data source and quality
The actual loaded dataset is the NISR-attributed July 2019 administrative hierarchy redistributed by [rwanda-admin](https://github.com/Derrick-MUGISHA/Rwanda-Province-District-Sector-Cell-Village---in-Rwanda), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Five unchanged UTF-8 JSON files in [data/raw/provinces](data/raw/provinces/) total 3,071,434 bytes and 17,409 administrative objects.

| Level | Records |
|---|---:|
| Province | 5 |
| District | 30 |
| Sector | 416 |
| Cell | 2,142 |
| Village | 14,816 |
| Total | 17,409 |

[Dataset card](data/dataset_card.md) records zero duplicate IDs and missing parent links, seven repeated same-cell village-name groups (14 distinct records), 44 uppercase sector names and the uninterpreted source field `nep`. The older Phase 0 451-record dataset is retained separately; its IDs are not assumed compatible. Personnel and duty fixtures are synthetic; the national practice file contains 25,958 generated officers, at least 12 per cell, with every village represented. That file is not evidence of actual staff or public contact availability.

## 3. Business process (Phase I)
Modeling tool: draw.io. [Published swimlane diagram](https://drive.google.com/file/d/1bQXBnggCYtbMAes8nU0PRnqVOEpWF-CB/view?usp=sharing) • [repository PDF](docs/Business_process/Business_Process_Diagram.pdf) • [explanation](docs/Business_process/Business_Process_Explanation.pdf).

A citizen selects a location → Oracle checks eligibility, assignment, attendance, contact approval and freshness → returns verified contact(s), or 112 fallback. Supporting flow: external personnel records → authority creates duty plans → supervisor approves and confirms presence → verified visibility; release or authoritative status change invalidates the duty and permits a replacement proposal. A replacement is never automatically confirmed.

## 4. Database design (Phases II–IV)
[Normalization UNF → 3NF](docs/design/normalization.md) • [original Phase II ERD](docs/design/phase2_logical_erd.png) • [Phase IV physical ERD](docs/design/erd.png) • [data dictionary](docs/design/data_dictionary.md) • [later extension dictionary](docs/design/phase5_phase6_extensions.md).

![Phase IV core ERD — later extensions documented separately](docs/design/erd.png)

The Phase IV core has 20 permanent tables and 26 original foreign keys. Geographic data stores IDs and parent keys rather than copying parent names. Operational groups cover personnel source and officer references, events, posts/coverage, shifts, assignments, attendance, approved contacts and citizen search audit. Phase V adds five durable extension tables and one transaction-local result table. Phase VI source adds two durable tables (HOLIDAYS and P6_DML_AUDIT); runtime confirmation is pending until the local evidence run. Two text staging tables are load infrastructure, not normalized business tables.

## 5. How to run — use the correct path for your environment
**Existing owner's PDB:** do not recreate it, change ARCHIVELOG, rerun one-time DDL, or erase existing records. Use a recoverable backup, verify user/PDB, and apply only the documented pending migration. All secrets are local and ignored.

| Order | Phase | Authoritative commands / instructions |
|---|---|---|
| 1 | III — fresh authorized setup only | [database/setup/README.md](database/setup/README.md): 01_create_pdb, 02_create_user, 03_tablespaces, 04_archive_log (read-only check), 05_verify, 06_admin_connection. Execute as indicated, never blindly recreate. |
| 2 | IV — fresh schema only | [database/PHASE4_README.md](database/PHASE4_README.md): prepare staging, create geography tables/constraints, create staging, SQL*Loader, clean, parent-first load, indexes/views, operational tables/constraints/indexes/views/API, public facade/grants, tests. |
| 3 | V — additive upgrade | [plsql/README.md](plsql/README.md), `@plsql/00_run_order.sql`, provision authority accounts once using `plsql/upgrade/18_authority_accounts.sql`; [tests 01–17 and HTTP/concurrency order](tests/phase5/README.md). |
| 4 | VI — pending local execution | [tests/phase6/README.md](tests/phase6/README.md): `@plsql/phase6_run_order.sql`, provision employee/test accounts once, native audit policy, real security tests, SQL Trace/TKPROF. |
| 5 | VII — launch and defend | [innovation/README.md](innovation/README.md), [final defence runbook](docs/presentation/LIVE_DEFENCE.md). |

From the repository root, connect privately and verify identity:
```sql
SELECT USER, SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, SYSTIMESTAMP FROM dual;
```
For the local websites, use two terminals in `innovation/citizen-web`:
```cmd
npm ci
npm run check
npm test
npm start
```
In the other terminal run `npm run authority`. Citizen: http://127.0.0.1:3000. Authority: http://127.0.0.1:3001. Existing ignored `.env` and `.env.authority` files must contain valid local credentials; see innovation setup below. Complete empty-baseline tests and controlled owner demonstrations before permanently loading national practice data.

## 6. PL/SQL, triggers and security
Phase V: four standalone procedures (enroll one, prepare plan, confirm attendance, release duty), four functions (officer eligibility, post coverage, village contact count, shift minutes left), `PKG_P5_PERSONNEL_INTAKE` (private validation, explicit cursor, BULK COLLECT, FORALL), and four window analyses (ROW_NUMBER, LAG, SUM OVER, DENSE_RANK). `PKG_P5_ROSTER` and `PKG_P5_WORKFLOW` implement versioned synthetic snapshots, events, shift targets and recovery; `PKG_ABANY_PUBLIC` exposes citizen-only actions. Stored operations use caller-controlled transactions; savepoints protect failures.

Phase VI: [calendar/audit source](plsql/triggers/), [audit queries](queries/), [trace scripts](trace/), [report draft](docs/phase6_report_draft.md). Employee DML is denied on Monday–Friday or a stored holiday; the rule uses Kigali local date. Simple triggers record policy decisions; PATROL_POST has a compound trigger with statement-scoped affected-row count. Autonomous audit preserves denied attempts after rollback. ALLOWED indicates policy permission, not a successful parent transaction commit. Native audit is prepared for privilege failures before trigger entry.

Access control: `ABANY_WEB` has public facade and geography access; authority admin/supervisor have distinct package-only roles. Ordinary employee and isolated test account have narrow draft-post permissions. The privileged authority roles and citizen service are not ordinary employee DML principals under the documented academic interpretation; confirm that interpretation for grading. Bound variables, identifier allowlists, CSRF, source HMAC verification and local-only authority access protect the interface. The exact pinned national synthetic fixture is separately validated; arbitrary unsigned external files remain rejected.

## 7. Innovation (user interface)
The original Phase 0 user-interface concept is implemented using Node.js, Express, Handlebars and node-oracledb. The local authority console imports staff, prepares duties and records supervisor decisions; the public citizen portal searches saved or selected geography. Oracle enforces business decisions. [Innovation setup and versions](innovation/README.md) • [existing genuine screenshot index](innovation/screenshots/README.md).

## 8. Data pipeline, challenges and future work
[Owner pipeline drawing guide](docs/pipeline/README.md): source → quality/design → PDB → cleaning/loading → PL/SQL → security/audit → Oracle-connected websites → verified results. The final `docs/pipeline/data_pipeline.png` must be drawn and exported by the student and included on slide 9.

Documented challenges: 7 repeated village-name groups retained by distinct IDs; 2019 data age; different Phase 0/II identifiers; real approval versus actual attendance; stale source and future-effective changes; rollback-safe recovery; capped imports and one-file practice dataset. The committed Phase V evidence shows the corrections and connected outage/recovery test. Phase VI runtime, performance and national-scale verification still require local evidence at this documentation baseline.

Future work (not part of the final implementation): current officially licensed geographic crosswalk, actual authorized upstream protocol, production identity and operational security, measured national performance and capacity, and approved real duty/freshness policies. Do not add these features to the academic release.

## 9. Status and evidence
| Phase | Status at documentation baseline c5ec254 |
|---|---|
| 0–III | Existing research, proposal, modeling, design and real PDB setup preserved |
| IV | Historical live Oracle/HTTP acceptance evidence |
| V | 14 Dec 2026 controlled acceptance recorded; 16 SQL images accepted; latest UI browser captures pending |
| VI | Source implemented, CI source and JS checks passed; local compilation/tests and TKPROF/report PDF pending |
| VII | Documentation prepared; student pipeline drawing, final presentation, final screenshots, live defence and submission pending |

[Phase III evidence](screenshots/README.md) • [Phase IV evidence](screenshots/PHASE4_EVIDENCE_CHECKLIST.md) • [Phase V acceptance](tests/phase5/README.md) • [Phase VI acceptance](tests/phase6/README.md) • [Phase VII checklist](docs/presentation/PHASE7_CHECKLIST.md). Historical PASS results are not a substitute for re-execution after an upgrade. Update this table from actual local evidence before submission.

## 10. References (APA style)
National Institute of Statistics of Rwanda. (2019, July 3). *List of villages* [Dataset, as attributed by redistributor]. https://github.com/Derrick-MUGISHA/Rwanda-Province-District-Sector-Cell-Village---in-Rwanda

Open Admin Data. (n.d.). *Rwanda administrative divisions* [Dataset]. GitHub. https://github.com/open-admin-data/rwanda-administrative-divisions

Rwanda National Police. (2025, May 27). *The guardians of their own community: Rwanda's community-led approach to public safety*. https://police.gov.rw/rw/amakuru/amakuru-ya-polisi/news-detail/news/the-guardians-of-their-own-community-rwandas-community-led-approach-to-public-safety/

Government of Rwanda. (n.d.). *Emergency numbers*. https://www.gov.rw/emergency

Oracle. (n.d.). *Coding PL/SQL subprograms and packages* (Oracle Database 19c). https://docs.oracle.com/en/database/oracle/oracle-database/19/adfns/coding-subprograms-and-packages.html

See the [research log](docs/research/research_log.md) for source-review limitations and additional references; the two identified research abstracts are not represented as fully read papers. The Phase VI report records the legal/calendar source and actual measured trace evidence when available.
