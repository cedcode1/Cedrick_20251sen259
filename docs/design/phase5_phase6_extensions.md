# Phase V and VI extension dictionary
The original Phase IV ERD and dictionary remain intact (20 permanent application tables and 26 original FKs). This is an appendix based on committed migration source, not a claim of live compilation. Five Phase V permanent additions; one GTT; two Phase VI permanent additions. See exact DDL in plsql/upgrade/15_roster_schema.sql, 16_workflow_schema.sql and plsql/triggers/60_p6_schema.sql.

| Entity | Key / relationships | Main attributes and purpose |
|---|---|---|
| PERSONNEL_ROSTER_DOCUMENT | PK source_code + document_id; FK PERSONNEL_SOURCE | effective_at, imported_at, officer_count, absent_count, imported_by, JSON payload CLOB. Full source snapshot ledger. |
| P5_OPER_LOCK | PK mutex_id = 1 | min_rest_minutes (0–1440), transaction serialization and academic rest setting. |
| P5_PLAN_TARGET | PK shift_id + post_id; FK DUTY_SHIFT, PATROL_POST, AUTHORITY_USER | created_by, created_at; explicit intended post/shift coverage, including uncovered target. |
| P5_FEED_EVENT | PK source_code + message_id; FK PERSONNEL_SOURCE | external_ref, event_kind, effective_at, occurred_at, received_at, state, detail, payload, received_by; event inbox and future changes. |
| P5_WORKFLOW_AUDIT | PK audit_id | actor_login, action_kind, object_ref, detail, recorded_at; operational history. |
| P5_SEARCH_RESULT | GTT, ON COMMIT DELETE ROWS | post/contact IDs and labels, value/channel, last_verified_at, aliases, earliest_shift_end, known_valid_until; consistent result snapshot. |
| HOLIDAYS | PK holiday_date | holiday_name, source_note; actual dates at midnight. |
| P6_DML_AUDIT | PK audit_id identity | db_user, attempted_at, policy_day, table_name, operation, result, reason, affected_rows; durable policy attempt record. |

OFFICER_REFERENCE additions: roster_present_flag (Y/N, default Y), pending_effective_at (timestamp with time zone). Both feed state and roster presence participate in eligibility. No changes to original geographic IDs. P6 employee draft view is not a new table. Verify exact final definitions and constraints from actual USER_TAB_COLUMNS/USER_CONSTRAINTS after local migration.

This is the historical Phase V/VI extension dictionary. The final single-operator migration adds further fields. See plsql/upgrade/21_single_operator_schema.sql and the final acceptance document for the current implementation.
