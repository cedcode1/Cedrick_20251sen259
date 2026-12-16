# ABANYERONDO — Phase VI: Advanced Programming and Auditing
**Historical Phase VI report with final integration note**

Adventist University of Central Africa | Faculty of Information Technology  
INSY 8311 — Database Development with PL/SQL | Instructor: Eric Maniraguha  
IRAKOZE PEACE CEDRICK | 20251SEN259 | Monday Group I  
Project: Community Security Availability and Emergency Assistance System  
Oracle 21c | PDB MON_20251SEN259_CEDRICK_AB_DB

## Scope and integration
Phase VI adds two durable tables, HOLIDAYS and P6_DML_AUDIT, a calendar function, an isolated test clock, a guard package, simple statement-level triggers and a compound trigger. It preserves citizen anonymity, independently verified duty, trusted roster import and the Phase V schema. National practice data is a pinned synthetic fixture, not a real government feed. The one-file import reuses existing Oracle workflow procedures and does not approve a duty or invent attendance.

## 1. Holidays and month rollover
HOLIDAYS contains actual calendar dates at midnight, with names and provenance. P6_UPCOMING_HOLIDAYS identifies the first date of the calendar month after today's Kigali date, then uses a half-open interval ending on the first day of the following month. Truncating the first day of a month plus 32 days reaches the next month even in February and across December/January, independently of NLS weekday labels. This is a planning window, not a runtime filter: FN_P6_RESTRICTION checks whether the evaluated day is itself a stored holiday, including after month rollover. Holiday evaluation precedes weekday evaluation. Monday–Friday uses the difference from TRUNC(date,'IW'); weekends not in HOLIDAYS are OPEN.
The supplied seed covers December 2026 and January 2027, including 25/26 December and 1/2 January and weekend compensation under Articles 27–28 of Presidential Order 062/01 (19 October 2022, Gazette 21 October 2022). The authorized owner must load later verified holidays; movable holidays are not fabricated.
**Evidence to insert:** actual calendar output, holiday rows, December→January assertion, PDB identity.

## 2. Why compound and simple triggers?
Simple BEFORE STATEMENT triggers enforce the same rule and log once per statement, even when an UPDATE/DELETE affects zero rows. PATROL_POST uses a compound trigger: the shared statement-scoped audit ID and counter connect BEFORE STATEMENT validation with AFTER EACH ROW counting and AFTER STATEMENT recording. This avoids a separate row trigger creating duplicate per-row logs or relying on persistent package counters that could leak across failed statements. The guard does not query the table being modified.
**Evidence:** compiled trigger inventory and single-statement multirow count.

## 3. Why denied audit survives rollback
PKG_P6_GUARD uses a narrow autonomous transaction to insert the policy decision and commit it before raising -20760. The parent DML rolls back; the audit record remains. The audit records SESSION_USER, actual attempt timestamp, evaluated policy date, table, operation, result and reason. ALLOWED means the calendar policy allowed the statement, not that the application transaction committed; a separate affected_rows field for the compound trigger reflects completed statement processing, not transaction commit. Oracle native audit covers privilege/parse failures that never reach a trigger. No ordinary employee can alter the audit table or clock.
**Evidence:** denied and allowed records after caller rollback, actual privilege-denial native audit.

## 4. Trace and performance
Trace both equivalent workloads: 20 individual disabled draft-post INSERT statements versus one INSERT SELECT creating 20 disabled drafts, then rollback. Both use SQL Trace with waits on and binds off; format both with TKPROF using the same options. Actual parse/execute/fetch counts, CPU and elapsed times must be transcribed from the two genuine outputs. The trigger audit overhead is part of the comparison. Do not infer actual parse counts from the source: caching and recursive SQL influence totals.
| Metric | Row-by-row observed | Set-based observed | Interpretation |
|---|---|---|---|
| Metric | Row-by-row observed | Set-based observed |
|---|---|---|
| Parse calls / CPU / elapsed | 101 / 0.00 s / 0.03 s | 47 / 0.00 s / 0.19 s |
| Execute calls / CPU / elapsed | 256 / 0.02 s / 0.25 s | 65 / 0.00 s / 0.34 s |
| Fetch calls / CPU / elapsed | 42 / 0.00 s / 0.00 s | 59 / 0.00 s / 0.06 s |
| Rows / logical reads | 174 / 1,052 | 149 / 252 |

