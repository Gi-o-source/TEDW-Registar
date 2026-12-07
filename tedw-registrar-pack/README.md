# TEDW office pack: Registrar: enrollment and sectioning

CSELEC1C Data Warehousing · Course Project: Thomasian Enterprise Data Warehouse · assigned to **Project Group 1**

Everything your group needs to build this office's data mart is in this folder. Make a new GitHub repository
for your group, copy this folder into it, and work there. The data is practice data made for this course.
It is not real student data.

## What you are given, and what you build

| Given | Where |
|---|---|
| The shared dimensions every mart uses, already loaded with data | `shared/01_shared_dimensions.sql` |
| Your office's raw source data (SQL for `psql`, and the same rows as CSV) | `source/01_registrar_source.sql`, `source/csv/` |
| A change batch that arrives after your first load | `source/02_registrar_changes.sql` |
| What each source column means and what counts as valid | `docs/00_source_data_dictionary.md` |
| The class standards every group follows | `docs/01_team_contract.md` |
| The bus matrix to fill in your row | `docs/02_bus_matrix.md` |
| What to put in your PDF, criterion by criterion | `docs/03_evidence_checklist.md` |
| How to start a dashboard tool (the dashboard is optional) | `docs/04_dashboard_quick_start.md` |
| Templates | `docs/05_lineage_template.md`, `docs/06_runbook_template.md`, `docs/07_peer_evaluation_form.md` |
| The words used in the project, in plain terms | `docs/08_glossary.md` |

There is **no pre-made mart**. Staging, cleaning, the fact and your own dimensions, the tests, the loads,
the queries, the governed metric, security and the runbook are your work. Reuse the patterns you built in the
Campus Store case study.

## Set up (10 minutes)

You need PostgreSQL 16 with `psql`. In a terminal, inside this folder (not inside `psql`):

```
createdb tedw
psql -d tedw -f shared/01_shared_dimensions.sql
psql -d tedw -f source/01_registrar_source.sql
psql -d tedw
```

Each file prints row counts when it finishes. To start over at any time: `dropdb tedw`, then run the commands again.

**Rules for the source.** Schema `src` is the office's system. Read from it, never edit it by hand. Only the
numbered files change it. Run each of them **once**, in order.

**Rules for the shared dimensions.** Schema `shared` is the same for all six groups. Use its keys in your fact.
Do not change its keys or codes. If you think something in it is wrong, tell your teacher.

## What happens in the source, and when

| File | What happened | You use it for |
|---|---|---|
| `source/01_registrar_source.sql` | The first extract. Load date to use: **2026-06-07** | First full load, cleaning, tests, audit totals |
| `source/02_registrar_changes.sql` | Late-encoded enrollments for 2025-2, students who dropped a course (the same `enrollment_id`, new status, newer `updated_at`), and newly approved program shifts. | Incremental (CDC) load. Write down your watermark **before** you run it |
| A third file, given in class on presentation day | The office's system is upgraded. You are not told what changes. | **Long Test 4**, taken by your group right after the presentations. It is not part of the project PDF |

## Your mart

**Fact table.** `fct_enrollment`, a **transaction** fact. Grain: **one row per student per course per term.**

**Facts.** `units`, `is_enrolled` (1 or 0), `is_dropped` (1 or 0).

**Dimensions.** `dim_student`, `dim_course`, `dim_section`, `dim_term`, `dim_date` (the enrollment date). All are shared. You may add your own, for example `dim_enrollment_status`.

This is the starting point, not the finished design. The star schema, the SCD type of each attribute and
the reasons are your group's work (Data Architect).

## Business questions

Your mart must answer five questions. Start from these. You may replace up to two with your own.

| # | Question |
|---|---|
| Q1 | How many students and how many units are enrolled per college, per program and per term, with a subtotal at each level and a grand total? |
| Q2 | Which sections fill first? Show the fill rate (enrolled students divided by capacity) of each section and the 10 fullest. |
| Q3 | What is the drop rate of each course in each term? |
| Q4 | Rank the courses of each college by number of enrolled students in each term. |
| Q5 | For students who shifted program: count their 2025-1 enrollments under the program they were in at that time, not their program today. |

At least one answer must use `ROLLUP` or `CUBE` with subtotals checked against the grand total, and at least
one must use a window function.

## Your deep-dive topic

**SCD Type 2 when a student shifts program.** File 02 adds program shifts that take effect on 2026-06-01. In your copy of `shared.dim_student`, close the old row of each shifted student and add a new one (use `student_key` 1001 and up for new rows). Show one student before and after, and show that the 2025-2 enrollments still point to the old row.

The deep dive is graded inside the rubric criterion it belongs to. `docs/03_evidence_checklist.md` says where.

## Row-level security for this mart

One policy is enough: a college dean role that sees only the enrollments of students in that college. Test it by connecting as that role.

## How you know your numbers are right

You are not given the expected totals. Your proof is your own audit query: source rows = loaded rows
+ rejected rows + duplicates removed, and every difference is explained. Run it after every load.
Your teacher has the expected counts for each step and will compare.

## Files in `source/csv/`

- `enrollments.csv`
- `enrollments_changes.csv`
- `program_shifts.csv`
- `program_shifts_changes.csv`
- `sections.csv`

The CSV files hold the same rows as the SQL files. Use them if your group loads with dbt or Python.
An empty value in a CSV arrives as `NULL` in the database.

## Rebuild the mart on a fresh laptop

Run these commands in order from the repository root (`psql` or pgAdmin PSQL Tool):

```bash
createdb tedw
psql -d tedw -f shared/01_shared_dimensions.sql
psql -d tedw -f source/01_registrar_source.sql
psql -d tedw -v load_type=full -f etl/run_all.sql

# Apply change batch and run incremental load
psql -d tedw -f source/02_registrar_changes.sql
psql -d tedw -v load_type=incremental -f etl/run_all.sql

# Build governed metric view, apply RLS, and verify
psql -d tedw -f sql/53_metric_view.sql
psql -d tedw -f sql/61_rls.sql
psql -d tedw -f sql/35_test_results.sql
psql -d tedw -f sql/39_rerun_totals.sql
```
