# Model Specification: Monthly Employee Attrition by Department and Manager (HR-ATTR-001)

## 1. Header

| Item | Value |
|---|---|
| Requirement | HR-ATTR-001. "Show monthly employee attrition by department and manager." |
| Domain | HR |
| Case | New domain (no HR model or source exists in this project) |
| Status | Draft for approval |
| Date | 8 December 2026 |
| Reporting currency and unit | Not applicable. Units are people (headcount), full-time equivalent (FTE), and percent (0 to 1). |
| Repository | `dbt-snowflake-ai`, branch `claude/data-modeler-demo-72afc4` |
| HR source | Generic HR tables (`worker`, `department`, `job_history`). All names are unverified. Replace them with the real system names. |
| Writing style | ASD-STE100 rules. Not checked with a certified tool. |

Counts: this document has no counts. No HR data was available. Fill section 9 after the first load.

## 2. Build list

| No. | Item | Type | Action | Layer | Grain | Depends on | Tag | Section |
|---|---|---|---|---|---|---|---|---|
| 1 | `hr.worker` | source | NEW | Bronze | One row per worker | HR system | n/a | 3 |
| 2 | `hr.department` | source | NEW | Bronze | One row per department | HR system | n/a | 3 |
| 3 | `hr.job_history` | source | NEW | Bronze | One row per job change | HR system | n/a | 3 |
| 4 | `termination_type_map` | seed | NEW | Silver | One row per raw termination reason | none | n/a | 8 |
| 5 | `worker_type_map` | seed | NEW | Silver | One row per raw worker type | none | n/a | 8 |
| 6 | variables `hr_history_months`, `hr_anchor_date` | variable | NEW | n/a | n/a | none | n/a | 8 |
| 7 | `s_hr__worker` | s_ | NEW | Silver | One row per worker | 1, 4, 5 | `hr_silver_full` | 5 |
| 8 | `s_hr__department` | s_ | NEW | Silver | One row per department | 2 | `hr_silver_full` | 5 |
| 9 | `s_hr__job_history` | s_ | NEW | Silver | One row per worker per job version | 3 | `hr_silver_full` | 5 |
| 10 | `dim_worker` | dim_ | NEW | Gold | One row per worker | 7 | `hr_gold` | 6 |
| 11 | `dim_department` | dim_ | NEW | Gold | One row per department | 8 | `hr_gold` | 6 |
| 12 | `dim_date` | dim_ | EXISTS | Gold | One row per day | none | existing | 6 |
| 13 | `fct_worker_month` | fct_ | NEW | Gold | One row per worker per month | 7, 9, 10, 11, 12 | `hr_gold` | 6 |
| 14 | `v_hr_attrition_monthly` | view | NEW | Gold | One row per month, department, manager | 13, 10, 11 | `vw_hr_gold` | 6, 7 |
| 15 | KPI: Attrition Rate | KPI | NEW | Gold | Month, department, manager | 14 | n/a | 7 |
| 16 | KPI: Leavers | KPI | NEW | Gold | Month, department, manager | 14 | n/a | 7 |
| 17 | KPI: Average Headcount | KPI | NEW | Gold | Month, department, manager | 14 | n/a | 7 |
| 18 | KPI: Voluntary Attrition Rate | KPI | NEW | Gold | Month, department, manager | 14 | n/a | 7 |
| 19 | Tests and singular tests | test | NEW | Silver, Gold | n/a | 7 to 14 | n/a | 9 |

## 3. Sources

The source system is generic. Every table and column name below is an assumption. Replace the names with the real HR system names. Load the tables into a new schema `EDW_KPI.HR`. Declare them in `models/sources/sources.yml` as source `hr`.

### 3.1 `hr.worker` (one row per worker)

