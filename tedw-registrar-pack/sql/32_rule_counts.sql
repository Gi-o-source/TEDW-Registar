\echo '=== Evidence 3.2: Cleaning rules and rows touched ==='
SELECT 'exact duplicate rows removed' AS rule,
       (SELECT count(*) FROM stg.stg_enrollments) - (SELECT count(*) FROM int.v_enr_norm) AS rows_touched
UNION ALL SELECT 'student_id trimmed/upper-cased', count(*) FROM stg.stg_enrollments
          WHERE student_id IS NOT NULL AND student_id <> upper(btrim(student_id))
UNION ALL SELECT 'course_code upper-cased',        count(*) FROM stg.stg_enrollments WHERE course_code <> upper(btrim(course_code))
UNION ALL SELECT 'term text mapped to 2025-1/2',   count(*) FROM stg.stg_enrollments WHERE academic_term NOT IN ('2025-1','2025-2')
UNION ALL SELECT 'enrolled_at parsed (MM/DD/YYYY)',count(*) FROM stg.stg_enrollments WHERE enrolled_at LIKE '%/%'
UNION ALL SELECT 'status normalized',              count(*) FROM stg.stg_enrollments WHERE status NOT IN ('ENROLLED','DROPPED')
UNION ALL SELECT 'DRP mapped to DROPPED',          count(*) FROM stg.stg_enrollments WHERE upper(status) = 'DRP'
UNION ALL SELECT 'REJECT: ' || reject_reason,      count(*) FROM rej.rej_enrollments GROUP BY reject_reason
ORDER BY 1;

\echo '=== Evidence 3.6: Rejects grouped by reason ==='
SELECT reject_reason, count(*) FROM rej.rej_enrollments GROUP BY reject_reason ORDER BY 2 DESC;

\echo '=== Evidence 3.6: Three sample rejected rows ==='
SELECT enrollment_id, raw_student_id, raw_course_code, raw_section_code, raw_academic_term, reject_reason
FROM rej.rej_enrollments ORDER BY reject_reason, enrollment_id LIMIT 3;