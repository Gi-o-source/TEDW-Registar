\echo '=== Evidence 3.7: Watermarks ==='
SELECT * FROM audit.watermarks;

\echo '=== Evidence 3.7: Fact totals (enrolled vs dropped) ==='
SELECT count(*) AS fact_rows, sum(is_enrolled) AS enrolled, sum(is_dropped) AS dropped
FROM mart.fct_enrollment;

\echo '=== Evidence 3.7: Sample changed row (E103073) ==='
SELECT enrollment_id, status_key, is_enrolled, is_dropped, source_updated_at
FROM mart.fct_enrollment WHERE enrollment_id = 'E103073';

\echo '=== Evidence 3.4 / 3.7: Audit totals of the latest load ==='
SELECT load_id, load_type, source_rows, loaded_rows, rejected_rows, duplicates_removed,
       source_rows - (loaded_rows + rejected_rows + duplicates_removed) AS difference
FROM audit.load_log ORDER BY load_id DESC LIMIT 1;