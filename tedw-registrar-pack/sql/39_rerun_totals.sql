\echo '=== Evidence 3.9: Rerun idempotency totals ==='
SELECT (SELECT count(*) FROM mart.fct_enrollment)                  AS fact_rows,
       (SELECT count(*) FROM rej.rej_enrollments)                  AS rejected_rows,
       (SELECT sum(units * is_enrolled) FROM mart.fct_enrollment)  AS enrolled_units,
       (SELECT sum(is_dropped) FROM mart.fct_enrollment)           AS dropped,
       (SELECT count(*) FROM shared.dim_student)                   AS dim_student_rows;