| Column | Type | Meaning | Null rule |
|---|---|---|---|
| `worker_id` | VARCHAR | Worker ID. Primary key. | Never null |
| `worker_type` | VARCHAR | Employee, contractor, intern, and so on | Null becomes `Unknown` |
| `hire_date` | DATE | First day of work | Never null |
| `termination_date` | DATE | Last working day. Null while active. | Null means active |
| `termination_reason` | VARCHAR | Raw reason code of the leaver | Null for active workers |
| `fte` | NUMBER(5,2) | Current full-time equivalent, 0 to 1 | Null becomes 1 |
| `department_id` | VARCHAR | Current department | Null allowed |
| `manager_id` | VARCHAR | Current direct manager (a `worker_id`) | Null for top manager |
| `status` | VARCHAR | Active, terminated, on leave | Never null |
| `changed_at` | TIMESTAMP_NTZ | Last change time | Never null |

### 3.2 `hr.department` (one row per department)

| Column | Type | Meaning |
|---|---|---|
| `department_id` | VARCHAR | Primary key |
| `department_name` | VARCHAR | Display name |
| `parent_department_id` | VARCHAR | Parent department. Null at the top. |

### 3.3 `hr.job_history` (one row per job change)

| Column | Type | Meaning | Null rule |
|---|---|---|---|
| `job_history_id` | VARCHAR | Primary key | Never null |
| `worker_id` | VARCHAR | Foreign key to `worker` | Never null |
| `effective_date` | DATE | First day of this job version | Never null |
| `department_id` | VARCHAR | Department in this version | Null allowed |
| `manager_id` | VARCHAR | Direct manager in this version | Null allowed |
| `job_title` | VARCHAR | Title in this version | Null allowed |
| `changed_at` | TIMESTAMP_NTZ | Last change time | Never null |

Load rule: full copy each week. Keep deleted rows if the source gives a deletion flag (assumption A-08). Do not mask at load. Restrict access to the schema (section 10, security).

Source YAML (skeleton: verify names against the real schema):

```yaml
sources:
  - name: hr
    database: edw_kpi
    schema: hr
    tables:
      - name: worker
        columns:
          - name: worker_id
            tests: [unique, not_null]
      - name: department
        columns:
          - name: department_id
            tests: [unique, not_null]
      - name: job_history
        columns:
          - name: job_history_id
            tests: [unique, not_null]
```

Discovery queries (skeleton: verify names against the real schema):

```sql
-- Key uniqueness, nulls, and date range
select count(*) as row_count,
       count(distinct worker_id) as distinct_workers,
       count_if(hire_date is null) as null_hire_dates,
       count_if(termination_date < hire_date) as bad_dates,
       min(hire_date) as first_hire, max(termination_date) as last_leave
from {{ source('hr', 'worker') }};

-- Raw values to map in the seeds
select worker_type, count(*) as n from {{ source('hr', 'worker') }} group by 1 order by n desc;
select termination_reason, count(*) as n from {{ source('hr', 'worker') }}
where termination_date is not null group by 1 order by n desc;

-- Workers with no job history, and workers with two versions on one date
select count(*) from {{ source('hr', 'worker') }} w
left join {{ source('hr', 'job_history') }} j on j.worker_id = w.worker_id
where j.worker_id is null;
select worker_id, effective_date, count(*) from {{ source('hr', 'job_history') }}
group by 1, 2 having count(*) > 1;
```

## 4. Model diagram

Pattern chosen: Silver cleaned entities plus a Gold star with a periodic snapshot fact, because the KPI needs headcount at fixed dates and a history of department and manager.

```mermaid
erDiagram
    dim_worker ||--o{ fct_worker_month : "worker"
    dim_worker ||--o{ fct_worker_month : "manager (role)"
    dim_department ||--o{ fct_worker_month : "department"
    dim_date ||--o{ fct_worker_month : "month"
    dim_department ||--o{ dim_department : "parent"
```

| Parent | Child | Key | Cardinality | Required |
|---|---|---|---|---|
| `dim_worker` | `fct_worker_month` (worker) | `worker_key` | 1 to many | Yes |
| `dim_worker` | `fct_worker_month` (manager role) | `manager_key` | 1 to many | No. Unknown member `UNKNOWN` when null. |
| `dim_department` | `fct_worker_month` | `department_key` | 1 to many | No. Unknown member `UNKNOWN`. |
| `dim_date` | `fct_worker_month` | `month_end_date` | 1 to many | Yes |
| `dim_department` | `dim_department` (parent) | `parent_department_id` | 1 to many | No |

The manager uses `dim_worker` as a role-playing dimension. No separate manager table exists.

