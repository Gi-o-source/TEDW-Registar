-- 1) New row per newly approved shift, student_key 1001 and up. The old row is still current here.
INSERT INTO shared.dim_student (student_key, student_id, full_name, program_key, year_level, valid_from, valid_to, is_current)
SELECT b.base + row_number() OVER (ORDER BY ps.approved_at, ps.shift_id),
       d.student_id, d.full_name, p.program_key, d.year_level,
       ps.effective_date::date, DATE '9999-12-31', true
FROM stg.stg_program_shifts ps
JOIN shared.dim_student d ON d.student_id = upper(btrim(ps.student_id)) AND d.is_current
JOIN shared.dim_program p ON p.program_code = upper(btrim(ps.to_program))
CROSS JOIN (SELECT GREATEST(1000, max(student_key)) AS base FROM shared.dim_student) b
WHERE ps.approved_at::timestamp > (SELECT watermark FROM audit.watermarks WHERE source_table = 'src.program_shifts')
  AND d.valid_from < ps.effective_date::date          -- guard: the shift is not already in the dimension
ON CONFLICT (student_id, valid_from) DO NOTHING;      -- guard: never the same row twice

-- 2) Close the old row: it ends the day the new one starts.
UPDATE shared.dim_student d
SET valid_to = n.valid_from, is_current = false
FROM shared.dim_student n
WHERE n.student_id = d.student_id AND n.is_current AND d.is_current
  AND d.student_key <> n.student_key AND d.valid_from < n.valid_from;

-- 3) Watermark for this table is approved_at
UPDATE audit.watermarks
SET watermark = (SELECT max(approved_at::timestamp) FROM stg.stg_program_shifts), updated_at = now()
WHERE source_table = 'src.program_shifts';