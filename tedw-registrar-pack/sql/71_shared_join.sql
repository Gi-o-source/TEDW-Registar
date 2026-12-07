\echo '=== Evidence 7.1: Fact joined to shared dimensions ==='
SELECT col.college_code, p.program_code,
       count(*) FILTER (WHERE f.is_enrolled = 1) AS enrolled,
       sum(f.units * f.is_enrolled)              AS enrolled_units
FROM mart.fct_enrollment f
JOIN shared.dim_student s   ON s.student_key  = f.student_key
JOIN shared.dim_program p   ON p.program_key  = s.program_key
JOIN shared.dim_college col ON col.college_key = p.college_key
GROUP BY col.college_code, p.program_code
ORDER BY col.college_code, p.program_code;

\echo '=== Evidence 7.1: Shared keys unchanged check ==='
SELECT (SELECT count(*) FROM shared.dim_college) AS colleges,
       (SELECT count(*) FROM shared.dim_program) AS programs,
       (SELECT count(*) FROM shared.dim_student WHERE student_key BETWEEN 1 AND 444) AS original_student_rows,
       (SELECT count(*) FROM shared.dim_student WHERE student_key >= 1001) AS new_student_rows;