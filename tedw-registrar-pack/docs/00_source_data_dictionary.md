# Source data dictionary: Registrar: enrollment and sectioning

Everything in schema `src` is text, exactly as the extract arrived. An empty value arrives as `NULL`.
The office's rules below say what **valid** data looks like. Not every row follows them. Finding the rows that do not is part of your first load.

For each problem you find, decide: can a rule fix it safely (**fix**), or not (**reject**)? A row that cannot be fixed by a rule goes to your reject table with a reason. Do not guess a value.

## src.enrollments: one row per enrollment record

| Column | Meaning | Office's rule |
|---|---|---|
| `enrollment_id` | the registrar's id for the record | one row per id |
| `student_id` | who | class standard after cleaning: trimmed, upper case, `S` + 7 digits. Must not be empty |
| `course_code` | what | must be a course in `shared.dim_course`. Letter case does not matter |
| `section_code` | which section | must be a section of that course and term in `src.sections` |
| `academic_term` | when | typed in several ways; all mean `2025-1` or `2025-2` |
| `enrolled_at` | date and time of enrollment | exported in more than one format; all mean the same thing |
| `status` | `ENROLLED` or `DROPPED` | in any letter case; `DRP` means dropped |
| `units` | units of the course | a whole number |
| `updated_at` | last time the registrar wrote this row | always `YYYY-MM-DD HH:MM:SS`. Safe to use as a watermark |

## src.sections: one row per section offered in a term

| Column | Meaning | Office's rule |
|---|---|---|
| `academic_term, course_code, section_code` | the section | clean |
| `capacity` | seats |  |
| `schedule, room` | when and where |  |

## src.program_shifts: one row per approved change of program

| Column | Meaning | Office's rule |
|---|---|---|
| `student_id, from_program, to_program` | who moved, from where, to where |  |
| `effective_date` | first day in the new program | the new row of `dim_student` starts on this day |
| `approved_at` | when it was approved | use it as the watermark for this table |

## More rules

- The registrar sometimes sends the same record more than once. If the copies are exactly equal, keep one.
- A student takes a course once in a term. After cleaning there is one row per student, course and term.
- A record whose student is not in `shared.dim_student` cannot be fixed by a rule. Reject it, or load it with `student_key = -1`. Choose one and write it in your ADR.
- **Freshness:** the newest `enrolled_at` must fall in the enrollment period of the current term (after 2026-01-01). Load date: **2026-06-07**.

## Keys from the shared dimensions

- `student_key`: find the row of `shared.dim_student` for the student id **and** the day: `valid_from` ≤ day < `valid_to`. A student who shifted program has two rows.
- `date_key` is the date as a number (`20260317`). `term_key` is the term as a number (`20251`). `-1` means none.
- `course_key` and `section_key` come from `shared.dim_course` and `shared.dim_section`. `-1` means none.
