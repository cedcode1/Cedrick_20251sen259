# Fictional academic officer profiles

profiles.json maps the 25,958 existing national officer references to fictional names. The balanced male and female labels and three-part names are generated from curated name components. They do not represent actual government personnel. No personal phone numbers are included.

The separate original national roster remains unchanged. The application verifies its existing pinned SHA-256, the profile file SHA-256 and the complete one-to-one reference mapping at startup. Missing, duplicate and unknown references fail validation. Names are presentation data only. Oracle still controls eligibility, scheduling, availability and all record identifiers.

From innovation/citizen-web run

    node tools/generate-fictional-profiles.js --check

To reproduce the checked-in file from the unchanged roster, run

    node tools/generate-fictional-profiles.js

The citizen site labels mapped names as fictional and explains that no local public number has been provided. It separately displays the Rwanda National Police headquarters enquiries number published in the official FAQ, https://www.police.gov.rw/about-us/frequently-asked-questions/. The 112 emergency fallback remains. No fictional telephone number is callable.

The operator searches within a selected cell by name or reference. Availability reports retain the original Oracle officer ID. Replacement names are resolved from the replacement's own reference.

The guarded live scenario test is test/fictional-live-check.cjs in innovation/citizen-web. Run only on the authorized local academic PDB with both sites running and ABANY_TEST_ADMIN_PASSWORD supplied privately. The operator password is read from the ignored local authority configuration. Use the explicit --confirm-synthetic-test argument. The test reports and restores one synthetic availability exception through the operator site. Its no-eligible fallback runs in a rollback-only transaction. It does not create attendance. Keep audit history and never expose credentials.