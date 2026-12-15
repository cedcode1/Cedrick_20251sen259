# ABANYERONDO innovation — live Oracle user interface

The selected Phase 0 innovation was a user interface using Node.js/Express and Handlebars; the current citizen portal and local authority workspace retain that choice. The application invokes real Oracle packages, not simulated query results.

## Stack and connection
Oracle Enterprise Edition 21.3, PDB MON_20251SEN259_CEDRICK_AB_DB. Node.js >=18 (record actual node -v at final demo); locked dependencies Express 4.22.3, Handlebars 4.7.10, node-oracledb 6.10.0, cookie-session 2.1.1 and dotenv 16.6.1. See [package-lock.json](citizen-web/package-lock.json). 

- Citizen: ABANY_WEB; read permitted geography and invoke PKG_ABANY_PUBLIC only. Anonymous saved-home / selected-area search; verified contact or 112 fallback.
- Authority: ABANY_AUTH_ADMIN and ABANY_AUTH_SUP; separate website passwords and Oracle credentials, package-only permissions. Admin imports official-style synthetic staff records and configures sources/posts. Supervisor independently approves, confirms attendance, releases and overrides. Worker proposes replacements but cannot invent attendance.
- Existing external signed envelopes retain source-specific HMAC checks. One pinned national synthetic JSON is an explicit local practice fixture, not official data; new one-file path is pending local acceptance at this baseline.
- The Phase VI ordinary employee calendar guard is database-side. Privileged authority roles have a documented separate scope; show employee SQL denial and native/audit records alongside actual website role denial. Do not claim the authority app is blocked on weekdays if its role is privileged.

## Launch
Complete [Phase IV](../database/PHASE4_README.md), [Phase V](../tests/phase5/README.md) and [Phase VI](../tests/phase6/README.md) on the existing authorized PDB. Preserve existing local environment files. If a fresh setup is needed, copy the committed .env.example and .env.authority.example to ignored .env and .env.authority. Supply the private local passwords, distinct UI/DB secrets, session secret and configured synthetic feed key. Never paste values in GitHub, screenshots or chat.

From the repo root:
```cmd
cd innovation\citizen-web
npm ci
npm run check
npm test
npm start
```
In a second terminal from the same folder:
```cmd
npm run authority
```
Open http://127.0.0.1:3000 and http://127.0.0.1:3001. Keep servers open. Stop with Ctrl+C. Use actual owner Oracle credentials only for controlled test scripts; never run public web as owner.

## Live demonstration
Follow [live defence](../docs/presentation/LIVE_DEFENCE.md). Show a proposed/approved but unconfirmed duty stays hidden; confirmed presence plus approved contact becomes visible; release or authoritative suspension hides it; replacement requires its own confirmation. Show saved-home and alternate area behavior. Without eligible verified contact, 112 fallback is correct. Complete small controlled evidence before permanently loading the national roster, since original tests assume an empty operational baseline.

## Evidence and limits
[Owner screenshot index](screenshots/README.md). Earlier HTTP/Oracle tests are recorded in [Phase IV](../database/PHASE4_README.md) and [Phase V](../tests/phase5/README.md); 14 Dec 2026 Phase V acceptance is historical, Phase VI live verification is pending at documentation baseline. The new national import does not automatically create duty posts, contacts, shifts or attendance. No real dispatch or real officer details are represented. Keep local prototype loopback-only.
