# Phase VII defence practice — ABANYERONDO

**Study aid, not a live-defence record.** Use these prompts to rehearse in your own words. The answers describe documented implementation and recorded acceptance, not new observations. Use the [live defence runbook](LIVE_DEFENCE.md) for executable read-only examples and authorized demonstration steps.

## One-minute opening

Explain the problem of locating a scheduled local security contact when a citizen is in an unfamiliar area. Explain that ABANYERONDO uses an Oracle database, an administrative hierarchy, automatically generated duty shifts and a citizen search website. One operator manages reported availability exceptions; a worker seeks a replacement when eligible. Emphasize that names and personnel records are fictional academic data and scheduled duty does not establish physical presence.

## Questions to practise

| Question | Key points to explain in your own words |
|---|---|
| Why did you choose this project? | Citizens can search by location and find the scheduled local contact or an emergency fallback instead of relying on a static local phone list. |
| What data did you actually use? | The redistributed 2019 NISR-attributed list includes five provinces, 30 districts, 416 sectors, 2,142 cells and 14,816 villages (17,409 total administrative records). Personnel data is synthetic, including 25,958 fictional national profiles. Geography is a historical snapshot. |
| Why are village names not primary keys? | Different records may have the same name. Seven repeated-name groups represent 14 distinct records; stable IDs and foreign keys retain the distinctions. |
| What is normalization? Why 3NF? | Separate entities and store their attributes under their own primary keys; connect related tables with foreign keys. This reduces duplication, inconsistent updates and transitive dependencies. Open the actual ERD to point to examples. |
| Why use Oracle PL/SQL packages? | The specification defines callable contracts, while the body holds implementation and private validation. The database centralizes rules rather than trusting UI logic. Some original Phase V objects are archived; distinguish historical evidence from the final installed APIs. |
| Explain `%TYPE`, explicit cursors, BULK COLLECT and FORALL. | %TYPE derives the variable's datatype from a database column. An explicit cursor gives control over query rows. BULK COLLECT fetches multiple rows; FORALL submits repeated DML in bulk and reduces SQL/PLSQL context switching. Use the actual historical Phase V code if asked. |
| Which analytical functions were studied? | ROW_NUMBER numbers rows within a specified order, LAG reads a prior row, SUM can compute running totals over a window, and DENSE_RANK ranks tied values without leaving gaps. Consult [Phase V analytics](../../plsql/analytics/) for actual examples. |
| How do overnight duties work? | There are day and night 12-hour periods in Kigali time, 06:00–18:00 and 18:00–06:00 the following day. The scheduler targets two distinct eligible officers per cell and shift where staffing and current source data permit. |
| Why not require one operator to confirm everyone? | Manual confirmation of thousands of records would be impractical and could falsely imply personal knowledge of attendance. The final workflow uses automatic scheduling and exception reports. |
| What happens if an officer is unavailable? | An authorized operator reports the unavailability; fresh public searches exclude the officer and the worker seeks an eligible replacement. If none exists, the public interface must not fabricate a result and shows the fallback. Restoration does not revive an ended assignment or override official eligibility. |
| What does the availability revision procedure return? | `PKG_ABANY_PUBLIC.GET_AVAILABILITY_REVISION` returns a 64-character opaque revision hash using the latest availability audit ID. It lets the public layer detect a changed availability state without revealing the audit record. |
| What is the calendar policy and why audit? | `FN_P6_RESTRICTION` returns HOLIDAY, WEEKDAY or OPEN according to the applicable Kigali date. Ordinary employee writes are denied on weekdays and holidays. Restricted roles and audit records help enforce and investigate decisions. |
| Why use an autonomous audit? | Attempt logging has its own transaction and may remain even if the protected operation fails or the caller rolls back. An allowed attempt is not proof that a business change committed. Do not attempt DML without authorization; use existing audit records for read-only rehearsal. |
| What are the strongest results and limitations? | Recorded acceptance: 25,958 synthetic national profiles, 2,142 duty locations, zero invalid objects at observation and 29/29 JavaScript regression tests. The populated installation was exercised; isolated clean installation and full backup restoration are unverified. A real deployment would require authoritative fresh personnel data and authorized public contact channels. |

## Rehearsal sequence

1. Open the [repository README](../../README.md), [dataset card](../../data/dataset_card.md), [full ERD](../design/erd.png) and [original Phase I diagram](../Business_process/Business_Process_Diagram.pdf).
2. Start the existing Oracle PDB and both local websites using [the closure/startup guide](PHASE7_CLOSURE.md). Keep credentials private.
3. Use the runbook's SQL*Plus queries to verify the PDB identity, village count, installed procedure, policy function and existing audit records. Read the actual output rather than memorizing a fabricated result.
4. Show a real location search from the current citizen site, then the operator's duty hours and officer search. If explicitly authorized, report one synthetic officer unavailable, refresh the citizen search, observe a real replacement or fallback, restore the report, and refresh again.
5. Explain the eight stages using the [AI-assisted reference diagram](../pipeline/data_pipeline_reference.png). The lecturer requires you personally to draw the assessed pipeline; use the [worksheet](../pipeline/README.md) to make your own `data_pipeline.png`.
6. Review the [updated rehearsal PowerPoint](ABANYERONDO_Phase7_REHEARSAL_WITH_PIPELINE_REFERENCE.pptx). Replace slide 9 with your own drawing. Verify the genuine current screenshots and final filename. Submit through the course instructions.

Do not invent a result, change the system clock to force a policy condition, unlock the test account, run old migrations on the populated PDB, or claim that the demonstration or submission has already happened. Historical results remain available in the [acceptance record](../SINGLE_OPERATOR_ACCEPTANCE.md).