## 5. Silver specifications

### 5.1 `s_hr__worker`

| Item | Value |
|---|---|
| Action | NEW |
| Grain | One row per worker |
| Primary key | `worker_id` |
| Materialization | table |
| Tag | `hr_silver_full` |
| Winner rule | One row per `worker_id` in the source. If two rows exist, keep the newest `changed_at`, then the largest `worker_id` as tie-break. |

| Target column | Source | Rule | Null rule | Meaning |
|---|---|---|---|---|
| `worker_id` | `worker_id` | trim | Never null | Worker ID |
| `worker_type` | `worker_type` | trim, `Unknown` when null | Never null | Raw worker type |
| `is_counted_employee` | seed `worker_type_map` | Join on lower-case raw type. Unmapped values: false. | Never null | True when the worker counts in headcount |
| `hire_date` | `hire_date` | cast DATE | Never null | First day of work |
| `termination_date` | `termination_date` | cast DATE | Null = active | Last working day |
| `leaver_type` | seed `termination_type_map` | Join on lower-case raw reason. Unmapped leaver: `other`. Null for active workers. | Null for active | `voluntary`, `involuntary`, or `other` |
| `fte` | `fte` | `coalesce(fte, 1)` | Never null | Full-time equivalent |
| `current_department_id` | `department_id` | trim | Null allowed | Current department |
| `current_manager_id` | `manager_id` | trim | Null allowed | Current direct manager |
| `source_changed_at` | `changed_at` | cast | Never null | Last change time in the source |

SQL skeleton (skeleton: verify names against the real schema):

```sql
with ranked as (
    select w.*,
           row_number() over (partition by worker_id
                              order by changed_at desc, worker_id desc) as rn
    from {{ source('hr', 'worker') }} w
)
select
    trim(r.worker_id)                                        as worker_id,
    coalesce(nullif(trim(r.worker_type), ''), 'Unknown')     as worker_type,
    coalesce(wt.is_counted_employee, false)                  as is_counted_employee,
    r.hire_date::date                                        as hire_date,
    r.termination_date::date                                 as termination_date,
    case when r.termination_date is not null
         then coalesce(tt.leaver_type, 'other') end          as leaver_type,
    coalesce(r.fte, 1)                                       as fte,
    nullif(trim(r.department_id), '')                        as current_department_id,
    nullif(trim(r.manager_id), '')                           as current_manager_id,
    r.changed_at::timestamp_ntz                              as source_changed_at
from ranked r
left join {{ ref('worker_type_map') }} wt on wt.worker_type_raw = lower(trim(r.worker_type))
left join {{ ref('termination_type_map') }} tt on tt.termination_reason_raw = lower(trim(r.termination_reason))
where r.rn = 1
```

Tests: `unique` and `not_null` on `worker_id`; `not_null` on `hire_date`; `accepted_values` on `leaver_type` (`voluntary`, `involuntary`, `other`); a singular test that `termination_date >= hire_date`.

### 5.2 `s_hr__department`

| Item | Value |
|---|---|
| Action | NEW |
| Grain | One row per department |
| Primary key | `department_id` |
| Materialization | table |
| Tag | `hr_silver_full` |

Columns: `department_id` (key), `department_name` (display name), `parent_department_id` (parent, null at top).

```sql
select trim(department_id) as department_id,
       trim(department_name) as department_name,
       nullif(trim(parent_department_id), '') as parent_department_id
from {{ source('hr', 'department') }}
```

Tests: `unique` and `not_null` on `department_id`; `relationships` from `parent_department_id` to `department_id` with `where: parent_department_id is not null`.

### 5.3 `s_hr__job_history`

| Item | Value |
|---|---|
| Action | NEW |
| Grain | One row per worker per job version |
| Primary key | `job_history_id` |
| Natural key | `worker_id`, `effective_date` (unique after deduplication) |
| Materialization | table |
| Tag | `hr_silver_full` |
| Winner rule | For the same `worker_id` and `effective_date`, keep the newest `changed_at`, then the largest `job_history_id`. |

