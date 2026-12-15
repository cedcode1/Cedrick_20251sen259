-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Owner runs after creating tables/packages. Narrow, updatable view: no employee may touch live post/roster/approval data directly.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
CREATE OR REPLACE VIEW p6_employee_draft_posts AS
 SELECT post_id,post_label,home_village_id,enabled_flag FROM patrol_post
 WHERE enabled_flag='N' AND (
 (SYS_CONTEXT('USERENV','SESSION_USER')='ABANY_EMPLOYEE' AND SUBSTR(post_label,1,18)='P6 EMPLOYEE DRAFT ') OR
 (SYS_CONTEXT('USERENV','SESSION_USER')='ABANY_P6_TEST' AND SUBSTR(post_label,1,14)='P6 TEST DRAFT '))
 WITH CHECK OPTION CONSTRAINT ck_p6_employee_draft_posts;
-- Never grant underlying table DML or owner privileges to employees.
