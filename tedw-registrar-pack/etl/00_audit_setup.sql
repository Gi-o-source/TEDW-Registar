CREATE TABLE IF NOT EXISTS audit.load_log (
  load_id            serial PRIMARY KEY,
  load_type          text NOT NULL,
  started_at         timestamptz NOT NULL DEFAULT now(),
  finished_at        timestamptz,
  source_rows        int,
  loaded_rows        int,
  rejected_rows      int,
  duplicates_removed int
);
CREATE TABLE IF NOT EXISTS audit.watermarks (
  source_table text PRIMARY KEY,
  watermark    timestamp NOT NULL,
  updated_at   timestamptz NOT NULL DEFAULT now()
);
INSERT INTO audit.watermarks (source_table, watermark) VALUES
  ('src.enrollments',    '1900-01-01 00:00:00'),
  ('src.program_shifts', '1900-01-01 00:00:00')
ON CONFLICT (source_table) DO NOTHING;
CREATE TABLE IF NOT EXISTS audit.test_results (
  test_id     serial PRIMARY KEY,
  load_id     int,
  run_at      timestamptz NOT NULL DEFAULT now(),
  test_name   text NOT NULL,
  test_type   text NOT NULL,
  table_name  text NOT NULL,
  failed_rows bigint NOT NULL,
  status      text NOT NULL
);