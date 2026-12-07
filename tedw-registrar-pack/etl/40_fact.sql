CREATE TABLE IF NOT EXISTS mart.fct_enrollment (
  enrollment_key    bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  enrollment_id     text      NOT NULL UNIQUE,                    -- degenerate dimension
  date_key          integer   NOT NULL REFERENCES shared.dim_date (date_key),
  term_key          integer   NOT NULL REFERENCES shared.dim_term (term_key),
  student_key       integer   NOT NULL REFERENCES shared.dim_student (student_key),
  course_key        integer   NOT NULL REFERENCES shared.dim_course (course_key),
  section_key       integer   NOT NULL REFERENCES shared.dim_section (section_key),
  status_key        smallint  NOT NULL REFERENCES mart.dim_enrollment_status (status_key),
  units             smallint  NOT NULL,
  is_enrolled       smallint  NOT NULL,
  is_dropped        smallint  NOT NULL,
  source_updated_at timestamp NOT NULL,
  load_id           integer,
  loaded_at         timestamptz NOT NULL DEFAULT now(),
  UNIQUE (student_key, course_key, term_key)                      -- the grain
);

-- Incremental upsert: only rows newer than the watermark. First load: watermark is 1900, so all rows.
WITH up AS (
  INSERT INTO mart.fct_enrollment
    (enrollment_id, date_key, term_key, student_key, course_key, section_key, status_key,
     units, is_enrolled, is_dropped, source_updated_at, load_id)
  SELECT i.enrollment_id, to_char(i.enrolled_at, 'YYYYMMDD')::int, t.term_key, s.student_key,
         c.course_key, sec.section_key, st.status_key, i.units, st.is_enrolled, st.is_dropped,
         i.updated_at, :load_id
  FROM int.int_enrollments i
  JOIN shared.dim_term    t   ON t.term_code = i.term_code
  JOIN shared.dim_course  c   ON c.course_code = i.course_code
  JOIN shared.dim_section sec ON sec.course_key = c.course_key AND sec.term_key = t.term_key
                             AND sec.section_code = i.section_code
  JOIN shared.dim_student s   ON s.student_id = i.student_id
                             AND i.enrolled_at::date >= s.valid_from
                             AND i.enrolled_at::date <  s.valid_to
  JOIN mart.dim_enrollment_status st ON st.status_code = i.status
  WHERE i.updated_at > (SELECT watermark FROM audit.watermarks WHERE source_table = 'src.enrollments')
  ON CONFLICT (enrollment_id) DO UPDATE SET
    status_key = EXCLUDED.status_key, is_enrolled = EXCLUDED.is_enrolled,
    is_dropped = EXCLUDED.is_dropped, units = EXCLUDED.units,
    source_updated_at = EXCLUDED.source_updated_at, load_id = EXCLUDED.load_id, loaded_at = now()
  WHERE mart.fct_enrollment.source_updated_at < EXCLUDED.source_updated_at
  RETURNING (xmax = 0) AS was_inserted
)
SELECT count(*) FILTER (WHERE was_inserted)     AS inserted,
       count(*) FILTER (WHERE NOT was_inserted) AS updated
FROM up;

-- Move the watermark only now, after the rows are in
UPDATE audit.watermarks
SET watermark = (SELECT max(updated_at::timestamp) FROM stg.stg_enrollments), updated_at = now()
WHERE source_table = 'src.enrollments';