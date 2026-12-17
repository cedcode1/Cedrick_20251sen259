# ABANYERONDO

**Community Security Availability and Emergency Assistance System**

| Academic identity | Details |
|---|---|
| Student | IRAKOZE PEACE CEDRICK |
| ID and group | 20251SEN259 · Monday Group I |
| University | Adventist University of Central Africa |
| Course | INSY 8311 — Database Development with PL/SQL |
| Instructor | Eric Maniraguha |
| Oracle 21c PDB | `MON_20251SEN259_CEDRICK_AB_DB` |

## Problem and objectives

A citizen away from home may not know which local security contact covers the area. Keeping locations, staff and duty information in separate lists makes it hard to find a current contact and handle an absence.

The main objective is to demonstrate a database-backed way to find the scheduled local duty contact and an emergency fallback. The specific objectives are to

- organize Rwanda’s administrative hierarchy with stable keys and clear relationships;
- validate staff imports and protect sensitive operations with least privilege;
- schedule eligible officers across day and night periods and replace reported unavailable officers;
- let citizens search by location and let one operator manage exceptions;
- record changes and test database rules, security and performance.

This is an academic demonstration, not an official dispatch service. Personnel profiles and practice service channels are fictional. A schedule does not establish physical attendance. National enquiries is a separate published headquarters contact, not an officer’s personal number. The citizen site retains the 112 emergency fallback.

## Data and attribution

The geography is attributed by the redistributor to the National Institute of Statistics of Rwanda (NISR), *List of Villages*, 3 July 2019. The five unchanged UTF-8 JSON files total 3,071,434 bytes and contain 5 provinces, 30 districts, 416 sectors, 2,142 cells and 14,816 villages: **17,409 administrative records**. This is a historical snapshot, not a current official directory.