| Target column | Source | Rule | Meaning |
|---|---|---|---|
| `job_history_id` | `job_history_id` | trim | Primary key |
| `worker_id` | `worker_id` | trim | Foreign key to `s_hr__worker` |
| `department_id` | `department_id` | trim, null allowed | Department in this version |
| `manager_id` | `manager_id` | trim, null allowed | Direct manager in this version |
| `valid_from` | `effective_date` | cast DATE | First day of this version |
| `valid_to` | calculated | Next `valid_from` minus 1 day. `9999-12-31` for the last version. | Last day of this version |
| `is_current` | calculated | True when `valid_to = 9999-12-31` | Current version flag |

```sql
with ranked as (
    select j.*,
           row_number() over (partition by worker_id, effective_date
                              order by changed_at desc, job_history_id desc) as rn
    from {{ source('hr', 'job_history') }} j
),
v as (select * from ranked where rn = 1)
select
    trim(job_history_id)                                    as job_history_id,
    trim(worker_id)                                         as worker_id,
    nullif(trim(department_id), '')                         as department_id,
    nullif(trim(manager_id), '')                            as manager_id,
    effective_date::date                                    as valid_from,
    coalesce(dateadd(day, -1, lead(effective_date::date)
             over (partition by worker_id order by effective_date)),
             '9999-12-31'::date)                            as valid_to,
    lead(effective_date) over (partition by worker_id order by effective_date) is null as is_current
from v
```

Tests: `unique` and `not_null` on `job_history_id`; `unique_combination_of_columns` on `worker_id` and `valid_from`; `relationships` from `worker_id` to `s_hr__worker` (severity `warn`); a singular test that versions of one worker do not overlap.

## 6. Gold specifications

### 6.1 `dim_worker` (NEW)

| Item | Value |
|---|---|
| Grain | One row per worker |
| Primary key | `worker_key` |
| Natural key | `worker_id` |
| SCD type | 1 (current values only). History of department and manager is in `fct_worker_month`. |
| Unknown member | `UNKNOWN` |

| Column | Rule | Meaning |
|---|---|---|
| `worker_key` | Same as `worker_id` (assumption A-14) | Key of the dimension |
| `worker_id` | From Silver | Worker ID |
| `worker_type` | From Silver | Worker type |
| `hire_date` | From Silver | First day of work |
| `termination_date` | From Silver | Last working day |
| `is_active` | `termination_date is null` | Active now |
| `worker_name` | Not in this release | Personal data. Add only with a masking rule. |

Do not add names, birth date, or pay. The attrition KPI does not need them.

```sql
select worker_id as worker_key, worker_id, worker_type,
       hire_date, termination_date, termination_date is null as is_active
from {{ ref('s_hr__worker') }}
union all
select 'UNKNOWN', 'UNKNOWN', 'Unknown', null, null, false
```

Key: the project has no key macro, so `worker_id` is the key (assumption A-14). Replace it with a verified key macro if the project adds one.

Tests: `unique` and `not_null` on `worker_key`; `unique` on `worker_id`.

### 6.2 `dim_department` (NEW)

| Item | Value |
|---|---|
| Grain | One row per department |
| Primary key | `department_key` |
| SCD type | 1 |
| Unknown member | `UNKNOWN` |

Columns: `department_key`, `department_id`, `department_name`, `parent_department_id`, `parent_department_name` (self join), `hierarchy_level` (1 at the top). Tests: `unique` and `not_null` on `department_key`.

### 6.3 `dim_date` (EXISTS)

Read only. Use it to build the month list. No change.

### 6.4 `fct_worker_month` (NEW)

| Item | Value |
|---|---|
| Grain | One row per counted worker per month, for each worker who was active in the month or at its start |
| Fact type | Periodic snapshot (monthly) |
| Primary key | `month_end_date`, `worker_id` (use `unique_combination_of_columns`) |
| Foreign keys | `worker_key` (required), `department_key` (optional, unknown member), `manager_key` (optional, unknown member), `month_end_date` (required) |
| Tag | `hr_gold` |

Rules, in this order:

