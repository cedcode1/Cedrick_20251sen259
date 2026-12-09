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

The database identity and validation images are separate captures from the same local SQL*Plus environment. The no-result image shows an actual village search and official 112 fallback. The prior phone image exposed cramped header text; CSS has been corrected, and a new owner capture is pending.

The automated positive-contact cases use synthetic contacts and clean them up. Their actual HTTP and Oracle results are proven by the integration transcripts; no live positive-contact screenshot is claimed. Never use real officer numbers.

## Citizen-side evidence matrix

Statuses are `VERIFIED_AUTOMATED`, `VERIFIED_MANUAL_OWNER`, `MANUAL_OWNER_PENDING`, `FAIL`, or `BLOCKED`. An automated PASS does not substitute for a requested owner screenshot.

| Journey | Automated evidence | Owner browser evidence | Status |
| --- | --- | --- | --- |
| Homepage, academic identity, no login | [HTTP integration](phase4_web_integration_output.txt) | [existing homepage](phase4_website.png) | VERIFIED_MANUAL_OWNER |
| Real province → district → sector → cell → village options | [HTTP integration](phase4_web_integration_output.txt) | Complete selected chain not yet pictured | MANUAL_OWNER_PENDING |
| District, sector, cell and village positive searches | [HTTP integration](phase4_web_integration_output.txt) | Synthetic positive result not yet pictured | MANUAL_OWNER_PENDING |
| Proposed assignment hidden | [staged demo transcript](phase4_manual_demo_output.txt) | [Gihanga proposed result](phase4_client_proposed_hidden.png) | VERIFIED_MANUAL_OWNER |
| Approved without attendance and attended without publication remain hidden | [staged demo transcript](phase4_manual_demo_output.txt) | Two staged browser results not yet pictured | MANUAL_OWNER_PENDING |
| Explicit saved home and alternate search preserving home | [HTTP integration](phase4_web_integration_output.txt) | Saved-home and alternate-area views not yet pictured | MANUAL_OWNER_PENDING |
| Selected village with zero verified contacts and 112 | [HTTP integration](phase4_web_integration_output.txt) | [Umunini result](phase4_noresult.png) | VERIFIED_MANUAL_OWNER |
| Approved synthetic contact visible | [staged demo transcript](phase4_manual_demo_output.txt) | [real Gihanga positive result](phase4_client_06_verified_contact.png) | VERIFIED_MANUAL_OWNER |
| Same synthetic contact disappears after demo cleanup | [staged demo transcript](phase4_manual_demo_output.txt) | [fresh Gihanga zero result](phase4_client_07_contact_revoked.png) | VERIFIED_MANUAL_OWNER |
| Restricted public Oracle API; denial of internal privileges | [login test](phase4_public_login_output.txt) | No browser credential screenshot required | VERIFIED_AUTOMATED |
| Narrow viewport after CSS header correction | Six JS tests; owner visual check needed | [prior defect](phase4_phoneview.png) | MANUAL_OWNER_PENDING |
| Sanitized errors, CSRF, invalid IDs, no stale availability | [HTTP integration](phase4_web_integration_output.txt); invalid-form stale-result defect fixed and seven unit tests pass | Error-page visual check pending | MANUAL_OWNER_PENDING |
| Synthetic cleanup; original geography unchanged | [staged demo transcript](phase4_manual_demo_output.txt) | SQL transcript is sufficient | VERIFIED_AUTOMATED |

## Exact owner captures still needed

Start the app locally with `cd /d "C:\cedcode\Abanyerondo project\innovation\citizen-web"` then `npm start`; open `http://127.0.0.1:3000`. Use one browser session throughout saved-home tests. Do not add PDB labels to images; pair browser images with the timestamped Oracle/HTTP transcript. Keep `.env` and passwords out of screenshots.

1. **`phase4_client_02_location_selection.png`**: On `/`, choose a province, then district, sector, cell and village. Show the complete selected chain before pressing Search. PASS if lower options came from Oracle and no incompatible old selection remains after changing a parent. The existing homepage image already covers `phase4_client_01_homepage.png`; do not duplicate it.
2. **`phase4_client_04_saved_home.png`**: On `/`, select a village and click **Save this village as home**. On the redirected homepage, capture the readable saved village name and **Search saved home** button. PASS if the name is the one selected.
3. **`phase4_client_05_other_location.png`**: With home saved, select a different village and click **Search verified duty contacts**. Capture the result heading naming that other village, then return to `/` and verify the original saved-home name remains. A second capture may be needed if both facts do not fit in one image. PASS only if the home did not change.
4. **`phase4_client_08_mobile.png`**: After the CSS fix is loaded (refresh with `Ctrl+F5`), narrow the browser to about 360 CSS pixels on `/`. Capture the full header and form. PASS if brand and tagline have separate readable lines, controls fit, and there is no horizontal clipping. The existing `phase4_phoneview.png` documents the old defect and is not post-fix proof.
5. **`phase4_client_03_no_contact.png`** is already covered by [the Umunini screenshot](phase4_noresult.png); do not duplicate it.

The staged synthetic contact captures below require the owner's explicit approval **before** activating the temporary committed fixture. The prepared `ABANY_DEMO_MANUAL=1` integration workflow pauses at each state and cleans up in `finally`; `test/cleanup-demo.js` handles interruption using a private ignored state file. Do not start it until approval is received.

6. **Proposed / approved / attended but unapproved:** At each terminal pause, search the designated village in the separate browser and capture zero results plus 112. Name images `phase4_client_proposed_hidden.png`, `phase4_client_approved_hidden.png`, and `phase4_client_unpublished_hidden.png`. PASS if the synthetic contact is absent at all three stages.
7. **`phase4_client_06_verified_contact.png`**: At the fully verified pause, search the same village. Capture the result heading, fictional patrol post, clearly synthetic contact value, and approved contact details. PASS only if it comes from the real browser and Oracle fixture; no real telephone number is used.
8. **`phase4_client_07_contact_revoked.png`**: At the expiry pause, repeat the same search. Capture zero verified contacts and 112. PASS only if the previously shown synthetic value is absent. Press Enter in the terminal to complete cleanup, then verify its PASS cleanup line and unchanged geography counts.
