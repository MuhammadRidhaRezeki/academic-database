-- academic-database — stored procedures
-- Grade entry helpers: turn a numeric score into a letter grade and record
-- it, with validation and safe re-entry (re-running a call corrects the
-- grade instead of duplicating the row).
--
-- Run after database/schema.sql, database/seed.sql and database/views.sql:
--   psql -U postgres -d academic_db -f database/procedures.sql
--
-- Grade scale (Indonesian system, same as docs/erd.md):
--   A 85–100 | AB 80–84 | B 75–79 | BC 70–74 | C 60–69 | D 50–59 | E 0–49

-- ---------------------------------------------------------------------------
-- score_to_grade: numeric score -> letter grade
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION score_to_grade(p_score NUMERIC)
RETURNS CHAR(2)
LANGUAGE sql IMMUTABLE AS
$$
    SELECT CASE
        WHEN p_score >= 85 THEN 'A'
        WHEN p_score >= 80 THEN 'AB'
        WHEN p_score >= 75 THEN 'B'
        WHEN p_score >= 70 THEN 'BC'
        WHEN p_score >= 60 THEN 'C'
        WHEN p_score >= 50 THEN 'D'
        ELSE 'E'
    END;
$$;

COMMENT ON FUNCTION score_to_grade(NUMERIC) IS 'Maps a 0–100 score to its Indonesian letter grade (A = 85+, E = below 50).';

-- ---------------------------------------------------------------------------
-- insert_grade: record one grade, or correct it if it already exists
--
--   SELECT * FROM insert_grade('202301007', 'TI201', '2023/2024 Genap', 88);
--
-- Looks the student up by NIM and the course by code, so callers never need
-- internal ids. The letter grade is derived from the score, so the stored
-- grade can never disagree with the scale in docs/erd.md. If the student
-- already has a grade for that course in that semester, the row is updated
-- in place (the UNIQUE (student_id, course_id, semester) constraint makes
-- a duplicate impossible). Raises an exception for an out-of-range score
-- or an unknown NIM / course code. Returns the enrollment row written.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION insert_grade(
    p_nim         VARCHAR(12),
    p_course_code VARCHAR(10),
    p_semester    VARCHAR(20),
    p_score       NUMERIC(5,2)
)
RETURNS enrollments
LANGUAGE plpgsql AS
$$
DECLARE
    v_student_id INTEGER;
    v_course_id  INTEGER;
    v_row        enrollments%ROWTYPE;
BEGIN
    IF p_score < 0 OR p_score > 100 THEN
        RAISE EXCEPTION 'score must be between 0 and 100 (got %)', p_score;
    END IF;

    SELECT id INTO v_student_id FROM students WHERE nim = p_nim;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'no student with NIM %', p_nim;
    END IF;

    SELECT id INTO v_course_id FROM courses WHERE code = p_course_code;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'no course with code %', p_course_code;
    END IF;

    INSERT INTO enrollments (student_id, course_id, semester, score, grade)
    VALUES (v_student_id, v_course_id, p_semester, p_score, score_to_grade(p_score))
    ON CONFLICT (student_id, course_id, semester)
    DO UPDATE SET score = EXCLUDED.score,
                  grade = EXCLUDED.grade
    RETURNING * INTO v_row;

    RETURN v_row;
END;
$$;

COMMENT ON FUNCTION insert_grade(VARCHAR, VARCHAR, VARCHAR, NUMERIC) IS 'Records one grade by NIM + course code (score 0–100, grade derived from the score); re-running the call corrects the existing row instead of duplicating it.';

-- ---------------------------------------------------------------------------
-- Examples — run after the seed data is loaded. Student 202301007 already
-- has TI201 (Basis Data) in '2023/2024 Genap' with score 61 / grade C, so
-- the first call below corrects that row to 88 / A, and the second call
-- corrects it again to 72 / BC. Check the effect on the GPA with:
--   SELECT nim, gpa FROM v_student_gpa WHERE nim = '202301007';
-- ---------------------------------------------------------------------------
-- SELECT * FROM insert_grade('202301007', 'TI201', '2023/2024 Genap', 88);
-- SELECT * FROM insert_grade('202301007', 'TI201', '2023/2024 Genap', 72);
-- SELECT * FROM insert_grade('202301007', 'TI999', '2023/2024 Genap', 90);
--   -> ERROR: no course with code TI999
-- SELECT * FROM insert_grade('202301007', 'TI201', '2023/2024 Genap', 105);
--   -> ERROR: score must be between 0 and 100 (got 105)