1. Month list: month ends from `dim_date` between `hr_anchor_date` minus `hr_history_months` and `hr_anchor_date`.
2. Count only workers with `is_counted_employee = true`.
3. A worker is in headcount at the start of the month if `hire_date < month_start` and the worker is active on the day before the month (no termination, or `termination_date >= month_start`).
4. A worker is in headcount at the end of the month if `hire_date <= month_end` and (no termination or `termination_date > month_end`).
5. A worker is a leaver in the month if `termination_date` is between `month_start` and `month_end`.
6. The reference date of a row is the last working day in the month: `least(coalesce(termination_date, month_end), month_end)`.
7. Department and manager come from the job version that is valid on the reference date.
8. A worker who changes department in the month is counted in the reference-date department for the whole month (assumption A-04).

| Column | Rule | Measure class | Meaning |
|---|---|---|---|
| `month_end_date` | From the month list | n/a | Month end |
| `worker_key`, `worker_id` | From `dim_worker` | n/a | Worker |
| `department_key` | Job version at reference date | n/a | Department at reference date |
| `manager_key` | Job version at reference date, role of `dim_worker` | n/a | Direct manager at reference date |
| `headcount_start` | 1 or 0 (rule 3) | Semi-additive | Active at start of the month |
| `headcount_end` | 1 or 0 (rule 4) | Semi-additive | Active at end of the month |
| `fte_end` | `fte` when `headcount_end = 1`, else 0 | Semi-additive | FTE at end of the month |
| `is_leaver` | 1 or 0 (rule 5) | Additive | Left in the month |
| `leaver_type` | From Silver when `is_leaver = 1` | n/a | `voluntary`, `involuntary`, `other` |
| `termination_date` | From Silver | n/a | Last working day |

```sql
{% set anchor = ("'" ~ var('hr_anchor_date') ~ "'::date") if var('hr_anchor_date', none) else as_of_date() %}
with months as (
    select distinct date_trunc('month', date_day) as month_start,
                    last_day(date_day, 'month')   as month_end
    from {{ ref('dim_date') }}
    where date_day between dateadd(month, -{{ var('hr_history_months') }}, {{ anchor }})
                       and {{ anchor }}
),
base as (
    select m.month_start, m.month_end, w.*,
           least(coalesce(w.termination_date, m.month_end), m.month_end) as ref_date
    from months m
    join {{ ref('s_hr__worker') }} w
      on w.is_counted_employee
     and w.hire_date <= m.month_end
     and (w.termination_date is null or w.termination_date >= m.month_start)
)
select
    b.month_end                                         as month_end_date,
    coalesce(dw.worker_key, 'UNKNOWN')                  as worker_key,
    b.worker_id,
    coalesce(dd.department_key, 'UNKNOWN')              as department_key,
    coalesce(dm.worker_key, 'UNKNOWN')                  as manager_key,
    iff(b.hire_date < b.month_start
        and (b.termination_date is null or b.termination_date >= b.month_start), 1, 0) as headcount_start,
    iff(b.termination_date is null or b.termination_date > b.month_end, 1, 0)          as headcount_end,
    iff(b.termination_date is null or b.termination_date > b.month_end, b.fte, 0)      as fte_end,
    iff(b.termination_date between b.month_start and b.month_end, 1, 0)                as is_leaver,
    iff(b.termination_date between b.month_start and b.month_end, b.leaver_type, null) as leaver_type,
    b.termination_date
from base b
left join {{ ref('s_hr__job_history') }} j
       on j.worker_id = b.worker_id and b.ref_date between j.valid_from and j.valid_to
left join {{ ref('dim_worker') }} dw on dw.worker_id = b.worker_id
left join {{ ref('dim_department') }} dd on dd.department_id = coalesce(j.department_id, b.current_department_id)
left join {{ ref('dim_worker') }} dm on dm.worker_id = coalesce(j.manager_id, b.current_manager_id)
```

The skeleton uses the current department or manager when no job version matches (assumption A-05). Check that the join to `s_hr__job_history` returns at most one row for each worker and month. Test the grain.

Tests: see section 9.

### 6.5 `v_hr_attrition_monthly` (NEW)

| Item | Value |
|---|---|
| Grain | One row per month, department, and manager |
| Reads | `fct_worker_month`, `dim_department`, `dim_worker` (manager role) |
| Tag | `vw_hr_gold` |

