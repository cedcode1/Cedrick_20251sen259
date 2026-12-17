> Historical execution instructions. Both genuine TKPROF outputs are already present. See [the Phase VI report](../docs/phase6_report.pdf) and [read-only checklist](../docs/phase6_evidence_checklist.md). Do not rerun trace workloads solely for screenshots.

# Phase VI SQL Trace and TKPROF — local execution
Status: PENDING_LOCAL_ORACLE. No fabricated trace outputs are included.

1. Stop the normal authority server during isolated evidence runs. Use two fresh SQL*Plus connections as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB, from repo root.
2. In the first session run @trace/01_trace_row.sql; in the second run @trace/02_trace_set.sql. Record each actual Default Trace File path. Each script traces 20 equivalent disabled synthetic drafts and rolls back the parent DML; audit attempts intentionally persist.
3. In Windows CMD on the Oracle machine, use the real trace paths and the Oracle Home tkprof.exe (both commands use identical formatting options):
```cmd
tkprof "ACTUAL_P6_ROW_TRACE_PATH.trc" "trace\p6_row_tkprof.txt" sys=no aggregate=yes sort=exeela,fchela,prsela
tkprof "ACTUAL_P6_SET_TRACE_PATH.trc" "trace\p6_set_tkprof.txt" sys=no aggregate=yes sort=exeela,fchela,prsela
```
4. Compare comparable SQL and totals for parse, execute and fetch counts/CPU/elapsed, rows and reads. Keep the actual formatted output, not a manually created example. Capture PDB identity and trace evidence in the owner's screenshots; include the measured comparison in docs/phase6_report.pdf.
5. If diagnostic path or TKPROF access is blocked, record the exact error and have the local authorized Oracle administrator resolve access. Do not invent traces or change the database clock.
