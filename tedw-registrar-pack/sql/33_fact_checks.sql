\echo '=== Evidence 3.3: Fact row count, missing keys, and orphan check ==='
SELECT count(*) AS fact_rows,
  count(*) FILTER (WHERE f.student_key = -1 OR f.course_key = -1 OR f.section_key = -1
                      OR f.term_key = -1 OR f.status_key = -1)       AS rows_with_unknown_key,
  count(*) FILTER (WHERE d.date_key    IS NULL)  AS orphan_date,
  count(*) FILTER (WHERE t.term_key    IS NULL)  AS orphan_term,
  count(*) FILTER (WHERE s.student_key IS NULL)  AS orphan_student,
  count(*) FILTER (WHERE c.course_key  IS NULL)  AS orphan_course,
  count(*) FILTER (WHERE sec.section_key IS NULL) AS orphan_section
FROM mart.fct_enrollment f
LEFT JOIN shared.dim_date    d   ON d.date_key    = f.date_key
LEFT JOIN shared.dim_term    t   ON t.term_key    = f.term_key
LEFT JOIN shared.dim_student s   ON s.student_key = f.student_key
LEFT JOIN shared.dim_course  c   ON c.course_key  = f.course_key
LEFT JOIN shared.dim_section sec ON sec.section_key = f.section_key;

-- Rows per term
SELECT t.term_code, count(*) AS fact_rows
FROM mart.fct_enrollment f JOIN shared.dim_term t ON t.term_key = f.term_key
GROUP BY t.term_code ORDER BY 1;