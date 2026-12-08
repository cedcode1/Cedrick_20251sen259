# Phase IV evidence index — 8 December 2026

All PASS entries come from execution against `MON_20251SEN259_CEDRICK_AB_DB`. Text files are genuine SQL*Plus, SQL*Loader, Python or HTTP output. Browser GUI capture was interrupted; GUI screenshots remain **MANUAL_OWNER_PENDING**.

| Requirement | Result | Evidence |
| --- | --- | --- |
| Five unchanged JSON hashes; 17,409 units | PASS | [source profile](phase4_source_profile_output.txt) |
| SQL*Loader: 5 source and 17,409 unit rows; zero rejects | PASS | [sources](phase4_sqlldr_sources.log), [units](phase4_sqlldr_units.log) |
| Cleaning and seven distinct-ID duplicate-name groups | PASS | [cleaning](phase4_cleaning_output.txt) |
| Parent-first load and 14 review flags | PASS | [load](phase4_load_output.txt), [validation](phase4_validation_output.txt) |
| 20 permanent tables, 2 staging, 26 FKs, 53 indexes, 6 views, 2 valid packages | PASS | [validation](phase4_validation_output.txt), [live metadata](phase4_schema_metadata_output.txt) |
| PK, FK, NOT NULL, UNIQUE, CHECK, DEFAULT, read-only view rejection | PASS | [constraint tests](phase4_constraint_tests_output.txt) |
| CASCADE, SET NULL, NO ACTION and rollback | PASS | [delete tests](phase4_delete_rules_output.txt) |
| Real before/after access plans | PASS | [plans](phase4_schema_and_plans_output.txt) |
| Join, group, subquery and views | PASS | [queries](phase4_query_results.txt) |
| Citizen and authority workflow, expiry, replacement, suspension and audit | PASS | [flow](phase4_citizen_flow_output.txt) |
| Restricted ABANY_WEB grants and actual denied/allowed login | PASS | [grants](phase4_public_grants_output.txt), [login](phase4_public_login_output.txt) |
| Local HTTP and Oracle integration, saved home, 112 fallback, cleanup | PASS | [integration](phase4_web_integration_output.txt) |
| Browser GUI, narrow viewport, SQL window screenshots | MANUAL_OWNER_PENDING | Steps below |

Oracle's read-only view marker is type O, ENABLED/NOT VALIDATED. All permanent **table** constraints (P/U/R/C) are ENABLED/VALIDATED. UPDATE on the view rejects with ORA-42399. An initial package compilation error appears in the plan transcript; [final compilation verification](phase4_compilation_verified_output.txt) shows the corrected valid state.

## Owner capture steps

1. In SQL Developer or SQL*Plus, connect as CEDRICK_ADMIN to the target PDB. Run `SELECT USER, SYS_CONTEXT('USERENV','CON_NAME') AS PDB, SYSTIMESTAMP FROM dual;` and `@database/tests/10_validation.sql`. Screenshot the real identity, date/time and assertions.
2. Start the citizen app with its private `.env` using `npm start`. Open `http://127.0.0.1:3000`. Capture location selection and the honest empty-result 112 fallback. Capture a narrow viewport too.
3. The automated positive cases use synthetic contacts and clean them up. Their positive results are proven by the transcripts. A positive browser screenshot needs a separately authorized, clearly synthetic fixture and controlled cleanup. Never use real officer numbers.

Do not mark a manual screenshot PASS until the actual image exists and is reviewed.
