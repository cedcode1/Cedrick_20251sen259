# Phase VII compliance review

Review basis: lecturer’s Phase VII brief, final main source and recorded acceptance. The application remains frozen. The original documentation review was followed by the owner-authorized identification-header correction described in the [closure record](PHASE7_CLOSURE.md). This is not a new installation or live defence.

| Requirement | Status | Evidence or remaining action |
|---|---|---|
| README identity, objectives, data, process, design, run order, PL/SQL, innovation, challenges and references | Documented | [Root README](../../README.md) |
| Phase folders and historical evidence | Organized | [Root repository guide](../../README.md) follows the lecturer's phase-folder layout. Original Phase I PDFs, Phase 0 proposal/slides and [Phase VI report](../phase6_report.pdf) are preserved. The registered repository name and dependency paths remain unchanged. Public access to the published business-process link was not confirmed. |
| Script identification and order | Corrected | The 13 flagged SQL and 31 other scripts received identification comments only. The strict marker check passed for all 44 corrected files and every original byte was preserved after removing the added comment. Empty installation was not tested. |
| Innovation connected to Oracle | Recorded PASS | [Acceptance](../SINGLE_OPERATOR_ACCEPTANCE.md), [innovation guide](../../innovation/README.md), [innovation screenshots](../../innovation/screenshots/README.md). Live defence remains pending. |
| Credential security | Current tracked configuration templates only | Private .env files and vaults must stay untracked. Prior credential rotation is documented in the acceptance record. Historical exposure may remain in Git history; rotation does not erase it. |
| Pipeline and slide 9 | Reference in place; assessed drawing pending | [Uploaded reference](../pipeline/data_pipeline.png) is explicitly AI-assisted. Draw the [eight stages](../pipeline/README.md) personally, replace this PNG and insert the student drawing in slide 9. |
| Challenges and future work | Documented | Root README; adapt the explanation to your own experience. |
| Security demonstration | Read-only preparation verified | [Runbook](LIVE_DEFENCE.md) gives actual signatures and audit query. Live denial requires owner authorization and a restrictive current policy day. Locked test account remains locked. |
| Final presentation, maximum 10 slides | Selected upload retained; owner completion pending | [Nine-slide PowerPoint](MondayGroupI_20251SEN259_Cedrick_ABANYERONDO_presentation.pptx) uses the requested filename pattern; unchanged content omits the conclusion and retains /10 labels. Replace the AI reference with the student drawing and review the [outline](PHASE7_PRESENTATION_OUTLINE.md). |
| PPT report submission | Owner pending | Email the final deck and GitHub link to the lecturer and use the course submission link before the exam. |
| Live rehearsal | Owner pending | Use [live defence](LIVE_DEFENCE.md) on the actual PDB. |

## Historical header findings (corrected in the follow-up)

The original strict first-12-lines check flagged these SQL files for at least one missing identification marker. Some are historical or archived. The subsequent owner-authorized header-only pass added a comment to each listed file; the original script bytes are recoverable by removing that one comment.

- database/phase0_geo_import.sql
- plsql/archive/legacy_personnel_intake_restore.sql
- plsql/archive/legacy_phase5_and_reporting_restore.sql
- plsql/upgrade/27_overnight_schedule.sql
- plsql/upgrade/28_overnight_transition.sql
- plsql/upgrade/29_academic_officer_numbers.sql
- plsql/upgrade/30_multiple_current_officers.sql
- plsql/upgrade/31_citizen_availability_revision.sql
- plsql/upgrade/32_remove_unused_legacy_objects.sql
- plsql/upgrade/33_remove_legacy_intake.sql
- tests/single_operator/03_overnight_live.sql
- tests/single_operator/native_audit_denial.sql
- tests/single_operator/native_audit_status.sql

The same original strict check flagged 31 of 40 tracked JavaScript, CJS and Python files. These are listed by directory below. Some already contained project comments with incomplete identification. The subsequent pass added a single identification comment to each listed file, preserving every other byte and shebangs.

- `innovation/citizen-web/`: server.js, public/search.js.
- `innovation/citizen-web/test/`: authority-presentation.test.js, authority-roles.integration.js, cleanup-demo.js, feed-envelope.test.js, fictional-live-check.cjs, fictional-profiles.test.js, operator-presentation.test.js, operator-vault.test.js, search.test.js, single-closure.cjs, single-final-check.cjs, workflow-concurrency.integration.js.
- `innovation/citizen-web/tools/`: authority-assets/authority.js, authority-assets/operator.js, authority-locations.js, authority-server.js, create-owner-demo-events.js, create-owner-demo-roster.js, fictional-profiles.js, generate-fictional-profiles.js, operator-presenter.js, operator-server.js, operator-vault.js, owner-password.js, sign-feed.js, staff-profile-search.js.
- `scripts/`: phase2_profile.py, phase4_prepare_staging.py. `tools/`: build_database_guide.py (optional study-guide generator, retained in prior Git history).

The header pass checked the four identification markers in the first 12 lines of all 44 affected files. All 28 JavaScript/CJS files passed Node syntax checks and all three Python files parsed as Python syntax. The SQL scripts were not executed; this review does not certify an installation or live database execution. Original historical versions remain in Git.

## Owner handover

1. Draw the pipeline in draw.io, Lucidchart or Canva and export the PNG. Confirm the filename’s group and first-name spelling.
2. Review the [selected nine-slide upload](MondayGroupI_20251SEN259_Cedrick_ABANYERONDO_presentation.pptx); it is unchanged and omits the conclusion. Insert the genuine drawing, restore the conclusion if needed, and confirm the lecturer's group/name spelling.
3. Rehearse on the actual PDB. Arrange authorization for any live DML or availability change. Use existing evidence when live mutation is not authorized.
4. Check screenshots for project/PDB identification and private data. Capture any missing genuine evidence yourself.
5. Email and submit through the course link before the exam. No submission has been made automatically.
