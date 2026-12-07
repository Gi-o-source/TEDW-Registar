\echo '=== Evidence 5.1 (Q1): ROLLUP of students and units by term, college, program ==='
DROP TABLE IF EXISTS q1;
CREATE TEMP TABLE q1 AS
SELECT t.term_code, col.college_code, p.program_code,
       GROUPING(t.term_code, col.college_code, p.program_code) AS g,
       count(DISTINCT s.student_id) AS students,
       sum(f.units)                 AS units
FROM mart.fct_enrollment f
JOIN shared.dim_term    t   ON t.term_key = f.term_key
JOIN shared.dim_student s   ON s.student_key = f.student_key
JOIN shared.dim_program p   ON p.program_key = s.program_key
JOIN shared.dim_college col ON col.college_key = p.college_key
WHERE f.is_enrolled = 1
GROUP BY ROLLUP (t.term_code, col.college_code, p.program_code);

SELECT coalesce(term_code, 'ALL TERMS') AS term, coalesce(college_code, 'ALL COLLEGES') AS college,
       coalesce(program_code, 'ALL PROGRAMS') AS program, students, units
FROM q1
ORDER BY term_code NULLS LAST, college_code NULLS LAST, program_code NULLS LAST;

\echo '=== Evidence 5.2: ROLLUP subtotals check against grand total ==='
SELECT g, CASE g WHEN 0 THEN 'program detail' WHEN 1 THEN 'college subtotals'
                 WHEN 3 THEN 'term subtotals' WHEN 7 THEN 'grand total' END AS level,
       sum(units) AS units
FROM q1 GROUP BY g ORDER BY g;

\echo '=== Evidence 5.1 (Q2): Fill rate and top 10 fullest sections ==='
SELECT t.term_code, c.course_code, sec.section_code, sec.capacity,
       count(*) FILTER (WHERE f.is_enrolled = 1) AS enrolled,
       round(100.0 * count(*) FILTER (WHERE f.is_enrolled = 1) / sec.capacity, 1) AS fill_pct
FROM shared.dim_section sec
JOIN shared.dim_course c ON c.course_key = sec.course_key
JOIN shared.dim_term   t ON t.term_key   = sec.term_key
LEFT JOIN mart.fct_enrollment f ON f.section_key = sec.section_key
WHERE sec.section_key <> -1
GROUP BY t.term_code, c.course_code, sec.section_key, sec.section_code, sec.capacity
ORDER BY fill_pct DESC, enrolled DESC
LIMIT 10;

\echo '=== Evidence 5.1 (Q3): Drop rate per course per term ==='
SELECT t.term_code, c.course_code, count(*) AS records, sum(f.is_dropped) AS dropped,
       round(100.0 * sum(f.is_dropped) / count(*), 1) AS drop_rate_pct
FROM mart.fct_enrollment f
JOIN shared.dim_course c ON c.course_key = f.course_key
JOIN shared.dim_term   t ON t.term_key   = f.term_key
GROUP BY t.term_code, c.course_code
ORDER BY t.term_code, drop_rate_pct DESC, c.course_code;

\echo '=== Evidence 5.1 (Q4): Rank courses per college by enrolled students (window function) ==='
WITH x AS (
  SELECT t.term_code, col.college_code, c.course_code,
         count(*) FILTER (WHERE f.is_enrolled = 1) AS enrolled
  FROM mart.fct_enrollment f
  JOIN shared.dim_course  c   ON c.course_key  = f.course_key
  JOIN shared.dim_college col ON col.college_key = c.college_key
  JOIN shared.dim_term    t   ON t.term_key    = f.term_key
  GROUP BY t.term_code, col.college_code, c.course_code
)
SELECT term_code, college_code, course_code, enrolled,
       RANK() OVER (PARTITION BY term_code, college_code ORDER BY enrolled DESC) AS rank_in_college
FROM x
ORDER BY term_code, college_code, rank_in_college, course_code;

\echo '=== Evidence 5.1 (Q5): 2025-1 enrollments of shifted students under historical program ==='
SELECT hist.program_code AS program_at_the_time, cur.program_code AS program_today,
       count(*) AS enrollments_2025_1, count(DISTINCT s.student_id) AS students
FROM mart.fct_enrollment f
JOIN shared.dim_term    t    ON t.term_key = f.term_key AND t.term_code = '2025-1'
JOIN shared.dim_student s    ON s.student_key = f.student_key
JOIN shared.dim_program hist ON hist.program_key = s.program_key
JOIN shared.dim_student cs   ON cs.student_id = s.student_id AND cs.is_current
JOIN shared.dim_program cur  ON cur.program_key = cs.program_key
WHERE f.is_enrolled = 1
  AND s.student_id IN (SELECT student_id FROM shared.dim_student GROUP BY 1 HAVING count(*) > 1)
GROUP BY 1, 2 ORDER BY 1, 2;