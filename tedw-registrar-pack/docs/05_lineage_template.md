# Data Lineage: Registrar Mart

End-to-end flow from raw Registrar source extracts to the governed metric view and analytical queries.

```mermaid
flowchart LR
    SRC_FILES["source/01_registrar_source.sql<br/>source/02_registrar_changes.sql"] --> SRC["src.enrollments<br/>src.sections<br/>src.program_shifts"]
    SRC -->|"etl/10_stage.sql<br/>(1:1 copy + _loaded_at)"| STG["stg.stg_enrollments<br/>stg.stg_sections<br/>stg.stg_program_shifts"]
    STG -->|"etl/20_clean.sql<br/>(dedup, normalize, rules)"| INT["int.v_enr_norm -> int.v_enr_checked<br/>-> int.v_enr_final -> int.int_enrollments"]
    STG -->|"etl/20_clean.sql<br/>(failed rules / grain dupes)"| REJ["rej.rej_enrollments"]
    STG -->|"etl/35_scd2_students.sql<br/>(watermark: approved_at)"| SCD2["shared.dim_student<br/>(SCD Type 2: key >= 1001)"]
    SHARED["shared.dim_date, dim_term,<br/>dim_course, dim_section,<br/>dim_program, dim_college"] --> FCT
    SCD2 --> FCT
    DIMS["mart.dim_enrollment_status<br/>(etl/30_dims.sql)"] --> FCT
    INT -->|"etl/40_fact.sql<br/>(watermark: updated_at)"| FCT["mart.fct_enrollment"]
    FCT -->|"etl/50_audit_tests.sql<br/>(completeness, validity,<br/>uniqueness, freshness)"| AUDIT["audit.test_results<br/>audit.load_log<br/>audit.watermarks"]
    FCT -->|"sql/53_metric_view.sql"| VIEW["mart.v_enrollment<br/>(governed metric: enrolled_units)"]
    VIEW --> BI["sql/51_q1_to_q5.sql<br/>sql/61_rls.sql (dean_ccs)"]
```
