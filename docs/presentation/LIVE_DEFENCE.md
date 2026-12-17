# Live defence runbook

Use the accepted populated PDB. Follow the lecturer’s order: repository, PDB, procedure and function, security and audit, live innovation, then pipeline and questions. Keep credentials private. This runbook is preparation, not evidence that a live defence occurred.

## Before the defence

Open the [README](../../README.md), [dataset card](../../data/dataset_card.md), [original process](../Business_process/Business_Process_Diagram.pdf), [ERD](../design/erd.png) and [acceptance record](../SINGLE_OPERATOR_ACCEPTANCE.md). Start both websites using [the innovation guide](../../innovation/README.md). Prepare a private owner SQL*Plus session in the project PDB. Show only non-secret output. Do not run old empty-baseline tests.

## 1. Repository and PDB

Explain the source edition, attribution, stable geographic keys and fictional staff. In the authorized schema session run

```sql
SELECT USER, SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, SYSTIMESTAMP FROM dual;
SELECT COUNT(*) AS villages FROM village;
```

Expect the actual PDB name and 14,816 villages in the accepted installation. If the result differs, explain the observed result.

## 2. Installed procedure and function

The installed read-only procedure returns an opaque availability revision. The function checks the employee calendar. Both signatures were verified in the local PDB on 17 December 2026 using DBA_ARGUMENTS. Show the signatures with authorized dictionary access

```sql
SELECT package_name, object_name, argument_name, position, in_out, data_type
FROM all_arguments
WHERE owner='CEDRICK_ADMIN'
  AND ((package_name='PKG_ABANY_PUBLIC' AND object_name='GET_AVAILABILITY_REVISION')
    OR (package_name IS NULL AND object_name='FN_P6_RESTRICTION'))
ORDER BY object_name, position;
```

In the project schema run

```sql
VARIABLE rev VARCHAR2(64)
EXEC pkg_abany_public.get_availability_revision(:rev);
SELECT LENGTH(:rev) AS revision_length, fn_p6_restriction() AS current_policy FROM dual;
```

Expected revision length is 64. The function accepts an optional DATE and returns VARCHAR2: HOLIDAY, WEEKDAY or OPEN. It uses the Kigali date by default. The observed result on 17 December 2026 was WEEKDAY. The current result depends on the date. The revision is a hash of the latest availability audit ID, not an officer record.

## 3. Policy and audit

Read the existing employee decisions as the authorized schema

```sql
SELECT db_user, result, reason, COUNT(*) AS attempts
FROM p6_dml_audit WHERE db_user='ABANY_EMPLOYEE'
GROUP BY db_user, result, reason ORDER BY result, reason;
SELECT fn_p6_restriction() AS current_policy FROM dual;
```

One DENIED/WEEKDAY employee attempt was visible at the read-only check on 17 December 2026. Show actual current output and distinguish it from [historical native audit evidence](../../screenshots/phase6_07_native_audit.png). The locked ABANY_P6_TEST account must stay locked. The policy denies ordinary employee changes on weekdays and holidays. Obtain explicit owner authorization before any attempted DML, even a rolled-back statement, because the autonomous audit persists. If approved and the policy is currently restrictive, use the authorized ABANY_EMPLOYEE identity and the restricted draft view under the Phase VI test guide. A denied statement should produce ORA-20760; then query the audit as owner. If policy is OPEN or authorization is absent, demonstrate the function and existing audit only. Never change the clock or unlock accounts for the defence.

## 4. Live websites

1. At port 3001 sign in privately. Show the configured 06:00–18:00 and 18:00–06:00 hours and current coverage. Choose a staffed cell and view current-shift officers.
2. At port 3000 select the corresponding village and search. Explain the fictional name, separate national enquiries contact, scheduled-duty limitation and 112.
3. With explicit owner authorization for the availability change, report one synthetic officer unavailable using a credible demonstration reason. Search again immediately to confirm exclusion. Wait for the worker and search for the replacement, or show genuine fallback if no eligible replacement exists.
4. Restore the same report after the simulated return. Search again. Restoration cannot revive an ended assignment or override official eligibility. If mutation is not authorized, show the screens and existing acceptance evidence without saving a report.

## 5. Pipeline and questions

Show the student-drawn data_pipeline.png when ready. Explain each arrow using the [worksheet](../pipeline/README.md). Practise explaining 3NF, repeated names with distinct IDs, %TYPE, BULK COLLECT/FORALL, autonomous audit, least privilege, overnight boundaries, source freshness, replacement and the difference between scheduling and attendance. Show actual trace measurements from [TKPROF](../../trace/README.md), not invented timings.

Key locations are [operator API](../../plsql/upgrade/22_single_operator_api.sql), [overnight scheduling](../../plsql/upgrade/27_overnight_schedule.sql), [current public facade](../../plsql/upgrade/31_citizen_availability_revision.sql), [calendar policy](../../plsql/triggers/62_p6_policy.sql), [citizen server](../../innovation/citizen-web/server.js) and [operator server](../../innovation/citizen-web/tools/operator-server.js).
