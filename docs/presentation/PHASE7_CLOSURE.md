# Phase VII closure and operational handover

**Recorded acceptance baseline:** 91aaf6a, with the 17 December 2026 fictional-profile follow-up documented in [the acceptance record](../SINGLE_OPERATOR_ACCEPTANCE.md). The Phase VII documentation baseline is 8476c9b.

## What is ready

- [Owner-selected nine-slide PowerPoint](MondayGroupI_20251SEN259_Cedrick_ABANYERONDO_presentation.pptx). The exact uploaded file is preserved. It omits the conclusion and retains the /10 slide labels; the filename follows the lecturer's naming pattern using Monday Group I and Cedrick.
- [Eight-stage pipeline PNG](../pipeline/data_pipeline.png). This uploaded image is explicitly AI-assisted; the student-drawn assessed replacement is still pending.
- [Live defence runbook](LIVE_DEFENCE.md), [presentation outline](PHASE7_PRESENTATION_OUTLINE.md), [pipeline worksheet](../pipeline/README.md), [innovation captures](../../innovation/screenshots/), [Oracle evidence index](../../screenshots/README.md) and [root README](../../README.md).
- Owner-authorized identification-only follow-up: 13 SQL, 28 JavaScript/CJS and 3 Python files (44 total) each received one comment containing the student name, ID, Monday Group I and project. All 44 passed the four-marker check in the first 12 lines. Removing the exact new comment reproduces the original script bytes. JavaScript/CJS syntax checks and Python AST parsing passed. No SQL execution, DML, schema migration or dataset alteration occurred in that follow-up. The optional study-guide generator is now retained in Git history.

## Earlier versions

The older rehearsal decks and internal preparation files were removed from the submission tree so there is only one selected Phase VII PowerPoint. They remain recoverable in [the pre-cleanup commit](https://github.com/cedcode1/Cedrick_20251sen259/tree/027f9a6f4975f1e0633a5cdecd04bff4e5675573). Genuine historical academic work and test evidence remain in the submission tree. No application or database changes were made during repository organization.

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

1. Personally draw and export the eight-stage [pipeline](../pipeline/README.md), replacing the explicitly AI-assisted `docs/pipeline/data_pipeline.png`. Add it to slide 9. Review the selected nine-slide upload, add the conclusion if needed, and confirm the group and first-name spelling.
2. Capture any missing genuine current fictional-name display screenshots; preserve historical evidence without changing it. Check for private credentials before capture.
3. Rehearse the [live defence](LIVE_DEFENCE.md) on the actual PDB; perform availability mutations only with explicit owner authorization. Restore the demonstration hold afterwards. A schedule does not establish physical attendance.
4. Save the finalized student-reviewed presentation in the repository, and submit the presentation and GitHub link through the course instructions. No submission or live rehearsal has been performed by this documentation follow-up.

**Technical boundary:** The populated installation passed recorded acceptance and the 29/29 JavaScript regression test result belongs to the documented fictional-profile follow-up. Isolated clean installation and full backup restoration remain unverified. The data is historical geography plus synthetic staff; this is an academic demonstration, not a production security dispatch service. The project is frozen for academic assembly rather than a new feature cycle.
