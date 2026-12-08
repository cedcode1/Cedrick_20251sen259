# Phase III quality audit - 8 December 2026

Student: IRAKOZE PEACE CEDRICK | 20251SEN259 | Monday Group I.
Project: ABANYERONDO: Community Security Availability and Emergency Assistance System.

Scope: the requirements supplied by the owner and the actual Oracle execution/evidence. The lecturer source docs/Phase3_Database_Creation.pdf has now been read and all three rendered pages inspected. Remaining issues are identified below.

| Requirement | Status | Evidence / limitation |
|---|---|---|
| PDB created with correct naming pattern | PASS | Owner chose CEDRICK and mon; mon_20251sen259_cedrick_ab_db is 30 characters, begins with a letter and contains only lowercase letters, digits and underscores; PDF page 1 permits shortening the project component |
| PDB opened successfully | PASS | 01_pdb_open.png; verification output: READ WRITE, unrestricted |
| PDB open state saved | PASS | Saved OPEN state; actual CDB restart automatically reopened it |
| Administrator created correctly | PASS | CEDRICK_ADMIN, OPEN account; setup and verification output |
| DBA privileges inside PDB | PASS | DBA_ROLE_PRIVS row in verification output |
| Administrator connection verified | PASS | Separate real service login; 02_admin_connection.png and appended session identity |
| Data tablespace | PASS | 100 MiB, AUTOEXTEND YES, NEXT 10 MiB, MAX 1024 MiB |
| Index tablespace | PASS | 50 MiB, AUTOEXTEND YES, NEXT 10 MiB, MAX 500 MiB |
| Temporary tablespace | PASS | 50 MiB, AUTOEXTEND YES, NEXT 10 MiB, MAX 500 MiB; DBA_TEMP_FILES queried |
| Administrator default / temporary tablespaces | PASS | ABANY_DATA / ABANY_TEMP in DBA_USERS |
| Unlimited quotas | PASS | MAX_BYTES = -1 for both permanent tablespaces |
| Archive mode checked | PASS | Initial NOARCHIVELOG and final ARCHIVELOG output preserved |
| CDB/PDB archive logging explanation | PASS | 04_archive_log.sql explains shared CDB redo stream |
| Local-only ARCHIVELOG procedure | PASS | Owner confirmed private local ORCL and explicitly authorized recovery configuration/restart; 4 GiB recovery area and disk space checked; archived log produced |
| EM Express / SQL Developer management verification | PASS | Port 5559 query; owner-supplied EM Express home shows correct PDB and cedrick_admin |
| Verification queries executed | PASS | phase3_verification_output.txt; post-restart read-only status rechecked |
| Genuine screenshots captured | PASS | Five readable Oracle query captures and EM Express home/tablespace captures, inspected without alteration; replacement archive capture includes PDB identity and timestamp |
| Genuine query output saved | PASS | Six genuine text-output files in screenshots/ |
| SQL names and organization | PASS | 01 through 06 in database/setup/; 06 separately verifies direct administrator login |
| Student and project information in every setup SQL script | PASS | Headers in all six setup scripts |
| GitHub updated successfully | PASS | Published to main through the authorized GitHub connector; remote head verified at https://github.com/cedcode1/Cedrick_20251sen259/commit/ede974ccb81689474cea345cf90bd76c99e6c864 |
| GUI tablespace evidence | PASS | 08_em_tablespaces.png shows all three tablespaces, correct PDB and administrator; file-level limits separately rechecked through Oracle |
| Complete lecturer rubric / naming comparison | PASS | All three pages read and rendered; page 1 permits project-name shortening; page 2 screenshot identity requirement identified |
| Every submitted screenshot identifies the PDB | PASS | Replacement 04_archive_mode.png shows TARGET_PDB, READ WRITE, ORCL ARCHIVELOG and timestamp; resource-only 07 capture excluded from submission |

## Operational notes

The original root management port remains 5500; the new PDB port is 5559. Root-wide OMF remained unset; the new PDB uses its own managed-file destination. Existing PDBs were not deleted or recreated. A normal restart demonstrated automatic reopening of the saved PDBs; ORCLPDB remained mounted as before.

No RMAN backups were recorded during preflight, and this work did not create a backup. ARCHIVELOG enablement and successful archiving are distinct from having a recoverable database backup.

The five console screenshots show actual Oracle output from SQL*Plus executed in visible PowerShell windows. Their explanatory footer is capture-script text, not an Oracle assertion; database findings come from the queries and the preserved SQL output. 07_em_resources.png is a supplementary home-page view, not GUI tablespace evidence.

## Overall status

Live PDB setup, restart behavior, query evidence and EM Express administrator login are verified. All database configuration and evidence requirements in the supplied lecturer PDF are verified. GUI tablespace evidence and lecturer-PDF review are complete. The replacement archive screenshot includes PDB identity. The supplementary resource-only image is excluded from submission. Repository publication is verified. All checklist items PASS. The GitHub connector published the exact approved file tree after local HTTPS credentials were rejected; the original local commit is preserved.
