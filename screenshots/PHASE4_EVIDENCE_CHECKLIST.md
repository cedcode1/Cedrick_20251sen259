# Phase IV evidence index — 8 December 2026

All PASS entries come from execution against `MON_20251SEN259_CEDRICK_AB_DB`. Text files are genuine SQL*Plus, SQL*Loader, Python or HTTP output. The owner supplied real SQL*Plus and browser captures on 8 December 2026.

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
| SQL*Plus administrator, PDB and timestamp | PASS | [identity screenshot](phase4_pdb_identity_with_time.png) |
| SQL*Plus final validation assertions | PASS | [validation screenshot](phase4_pdb_identity.png) |
| Local browser page loads | PASS | [website screenshot](phase4_website.png) |
| Selected Umunini village, zero verified contacts and 112 fallback | PASS | [no-result screenshot](phase4_noresult.png) |
| Narrow viewport form layout | CAPTURED, minor cramped header text | [phone view](phase4_phoneview.png) |

Oracle's read-only view marker is type O, ENABLED/NOT VALIDATED. All permanent **table** constraints (P/U/R/C) are ENABLED/VALIDATED. UPDATE on the view rejects with ORA-42399. An initial package compilation error appears in the plan transcript; [final compilation verification](phase4_compilation_verified_output.txt) shows the corrected valid state.

## Scope of visual evidence

The database identity and validation images are separate captures from the same local SQL*Plus environment. The no-result image shows an actual village search and official 112 fallback. The phone image shows the narrow form layout; its title/tagline need spacing polish in a later UI revision.

The automated positive-contact cases use synthetic contacts and clean them up. Their actual HTTP and Oracle results are proven by the integration transcripts; no live positive-contact screenshot is claimed. Never use real officer numbers.