| Column | Rule | Meaning |
|---|---|---|
| `month_end_date` | From the fact | Month end |
| `department_id`, `department_name` | From `dim_department` | Department |
| `manager_id`, `manager_name` | From `dim_worker` (manager role) | Direct manager. `Unknown` when missing. |
| `leavers` | `sum(is_leaver)` | Leavers in the month |
| `voluntary_leavers` | `sum(is_leaver) where leaver_type = 'voluntary'` | Voluntary leavers |
| `involuntary_leavers` | `sum(is_leaver) where leaver_type = 'involuntary'` | Involuntary leavers |
| `headcount_start`, `headcount_end` | `sum` | Headcount at start and end |
| `avg_headcount` | `(headcount_start + headcount_end) / 2` | Average headcount |
| `attrition_rate` | `leavers / nullif(avg_headcount, 0)` | Monthly attrition rate, 0 to 1 |
| `voluntary_attrition_rate` | `voluntary_leavers / nullif(avg_headcount, 0)` | Voluntary rate, 0 to 1 |

Row access: restrict by `department_id` or `manager_id` in the BI tool. `manager_name` is personal data. See section 10.

## 7. KPI cards

| Field | Attrition Rate | Leavers | Average Headcount | Voluntary Attrition Rate |
|---|---|---|---|---|
| Definition | Leavers in the month divided by average headcount of the month | Number of counted employees whose last working day is in the month | Mean of headcount at the start and at the end of the month | Voluntary leavers divided by average headcount |
| Formula | `sum(is_leaver) / ((sum(headcount_start) + sum(headcount_end)) / 2)` | `sum(is_leaver)` | `(sum(headcount_start) + sum(headcount_end)) / 2` | `sum(is_leaver where voluntary) / avg_headcount` |
| Grain | Month, department, manager | Same | Same | Same |
| Time basis | Calendar month, last working day | Same | Month start and month end | Same as Attrition Rate |
| Filters | Counted employees only. Contractors and interns excluded. | Same | Same | Same |
| Unit | Ratio, 0 to 1 | People | People | Ratio, 0 to 1 |
| Null rule | Null when average headcount is 0 | None | None | Null when average headcount is 0 |
| Zero rule | A department with 0 leavers has rate 0 | 0 is a valid value | 0 is a valid value | 0 is valid |
| Additivity | Non-additive. Store numerator and denominator. | Additive | Semi-additive. Do not sum across months. | Non-additive |
| Base model | `fct_worker_month` | `fct_worker_month` | `fct_worker_month` | `fct_worker_month` |
| Delivered by | `v_hr_attrition_monthly` | Same view | Same view | Same view |
| Status | NEW | NEW | NEW | NEW |

Report ratio rule: for a quarter or a year, add the monthly leavers and divide by the mean of the monthly average headcounts. Do not average the monthly rates. An annual rate is not the sum of 12 monthly rates.

KPI query (skeleton: verify names against the real schema):

```sql
select
    f.month_end_date,
    d.department_name,
    m.worker_id                                    as manager_id,
    sum(f.is_leaver)                               as leavers,
    sum(iff(f.leaver_type = 'voluntary', f.is_leaver, 0)) as voluntary_leavers,
    sum(f.headcount_start)                         as headcount_start,
    sum(f.headcount_end)                           as headcount_end,
    (sum(f.headcount_start) + sum(f.headcount_end)) / 2   as avg_headcount,
    sum(f.is_leaver)
      / nullif((sum(f.headcount_start) + sum(f.headcount_end)) / 2, 0) as attrition_rate
from {{ ref('fct_worker_month') }} f
join {{ ref('dim_department') }} d on d.department_key = f.department_key
join {{ ref('dim_worker') }} m on m.worker_key = f.manager_key
group by 1, 2, 3
```

## 8. Seeds and variables

### 8.1 Seeds

| Seed | Grain | Columns | Sample rows | Owner |
|---|---|---|---|---|
| `termination_type_map` | One row per raw reason | `termination_reason_raw`, `leaver_type` | `resignation`, `voluntary`; `dismissal`, `involuntary`; `end of contract`, `other` | HR operations |
| `worker_type_map` | One row per raw worker type | `worker_type_raw`, `is_counted_employee` | `employee`, `true`; `contractor`, `false`; `intern`, `false` | HR operations |

