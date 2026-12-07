\echo '=== Evidence 3.8: Schema check (src vs stg columns) ==='
WITH expected AS (
  SELECT substr(table_name, 5) AS table_name, column_name, ordinal_position
  FROM information_schema.columns
  WHERE table_schema = 'stg'
    AND table_name IN ('stg_enrollments', 'stg_sections', 'stg_program_shifts')
    AND column_name <> '_loaded_at'
), actual AS (
  SELECT table_name, column_name, ordinal_position
  FROM information_schema.columns
  WHERE table_schema = 'src' AND table_name IN ('enrollments', 'sections', 'program_shifts')
)
SELECT coalesce(a.table_name, e.table_name) AS table_name,
       a.column_name AS source_column,
       e.column_name AS staging_expects,
       CASE WHEN e.column_name IS NULL THEN 'NEW in source: staging ignores it'
            WHEN a.column_name IS NULL THEN 'MISSING in source: staging load will fail'
            ELSE 'ok' END AS status
FROM actual a FULL JOIN expected e ON e.table_name = a.table_name AND e.column_name = a.column_name
ORDER BY 1, coalesce(a.ordinal_position, e.ordinal_position);