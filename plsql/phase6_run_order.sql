-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Owner: run from repository root, after backup. No recreation or unrelated migration.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON SIZE UNLIMITED
@plsql/triggers/60_p6_schema.sql
@plsql/triggers/61_p6_holidays.sql
@plsql/triggers/62_p6_policy.sql
@plsql/triggers/63_p6_triggers.sql
@plsql/triggers/64_p6_employee_view.sql
@tests/phase6/00_verify_objects.sql
PROMPT Install source completed; separately provision restricted accounts and audit policy, then execute acceptance.
