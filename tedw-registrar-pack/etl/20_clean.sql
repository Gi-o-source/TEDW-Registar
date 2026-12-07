-- 1) Normalize. DISTINCT removes exact duplicate rows (all 9 columns equal).
CREATE OR REPLACE VIEW int.v_enr_norm AS
SELECT
  e.enrollment_id,
  NULLIF(upper(btrim(e.student_id)), '')  AS student_id,
  upper(btrim(e.course_code))             AS course_code,
  upper(btrim(e.section_code))            AS section_code,
  CASE
    WHEN btrim(e.academic_term) IN ('2025-1','1st Semester 2025-2026','2025-2026 1st Sem','AY2025-26 S1') THEN '2025-1'
    WHEN btrim(e.academic_term) IN ('2025-2','2nd Semester 2025-2026','2025-2026 2nd Sem','AY2025-26 S2') THEN '2025-2'
  END AS term_code,
  CASE
    WHEN e.enrolled_at ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2} ' THEN e.enrolled_at::timestamp
    WHEN e.enrolled_at ~ '^[0-9]{2}/[0-9]{2}/[0-9]{4} ' THEN to_timestamp(e.enrolled_at, 'MM/DD/YYYY HH24:MI')::timestamp
  END AS enrolled_at,
  CASE upper(btrim(e.status))
    WHEN 'ENROLLED' THEN 'ENROLLED'
    WHEN 'DROPPED'  THEN 'DROPPED'
    WHEN 'DRP'      THEN 'DROPPED'
  END AS status,
  CASE WHEN btrim(e.units) ~ '^[0-9]+$' THEN btrim(e.units)::int END AS units,
  e.updated_at::timestamp AS updated_at,
  -- raw values, kept for the reject table
  e.student_id AS raw_student_id, e.course_code AS raw_course_code, e.section_code AS raw_section_code,
  e.academic_term AS raw_academic_term, e.enrolled_at AS raw_enrolled_at, e.status AS raw_status,
  e.units AS raw_units, e.updated_at AS raw_updated_at
FROM (SELECT DISTINCT enrollment_id, student_id, course_code, section_code, academic_term,
             enrolled_at, status, units, updated_at
      FROM stg.stg_enrollments) e;

-- 2) Check. The first matching rule wins, so the ORDER of the WHENs is the order of the rules.
CREATE OR REPLACE VIEW int.v_enr_checked AS
SELECT n.*,
  CASE
    WHEN n.student_id IS NULL                           THEN 'MISSING_STUDENT_ID'
    WHEN n.student_id !~ '^S[0-9]{7}$'                  THEN 'BAD_STUDENT_ID_FORMAT'
    WHEN NOT EXISTS (SELECT 1 FROM shared.dim_student s
                     WHERE s.student_id = n.student_id) THEN 'STUDENT_NOT_IN_DIM'
    WHEN c.course_key IS NULL                           THEN 'UNKNOWN_COURSE'
    WHEN n.term_code IS NULL                            THEN 'BAD_TERM'
    WHEN n.enrolled_at IS NULL                          THEN 'BAD_ENROLLED_AT'
    WHEN n.status IS NULL                               THEN 'BAD_STATUS'
    WHEN n.units IS NULL                                THEN 'BAD_UNITS'
    WHEN sec.section_key IS NULL                        THEN 'INVALID_SECTION'
  END AS reject_reason
FROM int.v_enr_norm n
LEFT JOIN shared.dim_course  c   ON c.course_code = n.course_code
LEFT JOIN shared.dim_term    t   ON t.term_code   = n.term_code
LEFT JOIN shared.dim_section sec ON sec.course_key = c.course_key
                                AND sec.term_key   = t.term_key
                                AND sec.section_code = n.section_code;

-- 3) Final: after the single-row rules, one row per student, course and term.
CREATE OR REPLACE VIEW int.v_enr_final AS
SELECT k.*,
  CASE
    WHEN k.reject_reason IS NOT NULL THEN k.reject_reason
    WHEN row_number() OVER (PARTITION BY k.student_id, k.course_code, k.term_code, (k.reject_reason IS NULL)
                            ORDER BY k.updated_at DESC, k.enrollment_id) > 1
         THEN 'DUPLICATE_STUDENT_COURSE_TERM'
  END AS final_reason
FROM int.v_enr_checked k;

CREATE TABLE IF NOT EXISTS int.int_enrollments (
  enrollment_id text PRIMARY KEY, student_id text NOT NULL, course_code text NOT NULL,
  section_code text NOT NULL, term_code text NOT NULL, enrolled_at timestamp NOT NULL,
  status text NOT NULL, units int NOT NULL, updated_at timestamp NOT NULL);
CREATE TABLE IF NOT EXISTS rej.rej_enrollments (
  enrollment_id text, raw_student_id text, raw_course_code text, raw_section_code text,
  raw_academic_term text, raw_enrolled_at text, raw_status text, raw_units text,
  raw_updated_at text, reject_reason text NOT NULL, rejected_at timestamptz NOT NULL DEFAULT now());

TRUNCATE int.int_enrollments, rej.rej_enrollments;

INSERT INTO int.int_enrollments
SELECT enrollment_id, student_id, course_code, section_code, term_code, enrolled_at, status, units, updated_at
FROM int.v_enr_final WHERE final_reason IS NULL;

INSERT INTO rej.rej_enrollments (enrollment_id, raw_student_id, raw_course_code, raw_section_code,
       raw_academic_term, raw_enrolled_at, raw_status, raw_units, raw_updated_at, reject_reason)
SELECT enrollment_id, raw_student_id, raw_course_code, raw_section_code,
       raw_academic_term, raw_enrolled_at, raw_status, raw_units, raw_updated_at, final_reason
FROM int.v_enr_final WHERE final_reason IS NOT NULL;