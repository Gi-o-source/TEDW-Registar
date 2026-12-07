\echo '=== Evidence 3.5: Data-quality test results (latest load) ==='
SELECT test_type, test_name, failed_rows, status
FROM audit.test_results
WHERE load_id = (SELECT max(load_id) FROM audit.load_log)
ORDER BY test_id;

\echo '=== Evidence 3.5: Proof that a test catches a bad row (rolled back) ==='
BEGIN;
UPDATE mart.fct_enrollment SET units = 9 WHERE enrollment_key = 1;
SELECT count(*) AS failing_rows FROM mart.fct_enrollment f JOIN shared.dim_course c ON c.course_key = f.course_key WHERE f.units <> c.units;
ROLLBACK;