These are sums of the displayed per-SQL TKPROF rows, including recursive SQL. Rounded elapsed values can include nested work and cannot be treated as wall-clock duration. The row trace records disk file operations I/O of 0.01 s and the set trace records 0.04 s. The set operation used fewer calls and logical reads in this run. Timing alone does not establish a general speed advantage.
**Evidence:** both trace paths and TKPROF reports, actual comparison.

## 5. Access control
The academic interpretation is that the ordinary employee principal ABANY_EMPLOYEE is subject to the mandatory calendar rule. ABANY_P6_TEST has the same protected DML policy but access only to its isolated draft rows and a session-private test clock; lock it after evidence. The existing ABANY_AUTH_ADMIN and ABANY_AUTH_SUP are privileged, separately authorized authority roles (not ordinary employee DML accounts); automated recovery runs under the existing privileged admin service identity. This distinction is explicit, not an exemption for an ordinary employee. The schema owner is trusted maintenance. ABANY_WEB remains restricted to citizen facade and geography reads. Employees may modify only their own designated disabled practice drafts through a checked view, never live officer, duty, contact, holiday or audit records directly. The 26 protected table triggers record policy decisions for DML by all sessions; staging and the private temporary search-result table are outside durable application data scope.
If the lecturer classifies the privileged authority roles as employees, the policy scope must be approved accordingly; do not claim the brief explicitly defines those roles.
**Evidence:** real grants and denied direct DML, ordinary employee cannot change clock.

## 6. SQL injection
Request values could be dangerous if concatenated into dynamic SQL. The citizen server selects identifier names only from fixed allowlists and passes data using bind parameters. The authority server also binds inputs to existing definer-rights packages, validates role and CSRF, and rejects unsigned external data. The local national fixture must match a pinned SHA-256 digest. The actual HTTP security test probes the location level and search key with SQL-like input, expects 400 without Oracle internals, and checks a valid request still returns three Kigali districts.
**Evidence:** actual HTTP test output and relevant source lines; do not claim results before execution.

## 7. Deterministic testing
The real employee uses the actual Kigali date. An isolated ABANY_P6_TEST session can set a test date in its private package state; regular employees and web accounts receive no clock-setting privilege. The date is not controlled by browser input, and no OS/database clock is changed. Test 15 December 2026 (Tuesday), 19 December (Saturday), 20 December (Sunday), and 2 January 2027 (Saturday holiday); record expected and actual outcomes and confirm the audit survives rollback. The test account only sees disabled synthetic drafts, so no simulated date authorizes real public duty.
**Evidence:** weekday INSERT/UPDATE/DELETE denied, weekend allowed, holiday denied, zero-row statement log and real employee privilege proof.

## 8. Personal feedback
**Owner to complete after the local run.** Describe the actual difficulties encountered, what worked, what the measured trace revealed, and what could be improved. Do not invent the student's experience or performance numbers.

## Evidence index
Use tests/phase6/README.md for the ordered owner captures. Final PDF must contain genuine screenshots showing the PDB, actual test output, actual trace comparison and owner's feedback. This draft is not the final submitted PDF.

## Final integration note — 17 December 2026

The Phase VI audit and calendar evidence describes the historical workflow. The approved final application uses one operator, automatic 06:00–18:00 and 18:00–06:00 Kigali scheduling, and exception-based availability reports. A schedule does not prove physical attendance. The final live check found 2,142 covered duty locations per required shift, 25,958 national synthetic officers, zero invalid objects and zero automatic attendance records. The controlled replacement and restoration passed. Native employee denial auditing remained enabled after private credential rotation. See SINGLE_OPERATOR_ACCEPTANCE.md for results and limitations. Keep original Phase VI evidence and add the owner's feedback before PDF export.