Config: `column_types` for all text columns as `varchar` and the flag as `boolean`. Tests: `unique` and `not_null` on the raw column; `accepted_values` on `leaver_type`. Rows are samples. Load the real values from the discovery queries in section 3.

### 8.2 Variables

| Variable | Default | Use | Production value |
|---|---|---|---|
| `hr_history_months` | 36 | Length of the month list | 36 |
| `hr_anchor_date` | `none` | Last day of the window. `none` uses `as_of_date()`. | `none` |

## 9. Data quality and tests

| Model | Test | Severity |
|---|---|---|
| `s_hr__worker` | `unique`, `not_null` on `worker_id`; `not_null` on `hire_date`; `accepted_values` on `leaver_type` | error |
| `s_hr__worker` | Singular: `termination_date >= hire_date` | error |
| `s_hr__department` | `unique`, `not_null` on `department_id`; `relationships` on `parent_department_id` | error |
| `s_hr__job_history` | `unique`, `not_null` on `job_history_id`; `unique_combination_of_columns` on `worker_id`, `valid_from` | error |
| `s_hr__job_history` | `relationships` on `worker_id` | warn |
| `s_hr__job_history` | Singular: versions of one worker do not overlap | error |
| `dim_worker` | `unique`, `not_null` on `worker_key`, `worker_id` | error |
| `dim_department` | `unique`, `not_null` on `department_key` | error |
| `fct_worker_month` | `unique_combination_of_columns` on `month_end_date`, `worker_id` | error |
| `fct_worker_month` | `relationships` on `worker_key`, `department_key`, `manager_key` | error |
| `fct_worker_month` | Singular: `is_leaver = 1` implies `headcount_end = 0` | error |
| `v_hr_attrition_monthly` | `unique_combination_of_columns` on `month_end_date`, `department_id`, `manager_id` | error |

Expected values: none yet. No HR data was available. Fill this table after the first load. Source of each value: client HR source.

| Check | Expected value | Source of the expected value |
|---|---|---|
| Counted employees in `s_hr__worker` | To be filled | Client HR source |
| Leavers in the last closed month | To be filled | HR report of the same month |
| Rows with `department_key = 'UNKNOWN'` | To be filled | Count after first build |

Validation SQL (skeleton: verify names against the real schema):

```sql
-- Grain: must return zero rows
select month_end_date, worker_id, count(*) from {{ ref('fct_worker_month') }}
group by 1, 2 having count(*) > 1;

-- Leavers must equal the source count for the same month and scope
select
  (select count(*) from {{ source('hr', 'worker') }} w
     join {{ ref('worker_type_map') }} t on t.worker_type_raw = lower(trim(w.worker_type))
    where t.is_counted_employee and w.termination_date between '<month_start>' and '<month_end>') as source_leavers,
  (select sum(is_leaver) from {{ ref('fct_worker_month') }} where month_end_date = '<month_end>') as target_leavers;

-- Headcount at end of month must equal the HR report
select sum(headcount_end) from {{ ref('fct_worker_month') }} where month_end_date = '<month_end>';

-- Workers with no matching job version (assumption A-05)
select count(*) from {{ ref('fct_worker_month') }} where department_key = 'UNKNOWN';
```

## 10. Load and build

| Step | Action |
|---|---|
| 1 | Load `hr.worker`, `hr.department`, `hr.job_history` into `EDW_KPI.HR`. Declare the source. |
| 2 | `dbt seed --select termination_type_map worker_type_map --target ci` |
| 3 | `dbt build --select s_hr__worker s_hr__department s_hr__job_history --target ci --vars '{"pr_number": <n>}'` |
| 4 | `dbt build --select dim_worker dim_department fct_worker_month v_hr_attrition_monthly --target ci --vars '{"pr_number": <n>}'` |
| 5 | Run the validation SQL. Compare with the HR report. |

