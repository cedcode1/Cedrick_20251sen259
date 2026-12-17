# Phase VI — consolidated evidence checklist

The report already uses the existing Oracle policy records and both TKPROF reports. The reviewed main checkout contained no Phase VI screenshot PNGs. Reuse any genuine captures you already have before taking new ones. Keep passwords, connection secrets and personal data out of captures. Save new images in `screenshots/` using the names below. Do not overwrite historical evidence.

## Safe connection

From CMD, open SQL*Plus as the schema owner. Enter the password privately at its prompt.

```cmd
cd /d "C:\cedcode\Abanyerondo project"
sqlplus -L cedrick_admin@//localhost:1521/MON_20251SEN259_CEDRICK_AB_DB
```

In SQL*Plus run this first. Capture the PDB and time with the relevant output. These queries only read existing data. Use the clean main checkout instead if your local files differ.

```sql
SET LINESIZE 220
SET PAGESIZE 100
SELECT USER, SYS_CONTEXT('USERENV','CON_NAME') AS PDB, SYSTIMESTAMP FROM dual;
```

## Capture list

| Filename | Safe action | Expected result |
|---|---|---|
| `phase6_01_compile.png` | Query A | Selected Phase VI objects VALID; no rows in USER_ERRORS. |
| `phase6_02_holidays.png` | Query B | Six stored dates, including 2 January 2027. |
| `phase6_03_weekday.png` | Query C | Historical INSERT, UPDATE and DELETE denied for 15 December. |
| `phase6_04_weekend_holiday.png` | Query D | Historical 19 December ALLOWED; 2 January INSERT DENIED. |
| `phase6_05_audit.png` | Query C and D with audit IDs | User, attempt time, policy day and result remain in the log after the original rollback. |
| `phase6_06_privileges.png` | Query E as an authorized PDB audit administrator | Employee has only draft-view permissions and sequence access; test account LOCKED. |
| `phase6_07_native_audit.png` | Query F as an authorized PDB audit administrator | Existing failed UPDATE records and numeric return codes. |
| `phase6_08_row_tkprof.png` | Open `trace/p6_row_tkprof.txt` in Notepad, show trace path and INSERT call table | 20 main INSERT executions. |
| `phase6_09_set_tkprof.png` | Open `trace/p6_set_tkprof.txt` in Notepad, show trace path and INSERT SELECT call table | 1 main INSERT execution, 20 rows. |
| `phase6_10_injection.png` | Use the read-only HTTP checks below | Invalid level gets 400; valid request gets 200 and three Kigali districts. |
| `phase6_11_calendar_rules.png` | Query G | WEEKDAY, OPEN, HOLIDAY and January rollover. |

For each screenshot use Win+Shift+S, capture the relevant output, paste into Paint and save as PNG. If a result does not fit, use an additional numbered image. Include the PDB identity query beside SQL output where possible. For TKPROF, retain the trace path and capture the PDB identity separately using the connection query above. Do not label a newly captured read-only query as a new DML test.

### Query A — compilation

```sql
SELECT object_name,object_type,status FROM user_objects
WHERE object_name LIKE '%P6%' OR object_name='HOLIDAYS'
ORDER BY object_type,object_name;
SELECT name,type,line,position,text FROM user_errors
WHERE name LIKE '%P6%' ORDER BY name,sequence;
```

### Query B — stored holidays

```sql
SELECT TO_CHAR(holiday_date,'YYYY-MM-DD') AS holiday_date,holiday_name
FROM holidays ORDER BY holiday_date;
```

### Query C — historical weekday decisions

```sql
SELECT audit_id,db_user,TO_CHAR(attempted_at,'YYYY-MM-DD HH24:MI:SS') AS attempted,
       TO_CHAR(policy_day,'YYYY-MM-DD') AS policy_day,table_name,operation,result,reason
FROM p6_dml_audit WHERE db_user='ABANY_P6_TEST'
AND policy_day=DATE '2026-12-15' ORDER BY audit_id;
```

### Query D — historical weekend and holiday decisions

```sql
SELECT audit_id,db_user,policy_day,table_name,operation,result,reason,affected_rows
FROM p6_dml_audit WHERE db_user='ABANY_P6_TEST'
AND policy_day IN (DATE '2026-12-19',DATE '2027-01-02') ORDER BY audit_id;
```

### Query E — privileges and account status

Only an authorized PDB administrator should use this connection. If unavailable, retain the report’s recorded results and mark the capture pending.

```cmd
sqlplus -L / as sysdba
```

```sql
ALTER SESSION SET CONTAINER=MON_20251SEN259_CEDRICK_AB_DB;
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS PDB, SYSTIMESTAMP FROM dual;
SELECT username,account_status FROM dba_users
WHERE username IN ('ABANY_EMPLOYEE','ABANY_P6_TEST') ORDER BY username;
SELECT grantee,table_name,privilege FROM dba_tab_privs
WHERE grantee IN ('ABANY_EMPLOYEE','ABANY_P6_TEST')
ORDER BY grantee,table_name,privilege;
```

### Query F — native audit

In the same authorized PDB administrator session:

```sql
SELECT event_timestamp,dbusername,object_schema,object_name,action_name,
       return_code,unified_audit_policies
FROM unified_audit_trail
WHERE dbusername='ABANY_EMPLOYEE' AND return_code<>0
AND unified_audit_policies LIKE '%P6_EMP_FAILED_DML%'
ORDER BY event_timestamp DESC FETCH FIRST 10 ROWS ONLY;
```

The inspected records included failed UPDATEs on OFFICER_REFERENCE with return code 2004. This code alone does not prove a privilege denial. Do not generate new failures or unlock the test account for a screenshot.

### Query G — calendar evaluation

Back in the schema-owner session:

```sql
SELECT fn_p6_restriction(DATE '2026-12-15') AS weekday,
       fn_p6_restriction(DATE '2026-12-19') AS weekend,
       fn_p6_restriction(DATE '2027-01-02') AS holiday FROM dual;
SELECT TO_CHAR(TRUNC(TRUNC(DATE '2026-12-31','MM')+32,'MM'),
       'YYYY-MM-DD') AS next_month FROM dual;
```

### Read-only HTTP check

With the existing citizen server already running on port 3000, use CMD:

```cmd
curl.exe -i "http://127.0.0.1:3000/location-options?level=district%27%20OR%20%271%27%3D%271&parent=province-umujyi-wa-kigali"
curl.exe -i "http://127.0.0.1:3000/location-options?level=district&parent=province-umujyi-wa-kigali"
```

These GET requests check the level allowlist and a valid lookup. The historical integration test also covered an invalid search key. Its recorded PASS is in `docs/phase6_automated_acceptance.md`. If the server is unavailable, mark this capture pending. Do not rerun the historical POST or write tests just for evidence.

## Complete the report

Supply your own answer to question 8: what worked, what was difficult, and what you would improve. Add genuine screenshots to the report before academic submission. The current PDF contains labelled transcriptions of existing records and trace results. No new screenshots or personal reflection have been invented.

Do not run `tests/phase6/02_employee_session.sql`, the old trace scripts, the removed `P6_UPCOMING_HOLIDAYS` view, or account provisioning scripts against the populated final PDB. The locked account can remain locked. Historical evidence is sufficient for the documented technical review.
