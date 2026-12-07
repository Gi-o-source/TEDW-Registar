CREATE TABLE IF NOT EXISTS stg.stg_enrollments     (LIKE src.enrollments,     _loaded_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE IF NOT EXISTS stg.stg_sections        (LIKE src.sections,        _loaded_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE IF NOT EXISTS stg.stg_program_shifts  (LIKE src.program_shifts,  _loaded_at timestamptz NOT NULL DEFAULT now());

TRUNCATE stg.stg_enrollments, stg.stg_sections, stg.stg_program_shifts;

INSERT INTO stg.stg_enrollments (enrollment_id, student_id, course_code, section_code, academic_term, enrolled_at, status, units, updated_at)
SELECT enrollment_id, student_id, course_code, section_code, academic_term, enrolled_at, status, units, updated_at FROM src.enrollments;

INSERT INTO stg.stg_sections (academic_term, course_code, section_code, capacity, schedule, room)
SELECT academic_term, course_code, section_code, capacity, schedule, room FROM src.sections;

INSERT INTO stg.stg_program_shifts (shift_id, student_id, from_program, to_program, effective_date, approved_at)
SELECT shift_id, student_id, from_program, to_program, effective_date, approved_at FROM src.program_shifts;

-- Evidence 3.1: the counts must be equal
SELECT 'enrollments' AS table_name,
       (SELECT count(*) FROM src.enrollments) AS src_rows,
       (SELECT count(*) FROM stg.stg_enrollments) AS stg_rows
UNION ALL SELECT 'sections',
       (SELECT count(*) FROM src.sections), (SELECT count(*) FROM stg.stg_sections)
UNION ALL SELECT 'program_shifts',
       (SELECT count(*) FROM src.program_shifts), (SELECT count(*) FROM stg.stg_program_shifts);