# Phase VII closure and operational handover

**Recorded acceptance baseline:** 91aaf6a, with the 17 December 2026 fictional-profile follow-up documented in [the acceptance record](../SINGLE_OPERATOR_ACCEPTANCE.md). The Phase VII documentation baseline is 8476c9b.

## What is ready

- [Prepared ten-slide editable rehearsal PowerPoint](ABANYERONDO_Phase7_REHEARSAL_PREPARED.pptx). It contains the original Phase I swimlane, Phase II logical ERD, historical genuine web and audit captures, and speaker notes. Slide 9 reserves a space for the student’s own pipeline. It is a rehearsal draft, not the final submission.
- [Live defence runbook](LIVE_DEFENCE.md), [presentation outline](PHASE7_PRESENTATION_OUTLINE.md), [pipeline worksheet](../pipeline/README.md), [evidence index](../../screenshots/README.md) and [root README](../../README.md).
- Owner-authorized identification-only follow-up: 13 SQL, 28 JavaScript/CJS and 3 Python files (44 total) each received one comment containing the student name, ID, Monday Group I and project. All 44 passed the four-marker check in the first 12 lines. Removing the exact new comment reproduces the full original bytes of every changed script. JavaScript/CJS syntax checks and Python AST parsing passed. No SQL execution, DML, schema migration, dataset alteration or new live regression run occurred during this follow-up. Historical originals remain in Git.

## Additional rehearsal resources

- [Owner-uploaded nine-slide PowerPoint with the explicitly AI-assisted pipeline reference on slide 9](ABANYERONDO_Phase7_REHEARSAL_WITH_PIPELINE_REFERENCE.pptx). The owner requested the exact uploaded file without edits. It omits the conclusion and retains the original /10 slide labels; the [previous ten-slide version](https://github.com/cedcode1/Cedrick_20251sen259/blob/517dd8e3c770cfc823a9b0bb20511856a2d2862a/docs/presentation/ABANYERONDO_Phase7_REHEARSAL_WITH_PIPELINE_REFERENCE.pptx) remains in Git history.
- [Eight-stage pipeline reference PNG](../pipeline/data_pipeline_reference.png).
- [Defence practice questions and answers](PHASE7_DEFENCE_PRACTICE.md).

These are study resources, not substitutes for the student-drawn pipeline, genuine live screenshots or personal defence. The original rehearsal deck remains preserved. No application or database change was made.

## Start the existing populated installation

Keep Oracle 21c and the authorized project PDB `MON_20251SEN259_CEDRICK_AB_DB` running. Use the private machine-local configuration already provisioned. Do not expose passwords, copy local environment files into Git, run an historical installer, or load the national roster again merely to start the project.

Open PowerShell in the repository. Install locked Node dependencies if needed:

```powershell
cd innovation/citizen-web
npm ci
npm run check
npm test
```

In one PowerShell window, within `innovation/citizen-web`, run `npm start` and open http://127.0.0.1:3000 (citizen).

In a second PowerShell window, within the same directory, run `npm run authority` and open http://127.0.0.1:3001 (operator). Sign in privately with the locally configured credential. Keep both processes running. The [innovation instructions](../../innovation/README.md) and [final acceptance](../SINGLE_OPERATOR_ACCEPTANCE.md) document setup and troubleshooting. A fresh authorized personnel source and eligible assignments are needed for scheduled contacts; use the established staff-file renewal workflow if appropriate.

## Before submission

1. Personally draw and export the eight-stage [pipeline](../pipeline/README.md) to `docs/pipeline/data_pipeline.png`. Add it to slide 9. Review and personalize the rehearsal slides and confirm the filename convention with the lecturer.
2. Capture any missing genuine current fictional-name display screenshots; preserve historical evidence without changing it. Check for private credentials before capture.
3. Rehearse the [live defence](LIVE_DEFENCE.md) on the actual PDB; perform availability mutations only with explicit owner authorization. Restore the demonstration hold afterwards. A schedule does not establish physical attendance.
4. Save the finalized student-reviewed presentation in the repository, and submit the presentation and GitHub link through the course instructions. No submission or live rehearsal has been performed by this documentation follow-up.

**Technical boundary:** The populated installation passed recorded acceptance and the 29/29 JavaScript regression test result belongs to the documented fictional-profile follow-up. Isolated clean installation and full backup restoration remain unverified. The data is historical geography plus synthetic staff; this is an academic demonstration, not a production security dispatch service. The project is frozen for academic assembly rather than a new feature cycle.
