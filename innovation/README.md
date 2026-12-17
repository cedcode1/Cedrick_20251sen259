# ABANYERONDO web innovation

Two local Oracle-connected websites demonstrate the final single-operator workflow. The citizen site searches a selected location without login. The operator site manages staff files, duty hours and reported availability. Both use the same Oracle eligibility rules. A scheduled officer is not proof of physical presence.

## Technology and boundaries

The lockfile in [citizen-web](citizen-web/package-lock.json) pins Express 4.22.3, Handlebars 4.7.10, node-oracledb 6.10.0, dotenv 16.6.1 and cookie-session 2.1.1. Node 18 or newer is required; the local environment reported Node 24.21.0 and Oracle 21c (21.3). See the [application guide](citizen-web/README.md) for private configuration and startup.

- One interactive operator signs in. The service uses a restricted Oracle account, not the schema owner. The citizen uses ABANY_WEB and a public facade.
- The operator sets duty hours once. The worker targets two distinct eligible officers per cell per shift, 06:00–18:00 and 18:00–06:00 next day in Kigali time, subject to fresh sources and available staff.
- A reported unavailability excludes the officer from new citizen searches and triggers automatic replacement. Restoration removes the report after a credible return; official eligibility still applies. Open results expire under the existing validity policy.
- Names are fictional academic profiles mapped to stable officer references. National enquiries is a separate published headquarters contact. It is not an officer’s direct telephone. The emergency fallback is 112. No official dispatch or physical attendance is established.

## Run the populated installation

Start the existing authorized PDB and listener. From `innovation/citizen-web` run `npm ci`, `npm run check` and `npm test`. In separate terminals run `npm start` and `npm run authority`. Open http://127.0.0.1:3000 and http://127.0.0.1:3001. Use the private operator password retrieved as described in [weekly password handling](../docs/OPERATOR_PASSWORD_ROTATION.md). Do not reinstall or reimport the database to start the sites.

The private files `.env` and `.env.authority` are ignored. Copy the corresponding examples only for a new authorized local setup and supply private values. The citizen uses ABANY_DB_USER, ABANY_DB_PASSWORD, ABANY_DB_CONNECT and SESSION_SECRET. The operator uses ABANY_AUTH_DB_CONNECT, ABANY_AUTH_ADMIN_DB_PASSWORD, ABANY_AUTH_SESSION_SECRET and ABANY_FEED_KEYS. Provision the owner vault privately as documented. Never publish secrets, vault files or screenshots of them. Use separate random session secrets and an authorized secret store for deployment. Keep the local sites on loopback. Rotation does not erase historic exposure.

## Evidence

See [acceptance results](../docs/SINGLE_OPERATOR_ACCEPTANCE.md) and [screenshot index](../screenshots/README.md). The [overnight hours](../screenshots/final_02_overnight_hours.png), [citizen result](../screenshots/final_03_citizen_contact.png), [availability dialog](../screenshots/final_04_availability.png) and [mobile form](../screenshots/final_06_mobile.png) are genuine historical captures. The file named final_05_replacement.png shows fallback, not proof of a replacement. Earlier screenshots may use older labels, contacts or workflows. Use current live results for the defence. No internet deployment is claimed.
