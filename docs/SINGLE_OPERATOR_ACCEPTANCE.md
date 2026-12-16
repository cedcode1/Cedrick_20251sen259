# Single-operator acceptance

Baseline `e2ae102`, Oracle 21.3, `CEDRICK_ADMIN` in `MON_20251SEN259_CEDRICK_AB_DB`, 16 December 2026.

| Check | Observed result |
| --- | --- |
| Backup | Data Pump export `ABANY_PRE_SINGLE_20261216.DMP` completed successfully in `DATA_PUMP_DIR`. Data Pump SQLFILE read completed successfully. Full restore was not tested. |
| Migration | New packages compiled. Initial validity gate found dependent invalid objects. Schema recompilation resolved all invalid objects. Run order now includes dependency recompilation. |
| JavaScript | `npm ci`, `npm run check`, `npm test` passed, 26 tests. |
| Operator HTTP | Login and setup returned 303, invalid CSRF returned 403. Default Kigali windows 06:00–14:00 and 14:00–22:00 enabled. |
| National data | 25,958 national officers, 25,958 distinct references, 14,816 villages, 2,142 automatic posts. No stale national sources at observation. |
| Scheduling | 8,568 targets across four periods for two days. 8,569 assignment records including a released test assignment. Zero same-day multiple-slot officers and zero automatic attendance records. 2,142 posts listed at observation. |
| Availability | A synthetic report for a current non-Kigali assignment returned HTTP 200. The post's visible rows fell from 5 to 0, a replacement was approved automatically, and restoration returned 200. The report and restoration remain in audit history. |
| Constraints | Zero disabled constraints and zero invalid objects at observation. |
| Citizen HTTP | Live search returned 200 with scheduled-duty wording and physical-presence disclaimer. `node test/phase6-security.integration.js` passed. Invalid login CSRF returned 403. |

The initial scheduler spent excessive time evaluating the eligibility function. The candidate selection now uses equivalent set-based eligibility predicates. The function remains in use for assignment validation. Scheduling committed after the correction.

The rollback-only isolated SQL acceptance requires an empty copy and was not run against the populated PDB. Full isolated-copy tests, individual renewal rejection cases and manual responsive-browser inspection remain pending. Historical evidence is preserved. The national roster uses fictional channels and scheduled duty does not establish physical presence. No automatic overnight coverage is claimed.

Owner tasks include screenshots, personal feedback, the owner-drawn pipeline and live defence. The Phase VII presentation outline describes the revised process. Historical presentation files retain their original evidence.

## Outstanding-check follow-up, 16 December 2026

Tested against `2ecf670` in the same populated PDB. The following checks used the existing national records and preserved audit history.

| Check | Result |
| --- | --- |
| National renewal | PASS. Real Oracle preview and save each reported 25,958 updates. A reported hold survived renewal. A changed official status was rejected and a modified file failed validation. The synthetic test hold was restored. |
| Restart | PASS. A synthetic hold survived restarting the operator process. The officer had no live assignment and one current or upcoming replacement was observed. The test hold was then restored. |
| No eligible replacement | PASS at the public-view boundary. All eligible synthetic candidates in one cell were held within a rollback-only transaction. The automatic contact view returned zero rows. The transaction was rolled back. A browser fallback was not separately exercised. |
| Native audit | PASS. Enabled the existing `P6_EMP_FAILED_DML` policy using `66_p6_native_audit.sql`. A real denied employee UPDATE returned ORA-00942. The unified trail recorded ABANY_EMPLOYEE, UPDATE, OFFICER_REFERENCE, return code 2004 and the policy at 08:45:55. See `tests/single_operator/native_audit_denial.sql` and `native_audit_status.sql`. |
| Credential rotation | FAIL. Private configuration comparison found the authority database and website passwords unchanged from the previously exposed local configuration. A previously exposed employee credential and the owner credential still authenticated. Password-change metadata showed December 15 for the authority, web and employee accounts and December 13 for the owner. No passwords are included here. Private rotation and configuration updates remain necessary. |

The renewal and rollback checks are in `innovation/citizen-web/test/single-final-check.cjs`. They change availability and renewal history on the local academic PDB. Use only on the authorized synthetic installation. The restart modes require an explicit hold and restoration. Earlier exploratory fallback attempts rolled back after assertions; the final check scoped the view to automatic posts and passed.
