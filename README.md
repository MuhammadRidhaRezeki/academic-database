# academic-database

A **PostgreSQL academic database system** for courses and student grades:
schema for students, lecturers, courses, enrollments and attendance, seed
data, reporting views, and the reporting queries a campus actually runs —
total credits (SKS), GPA / IPK calculation, transcripts, honor roll, grade
distribution, and attendance rates.

> From the portfolio of **Muhammad Ridha Rezeki** — Informatics Engineering
> student, Politeknik Negeri Lhokseumawe. See also
> [php-native-crud](https://github.com/MuhammadRidhaRezeki/php-native-crud)
> and [ai-response-ranker](https://github.com/MuhammadRidhaRezeki/ai-response-ranker).

## Features

- **Five-table schema** — `students`, `lecturers`, `courses`,
  `enrollments` (one grade per student + course + semester) and
  `attendance` (one row per student + course + meeting), with unique keys,
  check constraints and foreign keys enforced in the database, not in
  application code.
- **Indonesian grade scale built in** — A / AB / B / BC / C / D / E with
  grade points 4.0 down to 0.0, implemented once in `grade_point()` and
  `score_to_grade()` so every report agrees.
- **Five reporting views** — GPA (IPK) per student, course statistics,
  transcript rows, per-semester GPA (IPS) trend with change vs the
  previous semester, and attendance rate with a below-75% exam-eligibility
  flag.
- **Safe grade entry** — `insert_grade(nim, course_code, semester, score)`
  looks the student and course up by their public codes, derives the
  letter grade from the score, and corrects the existing row instead of
  duplicating it when called again.
- **Nine documented reporting queries** — transcript, GPA ranking, honor
  roll, course statistics, grade distribution, top students per major,
  students without enrollments, semester summary and attendance below the
  threshold.
- **Deterministic seed data** — 12 students, 4 lecturers, 10 courses,
  74 enrollments and 160 attendance records, so every query produces the
  same output on every machine. All names and scores are fictional.

## Tech stack

| Layer | Choice |
|---|---|
| Database | PostgreSQL 14+ |
| Language | Plain SQL — DDL, views, `LANGUAGE sql` and PL/pgSQL functions |
| Client | `psql` (ships with PostgreSQL); any PostgreSQL client works |
| Application code | None — this is a database-only project |

## What is inside

| Path | Contents |
|---|---|
| `database/schema.sql` | Tables: `students`, `lecturers`, `courses`, `enrollments`, `attendance` (+ indexes) |
| `database/seed.sql` | Sample data: 12 students, 4 lecturers, 10 courses, 74 enrollments, 160 attendance records |
| `database/views.sql` | `grade_point()` function, `v_student_gpa`, `v_course_statistics`, `v_transcript`, `v_student_ips_trend`, `v_attendance_rate` |
| `database/procedures.sql` | `score_to_grade()` + `insert_grade()` — record a grade by NIM + course code, letter grade derived from the score |
| `queries/` | 9 documented reporting queries (see below) |
| `docs/erd.md` | ER diagram, attendance rules, and the Indonesian grade scale |

## Requirements

- PostgreSQL **14+**
- `psql` command-line client (comes with PostgreSQL)

## Quick start

```bash
# 1. Create the database
createdb academic_db

# 2. Create the tables
psql -U postgres -d academic_db -f database/schema.sql

# 3. Load the sample data
psql -U postgres -d academic_db -f database/seed.sql

# 4. Create the views and the grade_point() function
psql -U postgres -d academic_db -f database/views.sql

# 5. Create the stored procedures (grade entry helpers)
psql -U postgres -d academic_db -f database/procedures.sql

# 6. Run a report, e.g. GPA for every student
psql -U postgres -d academic_db -f queries/02_gpa_by_student.sql

# 7. Or one student's transcript (the NIM is a psql variable)
psql -U postgres -d academic_db -v nim='202301007' -f queries/01_transcript.sql
```

The scripts are safe to re-run: tables and indexes use `IF NOT EXISTS`,
seed inserts use `ON CONFLICT ... DO NOTHING`, and views/functions use
`CREATE OR REPLACE`.

To reset the sample data and start over:

```sql
TRUNCATE students, lecturers, courses, enrollments, attendance RESTART IDENTITY CASCADE;
```

then re-run `database/seed.sql`. The views and functions stay in place —
only the data is wiped, and `RESTART IDENTITY` resets the id sequences so
the seed's student/course ids line up again.

## Data model

| Table | Key columns | Rules |
|---|---|---|
| `students` | `nim`, `name`, `email`, `major`, `enrollment_year`, `status` | `nim` and `email` unique; `status` is `active`, `leave`, `graduated` or `dropped` |
| `lecturers` | `nidn`, `name`, `email`, `department` | `nidn` and `email` unique |
| `courses` | `code`, `name`, `credits` (SKS), `semester`, `lecturer_id` | `code` unique; credits 1–6, semester 1–8; deleting a lecturer sets `lecturer_id` to NULL |
| `enrollments` | `student_id`, `course_id`, `semester`, `score`, `grade` | Unique per student + course + semester; score 0–100; grade one of A, AB, B, BC, C, D, E; cascades on student/course delete |
| `attendance` | `student_id`, `course_id`, `meeting_no`, `meeting_date`, `status` | Unique per student + course + meeting; meeting 1–16; status `present`, `late`, `absent` or `excused` |

See [docs/erd.md](docs/erd.md) for the diagram and relationship rules.

## Views

| View | One row per | Gives you |
|---|---|---|
| `v_student_gpa` | student | courses taken, total SKS, passed SKS (grade not E) and GPA (IPK); students with no enrollments show 0 SKS and GPA 0.00 |
| `v_course_statistics` | course | lecturer, enrollment count, average score and pass rate — the share of grades **above D** (D and E both count as not passed here) |
| `v_transcript` | enrollment | every grade with course, SKS, score, letter grade and grade point, ordered by student and semester |
| `v_student_ips_trend` | student + semester | SKS, semester GPA (IPS) and `ips_change` vs the previous semester (`NULL` for the first semester) |
| `v_attendance_rate` | student + course | meetings, attended (`present` + `late`), absent, attendance rate % and a `below_75_pct` flag |

Note the two different "passed" definitions, both deliberate: passed SKS in
`v_student_gpa` excludes only E (a D still earns its SKS), while the course
pass rate in `v_course_statistics` excludes D and E.

## Reporting queries

| File | Report |
|---|---|
| `queries/01_transcript.sql` | Full transcript (KHS) for one student + semester GPA (IPS). Pass `-v nim='202301007'`. |
| `queries/02_gpa_by_student.sql` | GPA (IPK), total SKS and passed SKS for every student. |
| `queries/03_honor_roll.sql` | Students with GPA ≥ 3.50 and ≥ 10 SKS, with predicate (Cumlaude / Sangat Memuaskan). |
| `queries/04_course_statistics.sql` | Average score and pass rate per course. |
| `queries/05_grade_distribution.sql` | How many of each letter grade (A–E) were given. |
| `queries/06_top_students_per_major.sql` | Top 3 students per major, using `RANK()`. |
| `queries/07_students_without_enrollments.sql` | Students with no grades yet. |
| `queries/08_semester_summary.sql` | Enrollments, students and average score per semester. |
| `queries/09_attendance_rate.sql` | Students below the 75% minimum attendance per course (exam-eligibility rule). |

Two queries return **no rows on the seed data**, by design of the sample:
the highest seed GPA is 3.36, so nobody reaches the 3.50 honor-roll line
(`03`), and all 12 seed students have enrollments, so `07` is empty. Both
start returning rows as soon as real data crosses those lines.

## Stored procedures

`database/procedures.sql` — grade entry without touching internal ids:

```sql
-- Record a grade (score 0–100); the letter grade is derived from the score.
SELECT * FROM insert_grade('202301007', 'TI201', '2023/2024 Genap', 88);
-- Re-running the same call corrects the grade instead of duplicating the row:
SELECT * FROM insert_grade('202301007', 'TI201', '2023/2024 Genap', 72);

-- Convert a score on its own:
SELECT score_to_grade(88);  -- 'A'
```

| Function | What it does |
|---|---|
| `score_to_grade(score)` | Score → letter grade on the scale below (A = 85+, E = below 50). |
| `insert_grade(nim, course_code, semester, score)` | Inserts the enrollment row, or updates it if that student + course + semester already has a grade. Raises an error for a score outside 0–100 or an unknown NIM / course code. Returns the enrollment row written. |

## Attendance

`database/schema.sql` adds an `attendance` table — one row per student per
class meeting (`meeting_no` 1–16), with status `present`, `late`, `absent`,
or `excused`. A late student still showed up, so `present` + `late` count as
attended; only `absent` and `excused` lower the rate. The seed data covers 8
weekly meetings (Mondays from 2024-02-05) for Basis Data (TI201) and
Pemrograman Web (TI202) in 2023/2024 Genap — 160 rows, generated
deterministically from the enrollments.

`v_attendance_rate` (`database/views.sql`) gives, per student per course:
meetings held, attended, absent, the rate in percent, and a `below_75_pct`
flag for the campus rule that a student below 75% attendance may not sit the
exam. `queries/09_attendance_rate.sql` lists everyone under the threshold,
worst attendance first. (On the seed data the lowest rate is exactly 75.0%,
so the query returns no rows until real data drops someone below the line —
the threshold itself was verified in the simulation: 14 of the 20
student–course pairs sit at 75.0%, the other 6 at 87.5%.)

## Example output

GPA for every student (`queries/02_gpa_by_student.sql`, top rows, seed data):

```
     nim     |         name          | enrollment_year | courses_taken | total_sks | passed_sks | gpa
-------------+-----------------------+-----------------+---------------+-----------+------------+------
 202202011   | Andi Prasetyo         |            2022 |             4 |        11 |         11 | 3.36
 202301009   | Fajar Nugroho         |            2023 |             6 |        17 |         17 | 3.32
 202301004   | Dewi Lestari          |            2023 |             6 |        17 |         17 | 3.29
 202301008   | Rina Marlina          |            2023 |             6 |        17 |         17 | 2.94
 202301007   | Muhammad Ridha Rezeki |            2023 |             8 |        23 |         23 | 2.85
```

Semester summary (`queries/08_semester_summary.sql`, seed data):

```
    semester     | enrollments | students | avg_score | avg_grade_point
-----------------+-------------+----------+-----------+-----------------
 2023/2024 Ganjil |          30 |       10 |     74.90 |            2.77
 2023/2024 Genap  |          30 |       10 |     74.83 |            2.70
 2024/2025 Ganjil |          14 |        5 |     76.93 |            3.00
```

## Grade scale

Indonesian letter grades, implemented in `grade_point()` and `score_to_grade()`:

| Score | Grade | Points |
|---|---|---|
| 85–100 | A | 4.0 |
| 80–84 | AB | 3.5 |
| 75–79 | B | 3.0 |
| 70–74 | BC | 2.5 |
| 60–69 | C | 2.0 |
| 50–59 | D | 1.0 |
| 0–49 | E | 0.0 |

GPA (IPK) = Σ(grade point × SKS) / Σ(SKS). A grade of E earns 0 points and
its SKS do not count as passed SKS. The seed data contains no E grades
(18 A, 10 AB, 9 B, 10 BC, 20 C, 7 D across the 74 enrollments).

## Project structure

```
academic-database/
├── database/
│   ├── schema.sql
│   ├── seed.sql
│   ├── views.sql
│   └── procedures.sql
├── docs/
│   └── erd.md
├── queries/
│   ├── 01_transcript.sql
│   ├── 02_gpa_by_student.sql
│   ├── 03_honor_roll.sql
│   ├── 04_course_statistics.sql
│   ├── 05_grade_distribution.sql
│   ├── 06_top_students_per_major.sql
│   ├── 07_students_without_enrollments.sql
│   ├── 08_semester_summary.sql
│   └── 09_attendance_rate.sql
├── .gitignore
├── LICENSE
└── README.md
```

## Roadmap

- [x] Stored procedure to insert a grade with automatic letter-grade derivation from the score (`insert_grade()` in `database/procedures.sql`, 2026-12-01)
- [x] Attendance table and attendance-rate report (`attendance` in `database/schema.sql` + `database/seed.sql`, `v_attendance_rate` in `database/views.sql`, `queries/09_attendance_rate.sql`, 2026-12-03)
- [x] Semester GPA (IPS) trend view per student (`v_student_ips_trend` in `database/views.sql`, 2026-12-02)
- [ ] Export helpers (transcript to CSV via `COPY`)

## License

MIT — see [LICENSE](LICENSE).
