# Phase III genuine Oracle evidence

Student: IRAKOZE PEACE CEDRICK, 20251SEN259. Project: ABANYERONDO.

Oracle queries were executed on the owner's private local Oracle 21.3 installation on 8 December 2026. The owner captured the five query windows and supplied the EM Express home and tablespace browser screenshots. Image files are preserved without alteration. No images or query results were generated as substitute evidence.

| File | Evidence |
|---|---|
| 01_pdb_open.png | Correct PDB READ WRITE and saved state OPEN, timestamp |
| 02_admin_connection.png | Actual CEDRICK_ADMIN session in the correct PDB, timestamp |
| 03_tablespaces.png | Permanent datafile and temporary tempfile sizes, autoextend and maximums |
| 04_archive_mode.png | Replacement capture shows target PDB READ WRITE, ORCL ARCHIVELOG, available archived log and timestamp |
| 05_verify_output.png | Permanent NEXT growth, unlimited quotas and PDB port 5559 |
| 06_em_express.png | EM Express database home showing correct PDB, cedrick_admin and Oracle version |
| 08_em_tablespaces.png | EM Express Storage > Tablespaces shows the correct PDB, administrator and all three tablespaces |
| phase3_verification_output.txt | Full dictionary verification including temporary NEXT growth, defaults, DBA role, and separate direct administrator connection |
| phase3_admin_connection_output.txt | Earlier independent administrator login and port query |
| phase3_environment_output.txt | Initial preflight; target PDB absent and CDB in NOARCHIVELOG before setup |
| phase3_setup_output.txt | Genuine PDB, administrator and tablespace setup output |
| phase3_archive_change_output.txt | Authorized CDB restart, ARCHIVELOG change, automatic reopening and archived-log verification |
| phase3_archive_identity_output.txt | New read-only CDB archive check including the target PDB name and current timestamp |

**GUI storage evidence verified:** `08_em_tablespaces.png` shows all three tablespaces under the correct PDB. Its summary Max Size column displays UNLIMITED; the actual datafile/tempfile limits were rechecked through Oracle and remain 1024/500/500 MiB. Use the dictionary output for file-level limits.

**Lecturer brief reviewed:** all three pages of the Phase III database creation brief. Page 2 requires each submitted screenshot to show the PDB name. The replacement 04_archive_mode.png now shows TARGET_PDB and timestamp. 07_em_resources.png remains local supplementary material and is not included in the submission commit.

See [setup instructions](../database/setup/README.md) and [audit](../database/setup/PHASE3_AUDIT.md). Do not recreate this PDB or repeat the archive-mode change just to capture evidence.

## Phase V — PL/SQL evidence

The 16 SQL screenshots were reviewed and accepted. The historical Oracle output files and images are indexed in [Phase V documentation](../plsql/README.md) and [the evidence review](PHASE5_MANUAL_EVIDENCE.md). The old authority browser capture set is not tracked on main; the final single-operator workflow supersedes that interface.

## Phase VI — Advanced Programming and Auditing

Eleven genuine captures are included as phase6_01_compile.png through phase6_11_calendar_rules.png. See the [Phase VI report](../docs/phase6_report.pdf) and [capture checklist](../docs/phase6_evidence_checklist.md). The PDB identity is visible in captures 02, 03, 04 and 11. The other captures show selected output or the historical trace reports. The student reflection is included in the report.

## Phase VII innovation captures

The genuine final website captures are organized under [innovation/screenshots](../innovation/screenshots/). Earlier web captures and Oracle execution records in this folder remain historical evidence.
