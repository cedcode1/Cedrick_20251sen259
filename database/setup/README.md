# Phase III - ABANYERONDO Oracle PDB creation

**Status: live database configuration verified on 8 December 2026; genuine query and EM Express screenshots captured.** The lecturer PDF has been reviewed and GUI tablespace evidence verified. The replacement archive screenshot includes the PDB name and timestamp. The owner approved publication to main, which has been completed and verified. All Phase III audit items PASS. See [the final audit](PHASE3_AUDIT.md).

## Verified environment and naming

- Student: IRAKOZE PEACE CEDRICK, 20251SEN259; Monday Group I.
- Windows 10 Pro 22H2; Oracle Database 21c Enterprise Edition 21.3.0.0.0.
- Private local CDB: `ORCL`; SQL*Plus, SQLcl and listener available; local Windows SYSDBA authentication verified.
- Owner confirmed `cedrick` and `mon` on 8 December 2026. PDB: `mon_20251sen259_cedrick_ab_db` (30 characters). Project component shortened to `ab` to meet the length limit. Administrator: `cedrick_admin`.
- Unquoted Oracle identifiers appear in uppercase in catalog output.
- Two user-created PDBs existed before this setup; this PDB is the third. Existing PDBs were preserved.
- CDB-wide OMF was unset. Script 01 now accepts an existing authorized directory and uses `CREATE_FILE_DEST` to enable OMF for this PDB alone. No CDB-wide file destination was changed.

## Results confirmed by Oracle

| Check | Observed result |
|---|---|
| PDB open mode | READ WRITE, unrestricted |
| Saved open state | OPEN; automatic reopening confirmed through an actual CDB restart |
| Administrator | CEDRICK_ADMIN, OPEN account, DBA role inside the PDB |
| Independent administrator login | Correct session user, PDB and timestamp returned through the PDB service |
| Data tablespace | ABANY_DATA: 100 MiB, AUTOEXTEND YES, NEXT 10 MiB, MAX 1024 MiB |
| Index tablespace | ABANY_IDX: 50 MiB, AUTOEXTEND YES, NEXT 10 MiB, MAX 500 MiB |
| Temporary tablespace | ABANY_TEMP: 50 MiB, AUTOEXTEND YES, NEXT 10 MiB, MAX 500 MiB |
| Administrator defaults | ABANY_DATA / ABANY_TEMP |
| Quotas | MAX_BYTES = -1 on ABANY_DATA and ABANY_IDX |
| CDB logging | ARCHIVELOG; one available archived log verified after a forced log switch |
| Recovery configuration | 4 GiB recovery area; no RMAN backup was created by this work |
| Management | PDB HTTPS port 5559; owner screenshot shows successful EM Express login as cedrick_admin to the correct PDB |

ARCHIVELOG applies to the whole CDB because PDBs share the CDB redo stream. The owner confirmed this was a private local installation and explicitly approved recovery configuration and the CDB restart. Disk space was checked before the change. The existing IR_PDB_20251SEN259 reopened to its prior READ WRITE state; ORCLPDB remained MOUNTED. Script 04 remains a safe read-only check with the disruptive procedure commented out.

## Scripts and safe reuse

Do not rerun 01 or 03 on this completed installation: they create objects that already exist. No password is stored in these SQL files.

| Script | Purpose |
|---|---|
| 01_create_pdb.sql | One-time PDB creation, PDB-only OMF, open and save state; hidden password prompt |
| 02_create_user.sql | Grant PDB DBA role, unlock account and request EM Express port |
| 03_tablespaces.sql | One-time tablespace creation, assignments and unlimited quotas |
| 04_archive_log.sql | Check CDB logging and recovery settings; local-only procedure retained as comments |
| 05_verify.sql | Read-only SYSDBA verification; replaces screenshots/phase3_verification_output.txt |
| 06_admin_connection.sql | Direct administrator login using hidden prompt; appends actual session identity to the verification output |

Run verification from the repository root:

```text
sqlplus / as sysdba
@database/setup/05_verify.sql
exit
sqlplus -L /nolog
@database/setup/06_admin_connection.sql
```

Script 06 prompts for the verified local host, port and PDB service, then the password. Enter these privately; do not place credentials in screenshots, shell history or GitHub. Run 06 after 05 so its connection evidence remains appended.

## Evidence and final checks

See [screenshots/README.md](../../screenshots/README.md) for the evidence index. The original query output is preserved, including the preflight NOARCHIVELOG state and the subsequent authorized change; these represent different points in time.

The browser certificate warning was handled manually by the owner. The received EM Express home and Storage > Tablespaces screenshots confirm the correct PDB and administrator. The GUI summary displays UNLIMITED in its Max Size column; file-level dictionary queries were rerun and confirm the required 1024/500/500 MiB caps.

The lecturer source `docs/Phase3_Database_Creation.pdf` was reviewed in full, including all three rendered pages. Page 1 explicitly permits shortening the project name to fit the 30-character naming rule. Page 2 requires each submitted screenshot to show the PDB name. The replacement archive screenshot shows both the target PDB and ORCL archive mode with a timestamp. A new genuine spooled archive check already includes the PDB name and timestamp. The resource-only browser capture is supplementary and is excluded from the required submission evidence because it omits PDB identity.

All six assignment tasks are implemented and supported by real query output. Database configuration and required evidence checks are complete. The owner explicitly approved publication to main; the published evidence commit and PASS status are recorded in the audit. The source PDF and later-phase assignment PDFs are left as owner-provided local reference files; no later-phase work is included.
