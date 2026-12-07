\echo '=== Evidence 5.3: Governed metric view (mart.v_enrollment) ==='
CREATE OR REPLACE VIEW mart.v_enrollment WITH (security_invoker = true) AS
SELECT f.enrollment_id,
       f.units * f.is_enrolled AS enrolled_units,        -- THE governed metric: defined here only
       f.is_enrolled, f.is_dropped, st.status_code,
       t.term_code, d.full_date AS enrolled_on, d.week_of_year, d.is_exam_week,
       s.student_id, p.program_code, col.college_code,
       c.course_code, sec.section_code, sec.capacity
FROM mart.fct_enrollment f
JOIN mart.dim_enrollment_status st ON st.status_key  = f.status_key
JOIN shared.dim_term    t   ON t.term_key     = f.term_key
JOIN shared.dim_date    d   ON d.date_key     = f.date_key
JOIN shared.dim_student s   ON s.student_key  = f.student_key
JOIN shared.dim_program p   ON p.program_key  = s.program_key
JOIN shared.dim_college col ON col.college_key = p.college_key
JOIN shared.dim_course  c   ON c.course_key   = f.course_key
JOIN shared.dim_section sec ON sec.section_key = f.section_key;

\echo '=== Evidence 5.3 (Query A): enrolled_units by college ==='
SELECT coalesce(college_code, 'TOTAL') AS college, sum(enrolled_units) AS enrolled_units
FROM mart.v_enrollment GROUP BY ROLLUP (college_code) ORDER BY college_code NULLS LAST;

\echo '=== Evidence 5.3 (Query B): enrolled_units by term ==='
SELECT coalesce(term_code, 'TOTAL') AS term, sum(enrolled_units) AS enrolled_units
FROM mart.v_enrollment GROUP BY ROLLUP (term_code) ORDER BY term_code NULLS LAST;

\echo '=== Evidence 5.3 (Cross-check): fact table total ==='
SELECT sum(units * is_enrolled) AS fact_total FROM mart.fct_enrollment;