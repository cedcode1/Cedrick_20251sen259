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
| Narrow viewport before the header correction | VERIFIED_MANUAL_OWNER, defect observed | [prior phone view](phase4_phoneview.png) |

Oracle's read-only view marker is type O, ENABLED/NOT VALIDATED. All permanent **table** constraints (P/U/R/C) are ENABLED/VALIDATED. UPDATE on the view rejects with ORA-42399. An initial package compilation error appears in the plan transcript; [final compilation verification](phase4_compilation_verified_output.txt) shows the corrected valid state.

## Scope of visual evidence

The database identity and validation images are separate captures from the same local SQL*Plus environment. The no-result image shows an actual village search and official 112 fallback. The prior phone image exposed cramped header text; CSS has been corrected, and the new narrow-viewport owner capture confirms the brand, tagline, and form fit.

The positive-contact demonstration used a synthetic contact and cleaned it up. Its actual HTTP and Oracle results are proven by the integration transcript, and the owner supplied a browser screenshot of the synthetic contact. Never use real officer numbers.

## Citizen-side evidence matrix

Statuses are `VERIFIED_AUTOMATED`, `VERIFIED_MANUAL_OWNER`, `MANUAL_OWNER_PENDING`, `FAIL`, or `BLOCKED`. An automated PASS does not substitute for a requested owner screenshot.

| Journey | Automated evidence | Owner browser evidence | Status |
| --- | --- | --- | --- |
| Homepage, academic identity, no login | [HTTP integration](phase4_web_integration_output.txt) | [existing homepage](phase4_website.png) | VERIFIED_MANUAL_OWNER |
| Real province → district → sector → cell → village options | [HTTP integration](phase4_web_integration_output.txt) | [Complete selected chain](phase4_client_02_location_selection.png) | VERIFIED_MANUAL_OWNER |
| District, sector, cell and village positive searches | [HTTP integration](phase4_web_integration_output.txt) | Synthetic positive result not yet pictured | MANUAL_OWNER_PENDING |
| Proposed assignment hidden | [staged demo transcript](phase4_manual_demo_output.txt) | [Gihanga proposed result](phase4_client_proposed_hidden.png) | VERIFIED_MANUAL_OWNER |
| Approved without attendance and attended without publication remain hidden | [staged demo transcript](phase4_manual_demo_output.txt) | Two staged browser results not yet pictured | MANUAL_OWNER_PENDING |
| Explicit saved home | [HTTP integration](phase4_web_integration_output.txt) | [Gihanga saved-home banner](phase4_client_04_saved_home.png) | VERIFIED_MANUAL_OWNER |
| Alternate location search | [HTTP integration](phase4_web_integration_output.txt) | [Gasharu cell search result](phase4_client_05_other_location.png) | VERIFIED_MANUAL_OWNER |
| Saved-home search and confirmation that alternate search preserves home | [HTTP integration](phase4_web_integration_output.txt) | Search result exists, but the screenshot does not show the saved-home banner before and after the alternate search | MANUAL_OWNER_PENDING |
| Selected village with zero verified contacts and 112 | [HTTP integration](phase4_web_integration_output.txt) | [Umunini result](phase4_noresult.png) | VERIFIED_MANUAL_OWNER |
| Approved synthetic contact visible | [staged demo transcript](phase4_manual_demo_output.txt) | [real Gihanga positive result](phase4_client_06_verified_contact.png) | VERIFIED_MANUAL_OWNER |
| Same synthetic contact disappears after demo cleanup | [staged demo transcript](phase4_manual_demo_output.txt) | [fresh Gihanga zero result](phase4_client_07_contact_revoked.png) | VERIFIED_MANUAL_OWNER |
| Restricted public Oracle API; denial of internal privileges | [login test](phase4_public_login_output.txt) | No browser credential screenshot required | VERIFIED_AUTOMATED |
| Narrow viewport after CSS header correction | Seven JS tests pass | [corrected mobile view](phase4_client_08_mobile.png); [prior defect](phase4_phoneview.png) | VERIFIED_MANUAL_OWNER |
| Sanitized errors, CSRF, invalid IDs, no stale availability | [HTTP integration](phase4_web_integration_output.txt); invalid-form stale-result defect fixed and seven unit tests pass | Error-page visual check pending | MANUAL_OWNER_PENDING |
| Synthetic cleanup; original geography unchanged | [staged demo transcript](phase4_manual_demo_output.txt) | SQL transcript is sufficient | VERIFIED_AUTOMATED |

## Remaining owner evidence

Start the app locally with `cd /d "C:\cedcode\Abanyerondo project\innovation\citizen-web"` then `npm start`; open `http://127.0.0.1:3000`. Use one browser session throughout saved-home tests. Do not add PDB labels to images; pair browser images with the timestamped Oracle/HTTP transcript. Keep `.env` and passwords out of screenshots.

1. **Confirm saved-home persistence:** `phase4_client_04_saved_home.png` proves Gihanga is saved, and `phase4_client_05_other_location.png` proves an alternate Gasharu search. The latter is scrolled such that the saved-home banner is not visible. For complete visual proof, capture the alternate result together with the saved-home banner, or capture the result and then return to `/` to show that Gihanga remains saved.
2. **`phase4_client_03_no_contact.png`** is already covered by [the Umunini screenshot](phase4_noresult.png); do not duplicate it.

The owner explicitly approved and ran the staged synthetic-contact demonstration. The fixture was cleaned up, and original geography counts were verified unchanged. Its transcript and available owner screenshots are linked in the matrix above.

3. **Approved without attendance and attended without publication:** The staged Oracle transcript proves both hidden states, but the two requested browser images are absent. The temporary fixture has already been cleaned up; do not claim browser screenshots for these stages.
