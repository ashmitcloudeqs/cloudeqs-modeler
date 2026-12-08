# SQL patterns

Use these skeletons in the specification. Replace the names in `<angle brackets>`.
Mark each query "skeleton: verify names against the real schema". The dialect is
Snowflake with dbt `source()` and `ref()`. Generic SQL notes follow each pattern.

## 1. Source discovery

Run these read-only queries on each new source. Put the result counts in section 3 or 9.

```sql
-- Row count, key uniqueness, null rate
select
    count(*)                                              as row_count,
    count(distinct "<key_column>")                        as distinct_keys,
    count_if("<key_column>" is null)                      as null_keys,
    count_if("<column>" is null) / nullif(count(*), 0)    as null_rate
from {{ source('<source>', '<table>') }};

-- Value variants of a text column (spelling, case, blanks)
select lower(trim("<column>")) as value_clean, count(*) as row_count
from {{ source('<source>', '<table>') }}
group by 1
order by row_count desc;

-- Date range and freshness
select min("<date_column>") as first_date, max("<date_column>") as last_date,
       max("<change_timestamp>") as last_change
from {{ source('<source>', '<table>') }};

-- Orphan foreign keys
select count(*) as orphan_count
from {{ source('<source>', '<child>') }} c
left join {{ source('<source>', '<parent>') }} p on c."<fk>" = p."<key>"
where c."<fk>" is not null and p."<key>" is null;
```

Generic SQL: replace `count_if(x)` with `sum(case when x then 1 else 0 end)`.

## 2. Silver skeleton (source-aligned)

```sql
-- s_<source>__<entity>
select
    "<Key>"::varchar                       as <entity>_id,
    nullif(trim("<Name>"), '')             as <entity>_name,
    "<Amount>"::number(18,2)               as amount,
    "<CurrencyCode>"                       as currency_code,
    "<ChangedAt>"::timestamp_ntz           as source_changed_at,
    coalesce("<IsDeleted>", false)         as is_deleted,    -- keep; filter in Gold
    <loaded_at_expression>                 as loaded_at
from {{ source('<source>', '<table>') }}
```

Rules: quote source identifiers exactly. Rename to snake_case. Cast types. Keep deletion
flags. Add no KPI logic.

## 3. Deduplication with a tie-break

```sql
select * from (
    select
        s.*,
        row_number() over (
            partition by <entity_id>
            order by source_changed_at desc nulls last,   -- newest change wins
                     <stable_id> desc                      -- tie-break: stable, deterministic
        ) as rn
    from <staged_cte> s
)
where rn = 1
```

State the winner rule and the tie-break in the specification. Never use an arbitrary row.
Generic SQL: replace `nulls last` with `case when ... is null then 1 else 0 end`. Snowflake
also supports `qualify row_number() over (...) = 1`.

## 4. Incremental merge

```sql
{{ config(materialized='incremental', incremental_strategy='merge', unique_key='<entity>_id') }}

select ...
from {{ source('<source>', '<table>') }} src
{% if is_incremental() %}
where src."<ChangedAt>" >= (
    select coalesce(dateadd(day, -{{ var('<lookback_days>', 3) }}, max(source_changed_at)),
                    '1900-01-01'::timestamp_ntz)
    from {{ this }}
)
{% endif %}
```

State: the change timestamp, the look-back, the empty-target case, and the deletion rule.
A watermark plus a merge does not capture a hard delete. Add a live-ID table, a full
refresh, or a delete step. Reuse a project macro when one exists.

## 5. Gold dimension with surrogate key and unknown member

```sql
-- dim_<entity>
with src as (
    select <entity>_id, <entity>_name, <attribute_1>, <attribute_2>
    from {{ ref('s_<source>__<entity>') }}
    where not is_deleted
),
unknown as (
    select 'UNKNOWN' as <entity>_id, 'Unknown <entity>' as <entity>_name,
           'Unknown' as <attribute_1>, 'Unknown' as <attribute_2>
)
select
    {{ <surrogate_key_macro>(['<entity>_id']) }} as <entity>_key,
    *
from (select * from src union all select * from unknown)
```

Use a verified key macro. Build the key from the full natural tuple. Add the unknown
member to every dimension. If the project has no key macro and no package for it:
use the single natural key as the key; for a tuple, use
`md5(to_json(array_construct(<part_1>, <part_2>)))` (an ordered, typed tuple; no
delimiter collision). Reject null required parts. Record the choice in section 11.

## 6. Dimension with history (SCD type 2)

```sql
select
    {{ <surrogate_key_macro>(['<entity>_id', 'valid_from']) }} as <entity>_version_key,
    <entity>_id,
    <tracked_attribute>,
    valid_from,
    coalesce(lead(valid_from) over (partition by <entity>_id order by valid_from),
             '9999-12-31'::timestamp_ntz)                      as valid_to,
    lead(valid_from) over (partition by <entity>_id order by valid_from) is null as is_current
from <change_history_cte>
```

