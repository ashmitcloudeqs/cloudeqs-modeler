# KPI modeling

Write one card for each KPI. The card goes in section 7 of the specification.

## 1. KPI card

| Field | Content |
|---|---|
| Name | Business name |
| Definition | One sentence in business words |
| Formula | Exact formula with column names |
| Numerator, denominator | For a ratio. Both must be stored or derivable. |
| Grain | The grain at which the KPI is calculated |
| Time basis | Which date. Calendar or fiscal. Period type. |
| Filters | Status, deleted, type, and other rules |
| Unit | Currency code, count, days, percent (0 to 1 or 0 to 100) |
| Null rule | What happens when an input is null |
| Zero rule | What happens when an input or a denominator is zero |
| Additivity | Additive, semi-additive, or non-additive |
| Base model and columns | `fct_` or `dim_` model and the columns used |
| Delivered by | View or semantic metric |
| Owner | Business owner |
| Status | EXISTS, CHANGE, or NEW |

## 2. From KPI to model

1. List the nouns in the formula. Each noun is an entity or a measure.
2. Find the process that creates the measure. That process is the fact. Write its grain.
3. List the "by" words in the requirement (by region, by rep, by month). Each is a dimension attribute.
4. Check that each dimension is conformed with the other facts.
5. Check that each KPI input is at, or below, the grain of the fact.
6. Place derived flags and measures in Gold, not in Silver.

## 3. Rules for ratios and averages

- Compute a ratio from a sum and a count at the report grain. Never average averages.
- Store the numerator and the denominator in the view so that a BI tool can re-aggregate.
- State the zero-denominator result (null, or zero). Choose null for undefined rates.
- A rate has one population in its numerator and its denominator. State both filters.
- Show excluded rows as a count beside the KPI when a rule removes rows (null probability, bad dates).
- A header amount repeated on line rows must not be summed at line grain.

## 4. Additivity and time

| Class | Across entities | Across time |
|---|---|---|
| Additive | Sum | Sum |
| Semi-additive | Sum | Last value, average, or period end |
| Non-additive | Recompute | Recompute |

## 5. KPI query skeleton

Give one query for each KPI. Use the pattern in [SQL patterns](sql-patterns.md), section 8.
Test the query against one known period and compare with the source system.

## 6. Semantic layer

When the project has a semantic view, add one metric for each certified KPI. Keep
the grain and relationship cardinality of the base tables. Guard mixed-currency
sums. Hand over to `dbt-semantic-view`.

## 7. Common KPI shapes

| Shape | Model need |
|---|---|
| Count of events | Transaction fact, count of the key |
| Sum of an amount | Transaction fact, amount in the reporting unit |
| Rate (A / B) | Both counts stored; population filters stated |
| Average | Sum and count stored |
| Duration (days between two events) | Two dates on one row (accumulating snapshot) |
| Balance at a date | Periodic snapshot |
| Cohort or retention | Cohort date on the entity; activity fact by period |
| Funnel or conversion | Stage dimension with order; one row per entity per stage, or an accumulating snapshot |
| Forecast or target | Separate fact at the target grain; do not mix with actuals |
| Distinct count | State the entity to count; check fan-out |
