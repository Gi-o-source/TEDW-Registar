\echo '=== Evidence 4.1: Plan before tuning (real mart.fct_enrollment) ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT sec.section_key, count(*) FILTER (WHERE f.is_enrolled = 1) AS enrolled
FROM mart.fct_enrollment f
JOIN shared.dim_section sec ON sec.section_key = f.section_key
JOIN shared.dim_term t ON t.term_key = f.term_key
WHERE t.term_code = '2025-2'
GROUP BY sec.section_key ORDER BY enrolled DESC LIMIT 10;

\echo '=== Evidence 4.2: Enlarged 500k-row copy (mart.fct_enrollment_big) ==='
DROP TABLE IF EXISTS mart.fct_enrollment_big;
CREATE TABLE mart.fct_enrollment_big AS
SELECT row_number() OVER ()::bigint AS enrollment_key, f.date_key, f.term_key, f.student_key,
       f.course_key, f.section_key, f.status_key, f.units, f.is_enrolled, f.is_dropped
FROM mart.fct_enrollment f CROSS JOIN generate_series(1, 116) AS g;
ANALYZE mart.fct_enrollment_big;

\echo '=== Evidence 4.2: BEFORE covering index ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FILTER (WHERE is_enrolled = 1) AS enrolled, sum(units * is_enrolled) AS enrolled_units
FROM mart.fct_enrollment_big WHERE section_key = 50;

\echo '=== Evidence 4.2: Create covering index + VACUUM ANALYZE ==='
CREATE INDEX ix_big_section ON mart.fct_enrollment_big (section_key) INCLUDE (is_enrolled, units);
VACUUM (ANALYZE) mart.fct_enrollment_big;

\echo '=== Evidence 4.2: AFTER covering index ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FILTER (WHERE is_enrolled = 1) AS enrolled, sum(units * is_enrolled) AS enrolled_units
FROM mart.fct_enrollment_big WHERE section_key = 50;