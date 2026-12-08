# ABANYERONDO — Citizen-first web demonstration

A **real Oracle-backed** Node.js + Express + Handlebars citizen search interface. This is source code only: it has not been connected to the owner's local Oracle PDB or manually GUI-tested in this conversation.

**Do not present it as an official Rwandan emergency site or publish to the internet.** It is an academic demonstration. No real officer numbers or personal phones are supplied. Oracle is the source of truth for availability; Node.js does not decide who is on duty.

## What works by design

- Search from province through district, sector, cell or village without requiring GPS or an account.
- Browse the real NISR-derived administrative hierarchy using parameterized SQL and whitelisted queries.
- Search with `PKG_ABANY_PUBLIC.SEARCH_CONTACTS` and render **only approved, fresh, verified active duty-channel contacts**.
- Show explicit zero-result state and official emergency fallback **112**.
- Save home village **only when the citizen clicks Save home**; searching another area never writes the saved preference.
- Anonymous, pseudonymous cookie session and CSRF token; each search creates an Oracle audit record through the package.
- Node database user must be `ABANY_WEB` (or equivalently least privileged), **not `CEDRICK_ADMIN`**.

## Setup (local authorized Oracle environment)

1. Complete all Phase IV geographical and operational SQL scripts in [runbook](../../database/PHASE4_README.md). `PKG_ABANYERONDO` must compile VALID, and synthetic DB tests should pass.
2. Connect as `CEDRICK_ADMIN` in the project PDB and run `@database/ddl/10_web_app_role.sql` once. It asks for a strong password privately and grants only geography reads and PUBLIC-facade execution to `ABANY_WEB` (not the internal supervisor package). Run `@database/tests/12_public_role_test.sql` to verify restricted rights.
3. Install **Node.js 18+**. In this folder run `npm install`.
4. Copy `.env.example` to `.env`. Enter the local `ABANY_WEB` password, actual PDB listener service, and a random private `SESSION_SECRET` of at least 32 characters. Never commit `.env`.
5. Run `npm run check` (static JS syntax), then `npm start`.
6. Open `http://127.0.0.1:3000`. Choose district/sector/cell/village and search. Without a currently approved, verified and confirmed duty fixture the correct result is **no verified contacts** with 112 fallback; this is not a broken search.
7. To demonstrate a verified result, run the **rollback-only** SQL acceptance test `database/tests/11_citizen_flow_tests.sql` directly on Oracle and inspect its PASS output. The test inserts temporary synthetic data only and rolls it back; it will not leave fake live contacts on screen afterward.

## Safety / remaining work

- Use proper supervisor login/authentication and authenticated external data ingestion before exposing authority screens. A caller-provided supervisor ID is NOT a strong authentication method.
- Use separate least-privilege database roles, transport TLS, session controls, request throttling, production session storage, accessible UX, authorization audits and a genuine upstream feed before any real-world use.
- The local citizen frontend does NOT implement the external personnel system, supervisor administrative UI, or real public official phone directory. Those must not be claimed complete.
- The project must ultimately pass both sides: authority can prepare approved current duty; citizen can find verified results from saved or alternate area.

**Automatic scheduling is internal:** the website intentionally exposes no scheduling or supervisor endpoints. The Oracle internal package now implements `GENERATE_DUTY_PLAN`, which proposes eligible assignments. The citizen account can execute only the public search/saved-home facade, not this procedure.
