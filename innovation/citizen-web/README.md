# Citizen and operator web applications

This folder contains the two local ABANYERONDO sites. Both use Oracle for eligibility and access decisions. The browser displays results from the database; it does not decide who is eligible. This is an academic demonstration using fictional personnel.

## Start

1. Start the authorized Oracle PDB and listener. Use the populated final installation.
2. In this folder run `npm ci`, `npm run check` and `npm test`.
3. In one terminal run `npm start`. Open http://127.0.0.1:3000.
4. In another terminal run `npm run authority`. Open http://127.0.0.1:3001 and sign in with the privately supplied current operator password.

Keep both terminals open. The scripts do not install or reset Oracle. The operator worker prepares schedules and handles replacement in batches. A source that is stale or has no eligible candidates may yield fewer than two contacts or the 112 fallback. Renew the original pinned practice roster only through Staff files when appropriate. Changed personnel require an authorized signed update.

## Private setup

For a new authorized local setup, copy `.env.example` to `.env` and `.env.authority.example` to `.env.authority`. Fill in the private database connection and secrets locally. Do not commit these files. The citizen account must be ABANY_WEB. The operator service uses ABANY_AUTH_ADMIN and a separate session secret and signed-source key configuration. Follow [the owner vault instructions](../../docs/OPERATOR_PASSWORD_ROTATION.md) for initial provisioning and private retrieval. Do not initialize over an existing vault. No passwords belong in source, Git, chat or screenshots.

## Workflow and safeguards

The citizen selects a province, district, sector, cell or village, searches for scheduled contacts, and can explicitly save a home area. A search elsewhere does not overwrite home. The result separates national enquiries from the fictional officer name and provides 112. Scheduled duty does not establish physical presence.

One operator manages staff files and duty hours and records or restores reported unavailability. Automatic periods are 06:00–18:00 and 18:00–06:00 Kigali time. New searches exclude a committed hold. Replacement is subject to eligibility, source freshness and available staff. Restoration does not override an official restriction. Signed input validation, restricted database grants, CSRF checks and session controls remain in effect.

## Verification and limits

`npm test` runs the existing JavaScript tests. Live Oracle integration tests may change data and need explicit owner authorization and their documented baseline. Do not run historical destructive tests on the populated PDB. See [acceptance](../../docs/SINGLE_OPERATOR_ACCEPTANCE.md), [innovation overview](../README.md) and [genuine evidence index](../../screenshots/README.md). Earlier supervisor and attendance screens are historical. The sites are local academic tools, not an official dispatch service.
