CREATE TABLE IF NOT EXISTS mart.dim_enrollment_status (
  status_key  smallint PRIMARY KEY,
  status_code text NOT NULL UNIQUE,
  status_name text NOT NULL,
  is_enrolled smallint NOT NULL,
  is_dropped  smallint NOT NULL
);
INSERT INTO mart.dim_enrollment_status VALUES
  (-1, 'UNKNOWN',  'Unknown',  0, 0),
  (1,  'ENROLLED', 'Enrolled', 1, 0),
  (2,  'DROPPED',  'Dropped',  0, 1)
ON CONFLICT (status_key) DO NOTHING;