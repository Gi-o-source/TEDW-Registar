# Runbook: Registrar Mart (Group 1)

| Situation | What to do | Command or file |
|---|---|---|
| First load on a fresh laptop | Create `tedw`, load shared dimensions, load source extract, then run full ETL via `psql` or pgAdmin PSQL Tool. | `createdb tedw`<br>`psql -d tedw -f shared/01_shared_dimensions.sql`<br>`psql -d tedw -f source/01_registrar_source.sql`<br>`psql -d tedw -v load_type=full -f etl/run_all.sql` |
| A new change file arrives | Record current watermarks (`sql/37_incremental_checks.sql`), apply change batch once, then run incremental ETL. | `psql -d tedw -f source/02_registrar_changes.sql`<br>`psql -d tedw -v load_type=incremental -f etl/run_all.sql` |
| A test fails or the freshness alert fires | Inspect `audit.test_results` (`sql/35_test_results.sql`) and `rej.rej_enrollments` (`sql/32_rule_counts.sql`); fix rule or contact source office before releasing mart. | `psql -d tedw -f sql/35_test_results.sql`<br>`psql -d tedw -f sql/32_rule_counts.sql` |
| The load stopped halfway | Because `ON_ERROR_STOP` is on and watermarks only update at the end of `35_scd2_students.sql` and `40_fact.sql`, fix the error and re-run `etl/run_all.sql`. | `psql -d tedw -v load_type=rerun -f etl/run_all.sql` |
| Run the whole load again safely | Re-run `etl/run_all.sql`; `stg_`/`int_`/`rej_` truncate and `fct_enrollment`/`dim_student` are idempotent. Verify totals match via `sql/39_rerun_totals.sql`. | `psql -d tedw -v load_type=rerun -f etl/run_all.sql`<br>`psql -d tedw -f sql/39_rerun_totals.sql` |
| Take a backup | Dump the `tedw` database in custom format before any risky change or upgrade. | `pg_dump -Fc -d tedw -f tedw_backup.dump` |
| Restore after a table is lost | Recreate `tedw` (or restore cleanly) from the latest dump and verify row counts with `sql/39_rerun_totals.sql`. | `pg_restore -d tedw --clean --if-exists tedw_backup.dump`<br>`psql -d tedw -f sql/39_rerun_totals.sql` |
| The source adds or renames a column | Run `sql/38_schema_check.sql` to compare `src` vs `stg` columns; update `etl/10_stage.sql`, `etl/20_clean.sql`, and `etl/40_fact.sql` as needed. | `psql -d tedw -f sql/38_schema_check.sql` |

**Who to call:**
* **Data Architect (Cedrick John B. Leocadio):** Schema changes, grain, SCD Type 2 design (Backup: ETL Engineer)
* **ETL Engineer (Gio Joaquin H. Sia):** Staging, cleaning, incremental loads, reruns (Backup: Data Architect)
* **Data Steward (Gabriel Benedict S. Panal):** Audit totals, data-quality tests, rejects, RLS (Backup: Data Architect)
* **Performance Tuner (Dekster Faundy):** Indexes, `EXPLAIN (ANALYZE, BUFFERS)`, backup & recovery (Backup: ETL Engineer)
* **Query Analyst (Ueri Augustine O. Bolo):** Business SQL `Q1`–`Q5`, `mart.v_enrollment` governed metric (Backup: Data Steward)
