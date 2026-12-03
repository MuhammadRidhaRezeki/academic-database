-- 09_attendance_rate.sql — students below the 75% minimum attendance per course
-- Usage: psql -U postgres -d academic_db -f queries/09_attendance_rate.sql
--
-- A student below 75% attendance in a course may not sit that course's exam
-- (campus rule), so this lists every student + course under the threshold,
-- worst attendance first. Uses v_attendance_rate (database/views.sql).
-- Late arrivals still count as attended — only absent and excused meetings
-- lower the rate.

SELECT
    nim,
    student_name,
    course_code,
    course_name,
    semester,
    meetings,
    attended,
    absent,
    attendance_rate_pct
FROM v_attendance_rate
WHERE below_75_pct
ORDER BY attendance_rate_pct, nim;