The [source repository](https://github.com/Derrick-MUGISHA/Rwanda-Province-District-Sector-Cell-Village---in-Rwanda) attributes the data to NISR and supplies [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) data licensing. See the [upstream data licence](https://github.com/Derrick-MUGISHA/Rwanda-Province-District-Sector-Cell-Village---in-Rwanda/blob/main/LICENSE-DATA), [dataset card](data/dataset_card.md) and [unaltered files](data/raw/provinces/). Derived staging and relational data preserve source IDs and parent links. Seven same-cell repeated-name groups contain 14 distinct records; names alone are not keys. Personnel is a separate synthetic academic dataset.

## Process and design

The [original Phase I diagram PDF](docs/business_process/Business_Process_Diagram.pdf) was drawn in draw.io. The [Phase I record](docs/business_process/README.md) contains its [published link](https://drive.google.com/file/d/1bQXBnggCYtbMAes8nU0PRnqVOEpWF-CB/view?usp=sharing). The local PDF is preserved; public access to the published link has not been confirmed. The historical process required supervisor approval and attendance confirmation. The final process uses one operator, automatic scheduling and reported availability exceptions. See the [final process explanation](docs/business_process/SINGLE_OPERATOR_PROCESS.md).

The source begins as nested JSON (UNF). In 1NF each location has one row and atomic values. In 2NF parent and child entities use their own keys. In 3NF names and attributes belong to their own entities, with foreign keys linking village → cell → sector → district → province and source snapshot. Separate operational tables hold officers, shifts, assignments, contacts and audit records. See the [normalization walkthrough](docs/design/normalization.md), [logical ERD](docs/design/phase2_logical_erd.png), [physical ERD](docs/design/erd.png), [editable ERD](docs/design/erd.drawio), [data dictionary](docs/design/data_dictionary.md) and [later extensions](docs/design/phase5_phase6_extensions.md). The historical diagrams describe their respective stages.

![Physical entity relationship diagram](docs/design/erd.png)

## Run the populated installation

Use the existing authorized Oracle PDB and private local configuration. Do not run installers or reload the roster to start the websites. Follow [web setup and startup](innovation/README.md) and [private password handling](docs/OPERATOR_PASSWORD_ROTATION.md). Keep Oracle and both Node processes running. Open http://127.0.0.1:3000 for citizens and http://127.0.0.1:3001 for the operator.

From `innovation/citizen-web` run `npm ci`, `npm run check` and `npm test`. Start `npm start` and `npm run authority` in separate terminals. Tests here are JavaScript tests and syntax checks. Read-only live checks and their assumptions are in [single-operator tests](tests/single_operator/) and [acceptance records](docs/SINGLE_OPERATOR_ACCEPTANCE.md). Do not run mutation or empty-baseline tests on the populated database.

## Separate empty installation

This sequence is for a separately authorized empty Oracle 21c environment with a verified backup and privileges. It is not a startup sequence or a clean-install PASS. DDL commits. Review each runbook before execution.

1. Follow [Phase III setup](database/setup/README.md) and its audit. Review `01_create_pdb.sql` through `06_admin_connection.sql` in order. CDB creation and ARCHIVELOG changes require a DBA and explicit maintenance authorization. Verify the target PDB and schema before continuing.
2. Prepare derived staging files with `scripts/phase4_prepare_staging.py` after reviewing its inputs and output paths. Follow [Phase IV run order](database/PHASE4_README.md). Create tables and constraints, load both staging files with SQL*Loader, clean and load parent-first, then install indexes, views and operational objects. Check loader rejects and role boundaries.
3. Follow the historical [Phase V run order](plsql/00_run_order.sql) only at its intended installation stage. Run historical acceptance only in its required isolated baseline. Complete Phase VI using [the Phase VI run order](plsql/phase6_run_order.sql), its private privilege and audit provisioning and [test instructions](tests/phase6/README.md). Some historical routines and test objects were retired later.
4. Back up and stop competing workers. As the authorized project schema run [the single-operator migration](plsql/single_operator_run_order.sql) only on the intended pre-migration baseline. Review its compilation gate. Follow [the final handoff](docs/SINGLE_OPERATOR_FINAL.md) for private provisioning, signed practice import, scheduling and acceptance. Do not apply old installers over the final schema.

### Test order

For the populated installation, connect as the project schema and confirm the PDB before running the read-only checks from the repository root in SQL*Plus.

```sql
SELECT USER, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
@tests/single_operator/03_overnight_live.sql
```

This checks the live overnight grid and may report a real gap. Use the [acceptance record](docs/SINGLE_OPERATOR_ACCEPTANCE.md) for historical results. The [Phase VI guide](tests/phase6/README.md) distinguishes owner reads from employee DML and isolated test-clock tests. The [Phase V test guide](tests/phase5/README.md) requires its historical isolated baseline. Do not run those mutation tests against the populated PDB. Run native audit status only with authorized audit privileges. Start the sites and run the JavaScript checks as described above. The migration and historical installation scripts are not routine tests.

## PL/SQL and security

Phase V introduced four procedures and four functions for personnel intake, planning, attendance, release and eligibility, coverage, contact counts and remaining shift time. The package specification defines the public contract; its body contains implementation and private validation. The intake uses an explicit cursor, BULK COLLECT and FORALL. %TYPE follows column types. Caller-controlled transactions keep related changes together. ROW_NUMBER, LAG, SUM and DENSE_RANK support analysis. The final cleanup retired the four standalone procedures, three functions and the intake package from the live schema. The eligibility function remains. Their original source and evidence remain available for academic review. See [Phase V documentation](plsql/README.md) and [analytics](plsql/analytics/).

Phase VI added calendar rules, simple and compound triggers, autonomous attempt auditing and restricted employee access. Ordinary employee changes are denied on weekdays and public holidays according to Kigali time. The employee view limits writable scope. An allowed attempt is not proof of a committed change. The isolated test principal remains locked in the final installation. See [Phase VI report](docs/phase6_report.pdf), [test guide](tests/phase6/README.md), [trace comparison](trace/README.md) and [final acceptance](docs/SINGLE_OPERATOR_ACCEPTANCE.md).

## Final innovation and pipeline

Two local Oracle-connected websites use Node.js, Express, Handlebars and node-oracledb. The citizen searches locations; one operator manages staff files, duty hours and reported unavailability. The worker targets two distinct eligible officers per cell and shift when staffing and fresh source data permit. Periods run 06:00–18:00 and 18:00–06:00 Kigali time. Reports exclude an officer from fresh searches, trigger replacement processing and can be restored after a credible return. Restoring a report does not override official eligibility or revive an ended assignment.

The Phase 0 proposal selected Express and Handlebars, which the final implementation retains. The initial proposal’s 451-record dataset was replaced during Phase II by the larger 2019 hierarchy described above.

The eight stages are source, quality and design, database, clean and load, business logic, rules and audit, innovation, and results. The [pipeline worksheet](docs/pipeline/README.md) maps them to the implementation. The [uploaded eight-stage pipeline image](docs/pipeline/data_pipeline.png) is an explicitly AI-assisted study reference. The lecturer requires a personally drawn replacement for assessment.

## Results, limitations and learning

The [acceptance record](docs/SINGLE_OPERATOR_ACCEPTANCE.md) reports 25,958 synthetic officers, 2,142 duty locations, the overnight scheduling checks, replacement, audit and regression results. Coverage is time-dependent and may fall when sources expire or no eligible officer remains. Scheduled duty is not physical presence. The [evidence index](screenshots/README.md) preserves historical captures; some depict earlier workflows. A separate clean installation and full backup restoration were not verified. Credential rotation does not remove past Git history.

Challenges included repeated place names, overnight boundaries, safe renewal and keeping availability separate from official status. Stable IDs, explicit shift boundaries and durable reports address these issues. Future production work would require an authorized live personnel feed, official service channels, individual identity controls, independent security review and operational ownership.

## References

- National Institute of Statistics of Rwanda. (2019). *List of villages* [Dataset, as attributed by the redistributor]. [Rwanda administrative hierarchy](https://github.com/Derrick-MUGISHA/Rwanda-Province-District-Sector-Cell-Village---in-Rwanda).
- Oracle. (n.d.). *Oracle Database 21c documentation*. https://docs.oracle.com/en/database/oracle/oracle-database/21/
- Node.js. (n.d.). *Node.js documentation*. https://nodejs.org/docs/
- Express. (n.d.). *Express documentation*. https://expressjs.com/
- Handlebars. (n.d.). *Handlebars documentation*. https://handlebarsjs.com/

## Repository guide — academic submission

| Phase / purpose | Where to look |
|---|---|
| 0 — Research and proposal | [Research log](docs/research/research_log.md) · [Original proposal and presentation](docs/proposal/) |
| I — Business process | [Original diagram and final process](docs/business_process/) |
| II — Data and design | [Dataset card](data/dataset_card.md) · [Raw source](data/raw/) · [Design documents](docs/design/) |
| III — Oracle setup | [Database setup](database/setup/) |
| IV — Clean, load and validate | [Phase IV runbook](database/PHASE4_README.md) |
| V — PL/SQL | [Procedures, functions, packages and analytics](plsql/README.md) · [Tests](tests/phase5/) |
| VI — Security and auditing | [Final report](docs/phase6_report.pdf) · [Audit queries](queries/) · [Trace evidence](trace/) · [Tests](tests/phase6/) |
| VII — Innovation and defence | [Web innovation](innovation/) · [Website captures](innovation/screenshots/) · [Pipeline](docs/pipeline/) · [Presentation](docs/presentation/MondayGroupI_20251SEN259_Cedrick_ABANYERONDO_presentation.pptx) |
| Database verification | [Genuine Oracle screenshots and execution evidence](screenshots/) · [Final acceptance](docs/SINGLE_OPERATOR_ACCEPTANCE.md) |

Supporting folders `demo-data/` and `scripts/` are retained because the application, staging, tests and CI rely on their original paths. The registered repository name and URL are unchanged.

## Academic handover

Open the [selected nine-slide PowerPoint](docs/presentation/MondayGroupI_20251SEN259_Cedrick_ABANYERONDO_presentation.pptx), [Phase VII checklist](docs/presentation/PHASE7_CHECKLIST.md) and [live defence runbook](docs/presentation/LIVE_DEFENCE.md). The uploaded PowerPoint is preserved byte-for-byte; it omits the conclusion and retains the original /10 labels. The pipeline image is an AI-assisted reference, not evidence of a personally drawn diagram. The owner must complete the assessed drawing, review the presentation, verify current screenshots and conduct the live defence. No lecturer submission is claimed. Older rehearsal copies and internal preparation notes remain available in Git history.
