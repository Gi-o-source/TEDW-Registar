INSERT INTO audit.test_results (load_id, test_name, test_type, table_name, failed_rows, status)
SELECT :load_id, test_name, test_type, table_name, failed_rows,
       CASE WHEN failed_rows = 0 THEN 'PASS' ELSE 'FAIL' END AS status
FROM (
  SELECT 'fact_no_null_keys' AS test_name,
         'completeness'      AS test_type,
         'mart.fct_enrollment' AS table_name,
         count(*) FILTER (
           WHERE enrollment_id IS NULL OR date_key IS NULL OR term_key IS NULL
              OR student_key IS NULL OR course_key IS NULL OR section_key IS NULL
              OR status_key IS NULL OR units IS NULL
         ) AS failed_rows
  FROM mart.fct_enrollment

  UNION ALL
  SELECT 'units_match_dim_course',
         'validity',
         'mart.fct_enrollment',
         count(*)
  FROM mart.fct_enrollment f
  JOIN shared.dim_course c ON c.course_key = f.course_key
  WHERE f.units <> c.units

  UNION ALL
  SELECT 'status_flags_mutually_exclusive',
         'validity',
         'mart.fct_enrollment',
         count(*) FILTER (WHERE is_enrolled + is_dropped <> 1)
  FROM mart.fct_enrollment

  UNION ALL
  SELECT 'unique_student_course_term_grain',
         'uniqueness',
         'mart.fct_enrollment',
         count(*)
  FROM (
    SELECT student_key, course_key, term_key
    FROM mart.fct_enrollment
    GROUP BY student_key, course_key, term_key
    HAVING count(*) > 1
  ) dupes

  UNION ALL
  SELECT 'latest_enrollment_after_2026_01_01',
         'freshness',
         'int.int_enrollments',
         CASE
           WHEN max(enrolled_at) IS NULL OR max(enrolled_at) <= TIMESTAMP '2026-01-01 00:00:00'
           THEN 1 ELSE 0
         END
  FROM int.int_enrollments
) t;

UPDATE audit.load_log SET
  finished_at        = now(),
  source_rows        = (SELECT count(*) FROM src.enrollments),
  loaded_rows        = (SELECT count(*) FROM mart.fct_enrollment),
  rejected_rows      = (SELECT count(*) FROM rej.rej_enrollments),
  duplicates_removed = (SELECT count(*) FROM stg.stg_enrollments) - (SELECT count(*) FROM int.v_enr_norm)
WHERE load_id = :load_id;

SELECT load_id, load_type, source_rows, loaded_rows, rejected_rows, duplicates_removed,
       source_rows - (loaded_rows + rejected_rows + duplicates_removed) AS difference
FROM audit.load_log WHERE load_id = :load_id;