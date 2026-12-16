# Final live defence — student rehearsal runbook

Identity: IRAKOZE PEACE CEDRICK | 20251SEN259 | Monday Group I | ABANYERONDO. The lecturer's required order is repository → PDB → procedure/function → denial + audit → live innovation → pipeline + defence. No screenshot, generated picture or mock response substitutes for live execution.

## Preparation
- Complete the local Phase VI handoff, including genuine TKPROF output and role tests. Use a recoverable backup and the existing Oracle service; do not change the system clock. Record actual working checkout/commit, node version and PDB.
- Rehearse on a controlled small synthetic dataset before permanently importing the national practice file. Existing regression tests assume empty operational data. Do not start overlapping recovery workers on the same database during outage tests.
- Keep both sites running for the demonstration, and have separate SQL*Plus connections for owner and ordinary employee/test account. Passwords remain private. Use the accepted Phase V screenshot guide to prepare the controlled scenario; do not fabricate presence.
- If actual local results differ from earlier evidence, show the actual result and explain the limitation.

## 1. Repository
Open the final README, dataset card, published Phase I diagram, Phase II/IV ERD, procedures/functions, audit scripts, trace outputs and owner-drawn pipeline. Explain synthetic versus geographic data, and the source edition.

## 2. PDB
In owner SQL*Plus:
```sql
SELECT USER, SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, SYSTIMESTAMP FROM dual;
SELECT COUNT(*) AS villages FROM village;
```
Expected geography baseline 14,816 villages, not a result to hardcode. Show actual identity.

## 3. Procedure and function
Use the tested `@tests/phase5/01_normal_and_citizen_acceptance.sql` before national load; it demonstrates PR_P5_ENROLL_ONE (IN, OUT, IN OUT), the eligibility function and other verified workflows with rollback. Show actual data before rollback using the isolated walkthrough below; explain why PL/SQL controls eligibility. Never rerun baseline scripts against populated production/demo data without checking their assumptions.

```sql
SET SERVEROUTPUT ON
DECLARE
  v_tag VARCHAR2(30) := SUBSTR(RAWTOHEX(SYS_GUID()),1,12);
  v_source VARCHAR2(50) := 'P5_DEMO_DEFENCE_'||v_tag;
  v_alias VARCHAR2(100) := '  SYNTHETIC DEFENCE '||v_tag||'  ';
  v_id NUMBER;
  v_stored_alias VARCHAR2(100);
BEGIN
  SAVEPOINT defence_demo;
  INSERT INTO personnel_source(source_code,source_label)
    VALUES(v_source,'SYNTHETIC defence');
  pr_p5_enroll_one(v_source,'OFFICER_'||v_tag,v_alias,
    'village-11010102','ENROL_'||v_tag,SYSTIMESTAMP,v_id);
  SELECT public_alias INTO v_stored_alias FROM officer_reference WHERE officer_id=v_id;
  DBMS_OUTPUT.PUT_LINE('Actual officer ID: '||v_id||', alias: '||v_stored_alias);
  DBMS_OUTPUT.PUT_LINE('Eligibility: '||fn_p5_officer_eligible(v_id));
  ROLLBACK TO defence_demo;
EXCEPTION WHEN OTHERS THEN ROLLBACK TO defence_demo; RAISE;
END;
/
```
This is a rehearsal snippet, not executed evidence. Verify actual output locally, including the package's freshness rules. The policy-attempt audit intentionally persists even when the business fixture rolls back.

## 4. Security and audit
Execute Phase VI owner calendar and isolated employee scripts in tests/phase6/README.md order. Ordinary employee real date is not overridden. On a weekday show the actual denied statement, then as owner show the DENIED audit row. For deterministic holiday/weekend use only the authorized isolated ABANY_P6_TEST session. Explain autonomous audit vs business rollback; show ordinary employee cannot set clock or directly change officer table. Run the actual HTTP injection test and show bound values / identifier allowlist in server.js. Show admin cannot approve/confirm a duty; the supervisor must do it.

## 5. Innovation (live)
Open authority port 3001 → staff records / signed small practice import (or prepared controlled roster) → configure location and coverage → define duty → proposal. Open citizen port 3000 for the same selected village; verify no contact until required supervisor decisions and presence. Supervisor confirms current duty and approved channel; refresh citizen search to show actual verified synthetic contact. Demonstrate release or the tested recovery scenario and fallback. Save home explicitly and search another area without overwriting it. If national dataset is used, show the actual coverage query rather than asserting all 25,958 are visible or on duty. Never show real personal numbers.

## 6. Pipeline and defence
Open slide 9 with your own exported pipeline. Walk every stage and point to corresponding code. Explain source age, repeated names, caller-controlled transactions, eligibility versus attendance, audit persistence, and measured trace differences. Finish with actual challenges and bounded future work. If a result is not verified, say so.

## Likely questions to practise
- Why a PDB, and why separate tablespaces? Show actual environment.
- Why not merge two villages with the same name? Different IDs; review flags.
- Why are business rules in PL/SQL? Every permitted client follows one database contract.
- Explain IN OUT alias and OUT generated ID, cursor/BULK COLLECT/FORALL and rollback.
- Why can't a proposed duty be shown? Eligibility, active attendance, approved contact, coverage and freshness.
- Why does an autonomous audit survive rollback? Its independent transaction; ALLOWED is permission, not business commit.
- How do you test a weekend without changing the OS clock? Isolated test principal, session state, no ordinary employee override.
- Why do two traces differ? Use real parse/execute/fetch counts and timings from TKPROF, not guesses.
- Why is the national roster synthetic? No actual authority personnel obtained; prototype only.
- What if the lecturer treats authority staff as employees? Explain documented role scope; show actual enforced employee path, do not pretend the brief explicitly defines this distinction.
# Current single-operator demonstration

Open the citizen site on port 3000 and the operator site on port 3001. Sign in with the private operator website password. Show the configured daily hours and actual coverage counters. Select a province, district, sector and cell to find a scheduled officer. Explain how a credible unavailability report hides the officer from new searches and triggers replacement processing. Restore the hold only after a credible return report. Show the citizen result and the 112 fallback. Scheduled duty does not establish physical presence. Historical attendance evidence belongs to the earlier phases.

