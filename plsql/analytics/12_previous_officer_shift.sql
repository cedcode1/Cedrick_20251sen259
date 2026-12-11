-- File: 12_previous_officer_shift.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Window analysis 2: LAG (operational schedule)
-- Oracle 21c | Execute as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 190
SET PAGESIZE 120
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

-- Business question: did an officer receive an overlapping or back-to-back
-- assignment compared with the previous scheduled shift?
-- Decision: supervisors investigate overlaps and insufficient rest.
-- Empty result is expected if no operational shift fixtures are present.
WITH ordered AS (
 SELECT a.officer_id,a.assignment_id,sh.shift_start,sh.shift_end,
        LAG(sh.shift_end) OVER (
          PARTITION BY a.officer_id ORDER BY sh.shift_start,sh.shift_id
        ) AS previous_shift_end
 FROM duty_assignment a JOIN duty_shift sh ON sh.shift_id=a.shift_id
 WHERE a.assignment_status NOT IN ('CANCELLED','RELEASED')
)
SELECT officer_id,assignment_id,shift_start,shift_end,previous_shift_end,
 CASE WHEN previous_shift_end>shift_start THEN 'OVERLAP'
      WHEN previous_shift_end=shift_start THEN 'BACK_TO_BACK'
      ELSE 'NO_OVERLAP_DETECTED' END AS schedule_flag
FROM ordered ORDER BY officer_id,shift_start;
