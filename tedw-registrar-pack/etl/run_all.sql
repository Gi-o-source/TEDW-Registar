\set ON_ERROR_STOP on
\i etl/00_audit_setup.sql
INSERT INTO audit.load_log (load_type) VALUES (:'load_type') RETURNING load_id \gset
\i etl/10_stage.sql
\i etl/20_clean.sql
\i etl/30_dims.sql
\i etl/35_scd2_students.sql
\i etl/40_fact.sql
\i etl/50_audit_tests.sql