# Entity–Relationship Diagram

```
students 1 ────< enrollments >──── 1 courses
   │                  │                 │
   │ id (PK)          │ student_id (FK) │ id (PK)
   │ nim (UNIQUE)     │ course_id (FK)  │ code (UNIQUE)
   │ name             │ semester        │ name
   │ email (UNIQUE)   │ score           │ credits (SKS)
   │ major            │ grade           │ semester
   │ enrollment_year  │                 │ lecturer_id (FK)
   │ status           │                 │
   └──────────────────┘                 │
                                        ▼
                                   lecturers
                                      id (PK)
                                      nidn (UNIQUE)
                                      name
                                      email (UNIQUE)
                                      department

students 1 ────< attendance >──── 1 courses
                   id (PK)
                   student_id (FK)
                   course_id (FK)
                   meeting_no
                   meeting_date
                   status
```

## Relationships

| Relationship | Type | Rule |
|---|---|---|
| students → enrollments | 1 : N | Deleting a student deletes their enrollments (`ON DELETE CASCADE`). |
| courses → enrollments | 1 : N | Deleting a course deletes its enrollments (`ON DELETE CASCADE`). |
| students → attendance | 1 : N | Deleting a student deletes their attendance rows (`ON DELETE CASCADE`). |
| courses → attendance | 1 : N | Deleting a course deletes its attendance rows (`ON DELETE CASCADE`). |
| lecturers → courses | 1 : N | Deleting a lecturer leaves the course but clears the lecturer (`ON DELETE SET NULL`). |
| enrollments uniqueness | — | One row per student + course + semester (`UNIQUE` constraint). |
| attendance uniqueness | — | One row per student + course + meeting number (`UNIQUE` constraint). |

## Attendance

`attendance` records one row per student per class meeting (`meeting_no`
1–16, weekly). Status is `present`, `late`, `absent`, or `excused`; a late
student still showed up, so `present` + `late` count as attended. The
`v_attendance_rate` view gives the attendance rate per student per course,
and `queries/09_attendance_rate.sql` lists everyone below the campus rule of
75% minimum attendance (below 75% = may not sit the exam).

## Grade scale (Indonesian system)

| Score | Grade | Grade point |
|---|---|---|
| 85–100 | A | 4.0 |
| 80–84 | AB | 3.5 |
| 75–79 | B | 3.0 |
| 70–74 | BC | 2.5 |
| 60–69 | C | 2.0 |
| 50–59 | D | 1.0 |
| 0–49 | E | 0.0 |

GPA (IPK) = Σ(grade point × SKS) / Σ(SKS). Implemented as the
`grade_point()` function and the `v_student_gpa` view in `database/views.sql`.
