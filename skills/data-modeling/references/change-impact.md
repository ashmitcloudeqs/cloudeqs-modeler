# Change impact (new KPI, changed KPI, enhancement)

Use this file when the model exists. The result is section 13 of the specification.

## 1. Classify the change

| Change | Example | Risk |
|---|---|---|
| Add a KPI on existing data | New ratio from existing columns | Low |
| Add a column | New attribute on a dimension | Low |
| Change a KPI formula | New filter, new denominator | High: reported values change |
| Add a source | New table feeds a dimension | Medium |
| Change a key | New natural key | High: joins and history break |
| Change a grain | Order to order line | High: counts and sums change |
| Change history rule | SCD 1 to SCD 2 | High: backfill needed |
| Change a unit or currency rule | New rate rule | High |
| Remove or rename a column or model | Deprecation | High: consumers break |

## 2. Impact analysis steps

1. Find the model that holds the item. Use the project graph (`dbt ls --select <model>+`) or the lineage in the DDL.
2. List downstream models, views, semantic metrics, and tests. List known consumers.
3. For each affected item write one row: item, effect, action.
4. Decide the compatibility path (section 3).
5. Decide the data action: refresh, full refresh, backfill, or snapshot rebuild.
6. List the tests to add or change. Never weaken a test to pass.
7. Write the before-and-after KPI check (see [SQL patterns](sql-patterns.md), section 10).

## 3. Compatibility rules

| Rule | Detail |
|---|---|
| Add, do not replace | Add a new column or a new model. Keep the old one until consumers move. |
| Keep names at interfaces | Do not rename a column that a view or a tool uses. |
| Deprecate in steps | Mark as deprecated in the YAML description. Remove in a later release. |
| Version a breaking KPI | Keep the old KPI. Add the new KPI with a new name. Remove the old one after sign-off. |
| Change of grain | Build a new model at the new grain. Do not change the old model in place. |
| Change of key | Add the new key. Keep the old key. Migrate joins. Then drop. |

## 4. Data actions

| Change | Action |
|---|---|
| New column on an incremental model | Full refresh, or backfill the column |
| Changed rule on an incremental model | Full refresh |
| New SCD 2 history | Build from the history source. Document the start date. Old facts keep the unknown or earliest version. |
| New source table | Load first. Declare. Build in order. |
| Rate or unit change | Rebuild every model that converts. Check that no amount converts twice. |

State the full-refresh models in section 10 of the specification.

## 5. Before-and-after check

Run the KPI with the old rule and with the new rule for the same periods. Show both
values and the difference. Explain each difference by a rule change. An unexplained
difference is a defect.

## 6. Change log row

| Field | Content |
|---|---|
| ID | CH-001 |
| Date | Date of the change |
| Item | Model, column, or KPI |
| Change | What changed, in one sentence |
| Reason | Requirement or request |
| Effect on values | None, or old value and new value |
| Action | Refresh, full refresh, backfill, deprecate |
| Owner | Person who approves |