Fact join rule: `f.event_at >= d.valid_from and f.event_at < d.valid_to`. When no version
matches, use the unknown member. A dbt snapshot is an alternative when the source has no history.

## 7. Gold fact skeleton

```sql
-- fct_<process>
select
    e.<event_id>,
    coalesce(d1.<dim_1>_key, '<unknown_key_1>') as <dim_1>_key,
    coalesce(d2.<dim_2>_key, '<unknown_key_2>') as <dim_2>_key,
    e.<event_date>,
    e.amount_original,
    e.currency_code,
    {{ to_reporting_currency('e.amount_original', 'r.rate') }} as amount_<ccy>,   -- state rate direction
    case when e.<status> in ('<closed_values>') then true else false end as is_closed
from {{ ref('s_<source>__<event>') }} e
left join {{ ref('dim_<dim_1>') }} d1 on e.<dim_1_id> = d1.<dim_1>_id
left join {{ ref('dim_<dim_2>') }} d2 on e.<dim_2_id> = d2.<dim_2>_id
left join <rate_cte> r on r.currency_code = e.currency_code
where not e.is_deleted
```

Use left joins. Never turn a left join into an inner join to drop facts silently. Check that
each join keeps the grain (see the grain check in pattern 9). In this project the existing
macro is `to_usd(amount, rate)`, which divides by the rate: verify the rate direction.

## 8. KPI query (ratio from a sum and a count)

```sql
-- <KPI name>: <formula in words>
select
    <report_dimension_columns>,
    sum(case when <numerator_filter> then 1 else 0 end)   as numerator_count,
    sum(case when <denominator_filter> then 1 else 0 end) as denominator_count,
    sum(case when <numerator_filter> then 1 else 0 end)
      / nullif(sum(case when <denominator_filter> then 1 else 0 end), 0) as <kpi_name>,
    sum(case when <excluded_rule> then 1 else 0 end)      as excluded_count
from {{ ref('fct_<process>') }}
where <common_filter>
group by <report_dimension_columns>
```

For an amount KPI use `sum(<measure>)`. For an average use `sum(<measure>) / nullif(count(<measure>), 0)`.
Show the excluded count beside the value.

## 9. Validation and reconciliation

```sql
-- Grain check: must return zero rows
select <grain_columns>, count(*) from {{ ref('<model>') }}
group by <grain_columns> having count(*) > 1;

-- Orphan keys in a fact: must return zero rows
select f.<fk> from {{ ref('fct_<process>') }} f
left join {{ ref('dim_<entity>') }} d on f.<fk> = d.<entity>_key
where d.<entity>_key is null;

-- Source-to-target count (state the filter that explains each difference)
select
    (select count(*) from {{ source('<source>', '<table>') }} where not coalesce("<IsDeleted>", false)) as source_rows,
    (select count(*) from {{ ref('fct_<process>') }})                                                    as target_rows;

-- Sum check (same unit): difference must be within the stated tolerance
select
    (select sum("<Amount>") from {{ source('<source>', '<table>') }} where <same_filter>) as source_sum,
    (select sum(amount_original) from {{ ref('fct_<process>') }})                           as target_sum;

-- Partition check (accepted plus rejected equals input)
select
    (select count(*) from {{ ref('s_<source>__<entity>') }}) as input_rows,
    (select count(*) from {{ ref('<accepted_model>') }}) + (select count(*) from {{ ref('<quarantine_model>') }}) as output_rows;
```

Write each check as a dbt singular test when it must fail the build.

## 10. Before-and-after comparison (change cases)

```sql
-- Old rule versus new rule for the same periods
select
    coalesce(o.period, n.period) as period,
    o.kpi_value as old_value,
    n.kpi_value as new_value,
    n.kpi_value - o.kpi_value   as difference
from <old_kpi_query> o
full outer join <new_kpi_query> n on o.period = n.period
order by period;

-- Lineage lookup: models that depend on the changed model
-- (run in the shell)  dbt ls --select <changed_model>+ --output name
```

Explain each non-zero difference by one rule change. Put the result in section 13.

## 11. Month spine and as-was join (period facts)

```sql
-- fct_<process>_month: one row per entity per month end, as it was at that date
with spine as (
    select last_day(date_day, 'month') as month_end_date
    from {{ ref('dim_date') }}
    where date_day between '<window_start>' and '<window_end>'
    group by 1
)
select
    s.month_end_date,
    h.<entity>_id,
    h.<tracked_attribute>
from spine s
join {{ ref('s_<source>__<entity>_history') }} h
  on h.effective_at::date <= s.month_end_date
 and (h.end_at is null or h.end_at::date > s.month_end_date)   -- version valid at month end
```

Grain: one row per entity per month end. When the history has only change rows, set
`end_at` with `lead(effective_at)` first (see pattern 6). Count a leaver in the month
of the leave date, and count headcount at month end. State both rules in the KPI card.
Test the grain with `unique_combination_of_columns` on month end and entity key.
