# Phase III - ABANYERONDO Oracle PDB creation

**Current status: CODE PREPARED / LIVE ORACLE EXECUTION NOT VERIFIED / SCREENSHOTS MANUAL_OWNER_PENDING.** These scripts have **not** been executed against an Oracle database in this session. Do not treat GitHub scripts as proof the PDB exists.

## Naming decisions

| Requirement | Value |
|---|---|
| Student | IRAKOZE PEACE CEDRICK, 20251SEN259 |
| Group | Monday Group I, abbreviation `mon` |
| Oracle PDB name | `mon_20251sen259_peace_abany_db` (exactly 30 lowercase characters) |
| PDB administrator | `peace_admin` |
| Lab-only password | Your first name, assumed `peace`, entered via hidden prompt in 01 |
| Data tablespace | `abany_data`: 100M, autoextend 10M, max 1G |
| Index tablespace | `abany_idx`: 50M, autoextend 10M, max 500M |
| Temporary tablespace | `abany_temp`: 50M, autoextend 10M, max 500M |
| EM Express HTTPS port | 5559 (last 2 digits of ID = 59) |

**Confirm the first name before running:** This design assumes **PEACE** from the registered full name IRAKOZE PEACE CEDRICK. If the lecturer considers **CEDRICK** the first name, choose a consistent shorter PDB name and `cedrick_admin` *before* executing script 01. Password = first name is a lab-only convention; do not use it in real systems. Oracle catalog views typically display unquoted identifiers in UPPERCASE.

## Preflight

1. Use an **authorized local Oracle multitenant CDB** with SYSDBA access. Shared lab servers require instructor/DBA authorization.
2. Check `SHOW CON_NAME` = `CDB$ROOT` and `SHOW PARAMETER db_create_file_dest`. These scripts require **Oracle Managed Files (OMF)** to place datafiles without assuming your Windows/Linux directory. If OMF is not configured, script 01 stops; configure an approved local destination or adapt the DDL to your installation rather than guessing a path.
3. Confirm the Oracle listener, available disk space and that the current installation allows another PDB. Do not execute any script blindly against a shared or production database.

## Run in order

From the repository working directory, using **SQL*Plus** (or SQLcl) as SYSDBA:

```text
sqlplus / as sysdba
@database/setup/01_create_pdb.sql
@database/setup/02_create_user.sql
@database/setup/03_tablespaces.sql
@database/setup/04_archive_log.sql
@database/setup/05_verify.sql
```

- **01** creates the PDB and PDB admin, opens it READ WRITE and saves its open state. Prompts for the lab password without publishing it. Do not rerun after success.
- **02** grants `DBA` inside the PDB and attempts to configure HTTPS port 5559. If EM Express is unavailable, use the lecturer-approved SQL Developer DBA panel; a warning is *not* proof the port was configured.
- **03** creates the exact three tablespaces, default/temporary tablespaces, and both unlimited quotas. Do not rerun after success.
- **04** safely checks CDB logging mode. It includes the required **LOCAL-ONLY** manual ARCHIVELOG enabling steps as comments. Never execute `SHUTDOWN` or change ARCHIVELOG on a shared lab CDB. Confirm backup/archive destinations and space on your local installation before enabling it.
- **05** queries the real PDB, role, tablespaces (sizes, next growth, maximum), archive mode and HTTPS port and writes `phase3_verification_output.txt` to your local working directory.

## Required genuine owner evidence - upload into screenshots/

1. `01_pdb_open.png`: `v$pdbs` output showing this PDB is `READ WRITE`, with time and name.
2. `02_admin_connection.png`: **connect as `peace_admin` to the PDB service**, and run:

   ```sql
   SELECT USER AS connected_user,
          SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
          TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS captured_at
   FROM dual;
   ```

   Screenshot MUST show that the connected user is `PEACE_ADMIN`, not `SYS`. For a typical local listener the service may be `localhost:1521/mon_20251sen259_peace_abany_db`, but verify your actual listener/service rather than assuming it.
3. `03_tablespaces.png`: EM Express `https://localhost:5559/em` if supported, or SQL Developer **DBA -> Storage -> Tablespaces**, showing PDB identity and the three tablespaces. You may need multiple screenshots for all fields.
4. `04_archive_mode.png`: Query showing the **CDB** `v$database.log_mode`, not a made-up PDB-specific setting.
5. `05_verify_output.png` and `phase3_verification_output.txt`: actual output from 05, showing sizes, autoextend, max sizes, quotas, role and timestamp.

**Expected target configuration (not claimed results):** PDB open `READ WRITE`, saved state `OPEN`, DBA role granted, default `ABANY_DATA`, temporary `ABANY_TEMP`; sizes 100M/50M/50M, autoextend YES, NEXT 10M, max 1024M/500M/500M; port 5559 if EM Express exists. Archive mode must be reported as it actually is; enable on **your own local** CDB if required.

Never use fabricated screenshots or claim manual PASS until you have run the scripts. Oracle docs: [CREATE PLUGGABLE DATABASE](https://docs.oracle.com/en/database/oracle/oracle-database/19/sqlrf/CREATE-PLUGGABLE-DATABASE.html), [CDB and PDB EM Express ports](https://docs.oracle.com/en/database/oracle/oracle-database/19/multi/creating-and-configuring-a-cdb.html).
