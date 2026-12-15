-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Official Gazette Special 21 October 2022, Presidential Order 062/01, arts 27-28.
-- Seed the current and upcoming calendar months as of 15 December 2026.
-- Keep historical dates. Owner must maintain future confirmed holidays, including official announcements.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
MERGE INTO holidays h USING (
 SELECT DATE '2026-12-25' d,'Christmas Day' n FROM dual UNION ALL
 SELECT DATE '2026-12-26','Boxing Day' FROM dual UNION ALL
 SELECT DATE '2026-12-28','Boxing Day observed (Art. 28)' FROM dual UNION ALL
 SELECT DATE '2027-01-01','New Year''s Day' FROM dual UNION ALL
 SELECT DATE '2027-01-02','Day after New Year''s Day' FROM dual UNION ALL
 SELECT DATE '2027-01-04','New Year holiday observed (Art. 28)' FROM dual
) s ON (h.holiday_date=s.d)
WHEN NOT MATCHED THEN INSERT(holiday_date,holiday_name,source_note)
 VALUES(s.d,s.n,'Presidential Order 062/01 of 19/10/2022, Arts 27-28, Gazette 21/10/2022; verify later official announcements.');
COMMIT;
CREATE OR REPLACE VIEW p6_upcoming_holidays AS
 SELECT holiday_date,holiday_name,source_note FROM holidays
 WHERE holiday_date>=TRUNC(TRUNC(CAST(SYSTIMESTAMP AT TIME ZONE 'Africa/Kigali' AS DATE),'MM')+32,'MM')
 AND holiday_date<TRUNC(TRUNC(TRUNC(CAST(SYSTIMESTAMP AT TIME ZONE 'Africa/Kigali' AS DATE),'MM')+32,'MM')+32,'MM');