| Item | Rule |
|---|---|
| Order | Source, seeds, Silver, `dim_worker`, `dim_department`, `fct_worker_month`, view, tests |
| Refresh | Weekly, Monday 06:00 local time (assumption A-07) |
| Full refresh models | None. All models are tables. |
| Backfill | A full rebuild of `fct_worker_month` covers 36 months. No other action. |
| Tags | Add `hr_silver_full`, `hr_gold`, and `vw_hr_gold` to the selection in `deployment.yml`. A new tag does not run until you add it. |
| Target schema check | The `ci` target writes to `DBT_CI_PR_<n>_SILVER` and `DBT_CI_PR_<n>_GOLD`. The `dev` target writes to the shared `SILVER` and `GOLD` schemas. Use `ci` first. |
| Security | HR data is personal data. Restrict `EDW_KPI.HR` to the HR role. Gold carries no names, birth dates, or pay. The view has `manager_name`: apply row access by department or manager. |

## 11. Assumptions

| ID | Question | Assumption | Where to change |
|---|---|---|---|
| A-01 | Which HR source? | Generic tables `worker`, `department`, `job_history`. Names unverified. | `sources.yml`, section 3 |
| A-02 | Which leavers count? | All counted employees, split by leaver type. Contractors and interns excluded. | `worker_type_map` seed |
| A-03 | How is average headcount calculated? | (Headcount at start + headcount at end) / 2. People, not FTE. FTE is a second measure (`fte_end`). | `v_hr_attrition_monthly` |
| A-04 | Which department and manager count a leaver? | Those valid on the last working day of the month. A transfer inside a month does not split the worker. | `fct_worker_month` rules 6 to 8 |
| A-05 | What if no job version matches? | Use the current department and manager from `s_hr__worker`. | `fct_worker_month` skeleton |
| A-06 | Does `job_history` hold the first version at the hire date? | Yes. If not, the current department is used for the early months. | `s_hr__job_history` |
| A-07 | Refresh time? | Weekly, Monday 06:00 local time. | `deployment.yml` |
| A-08 | Deletions in the source? | The source gives no deletion flag. A worker never leaves the table. | `s_hr__worker` |
| A-09 | Manager roll-up? | Direct manager only. No roll-up to the full management chain in this release. | New view in a later release |
| A-10 | Leaver reason values? | Raw values map to `voluntary`, `involuntary`, `other` by the seed. Unmapped values are `other`. | `termination_type_map` seed |
| A-11 | History window? | 36 months ending at `as_of_date()`. | Variables in section 8.2 |
| A-12 | Rehires? | The HR system gives a rehire a new `worker_id`. The rehire counts as a new worker. If the ID stays the same, the grain breaks. | Raise with HR before the build |
| A-13 | Part-time and leave of absence? | A worker on leave counts as active. Rate uses people, not FTE. | `fct_worker_month` rule 4 |
| A-14 | Key macro? | No key macro exists. Use `worker_id` as `worker_key`, or add a verified macro. | `dim_worker` |
| A-15 | Personal data? | No names or pay in Gold. Manager name only in the view. | Section 10, security |

Open technical risks:

1. All source names are unverified. Check them in the real HR system before the build.
2. Rehires with the same ID break the grain. Check with the discovery queries.
3. Workers with no job history use the current department. This can misplace past leavers.
4. Reason codes differ between HR systems. Review the seed with HR.

## 12. Acceptance

| No. | Check | Pass rule |
|---|---|---|
| 1 | All models in section 2 exist, each with SQL and YAML | Yes |
| 2 | `dbt build` on the `ci` target | Passes with no test failure. Report the real exit code. |
| 3 | Grain check on `fct_worker_month` | Zero duplicate rows |
| 4 | Leavers for one closed month | Equals the HR report for the same scope |
| 5 | Headcount at the end of the same month | Equals the HR report |
| 6 | Attrition rate for one department and month | Equals the hand calculation: leavers / ((start + end) / 2) |
| 7 | Contractors and interns | Not in any KPI |
| 8 | No name, birth date, or pay column in Gold | True |
| 9 | Each assumption in section 11 | Visible in a seed, variable, or model rule |
| 10 | Tags added to `deployment.yml` | Yes |

## 13. Change impact

Not applicable: new model. This specification changes no existing model.

The only change to an existing file is the job selection in `deployment.yml` (section 10).
