\echo '=== Evidence 6.1: Row-level security setup (dean_ccs) ==='
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'dean_ccs') THEN
    CREATE ROLE dean_ccs LOGIN PASSWORD 'ccs_dean_pw';      -- practice password, local database only
  END IF;
END $$;

GRANT USAGE ON SCHEMA mart, shared TO dean_ccs;
GRANT SELECT ON ALL TABLES IN SCHEMA mart, shared TO dean_ccs;

ALTER TABLE mart.fct_enrollment ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS dean_ccs_sees_ccs ON mart.fct_enrollment;
CREATE POLICY dean_ccs_sees_ccs ON mart.fct_enrollment
  FOR SELECT TO dean_ccs
  USING (EXISTS (
    SELECT 1
    FROM shared.dim_student s
    JOIN shared.dim_program p   ON p.program_key  = s.program_key
    JOIN shared.dim_college col ON col.college_key = p.college_key
    WHERE s.student_key = fct_enrollment.student_key
      AND col.college_code = 'CCS'));

\echo '=== Evidence 6.1: Query as table owner (postgres) ==='
SELECT current_user, count(*) AS fact_rows FROM mart.fct_enrollment;
SELECT college_code, sum(enrolled_units) FROM mart.v_enrollment GROUP BY 1 ORDER BY 1;

\echo '=== Evidence 6.1: Query as dean_ccs ==='
SET ROLE dean_ccs;
SELECT current_user, count(*) AS fact_rows FROM mart.fct_enrollment;
SELECT college_code, sum(enrolled_units) FROM mart.v_enrollment GROUP BY 1 ORDER BY 1;
RESET ROLE;