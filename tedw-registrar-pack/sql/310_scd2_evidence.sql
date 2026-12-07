\echo '=== Evidence 3.10: SCD Type 2 student S2024169 (before/after) ==='
SELECT s.student_key, s.student_id, p.program_code, s.year_level, s.valid_from, s.valid_to, s.is_current
FROM shared.dim_student s JOIN shared.dim_program p ON p.program_key = s.program_key
WHERE s.student_id = 'S2024169' ORDER BY s.valid_from;

\echo '=== Evidence 3.10: S2024169 historical enrollments still point to old key ==='
SELECT f.enrollment_id, t.term_code, f.student_key, s.valid_from, s.valid_to, p.program_code AS program_at_enrollment
FROM mart.fct_enrollment f
JOIN shared.dim_term t    ON t.term_key = f.term_key
JOIN shared.dim_student s ON s.student_key = f.student_key
JOIN shared.dim_program p ON p.program_key = s.program_key
WHERE s.student_id = 'S2024169' ORDER BY t.term_code;

\echo '=== Evidence 3.10: New student rows (>= 1001) and fact rows on new keys ==='
SELECT (SELECT count(*) FROM mart.fct_enrollment WHERE student_key >= 1001) AS fact_rows_on_new_keys,
       (SELECT count(*) FROM shared.dim_student WHERE student_key >= 1001)  AS new_student_rows;