# ABANYERONDO Phase VI Automated Acceptance

Tested commit: `a63e0b6` (`phase6-final-delivery`)

Database: `CEDRICK_ADMIN@MON_20251SEN259_CEDRICK_AB_DB`, Oracle 21.3, 15 December 2026.

| Area | Command/evidence | Result |
|---|---|---|
| JavaScript syntax | `npm run check` | PASS |
| Unit and national fixture tests | `npm test` | PASS (23/23) |
| Citizen HTTP security | `node test/phase6-security.integration.js` | PASS |
| Authority role regression | `node test/authority-roles.integration.js` | PASS |
| Concurrent Oracle workflow | `ABANY_TEST_ADMIN_PASSWORD=[set privately] node test/workflow-concurrency.integration.js` | PASS; tagged fixtures cleaned |
| Oracle object validity | `tests/phase6/00_verify_objects.sql` | PASS; 35 Phase VI objects valid, no errors |
| National import totals | read-only owner counts after website save | PASS; 53 sources, 53 documents, 25,958 officers, 14,816 villages |
| Live services | HTTP checks on ports 3000 and 3001 | PASS (200/200) |
| Normal Oracle integration | `node test/oracle.integration.js` | PARTIAL: functional assertions passed through expiry/fallback; legacy cleanup hit ORA-02292 |
| Roster Oracle integration | `ABANY_TEST_ROSTER=1 node test/oracle.integration.js` | BLOCKED by non-empty national operational baseline; geography counts preserved |
| Integrated HTTP workflow | `node test/workflow-http.integration.js` | BLOCKED by its documented empty-baseline precondition after permanent national import |
| Native audit reader | `queries/phase6_native_audit.sql` | BLOCKED/empty: no native audit rows visible to current owner; requires audit-reader account/policy verification |

The national file was saved through the real authority website before the baseline-dependent integrations were attempted. No unrelated data was deleted. The remaining items are manual owner screenshots, two-shift demonstration, native audit-reader evidence, and final PDF/personal feedback.
