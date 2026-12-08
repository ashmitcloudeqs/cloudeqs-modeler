# Layer standards

These rules match the `dbt_transform` project. For another project, keep the pattern and
change the paths. Read `dbt-conventions` for the full rules.

## 1. Layers and names

| Layer | Name | Path (this project) | Materialization | Tag |
|---|---|---|---|---|
| Bronze | Source as loaded | Declared in `models/sources/sources.yml` | n/a | n/a |
| Silver | `s_<source>__<entity>` | `models/base-table/20_silver/silver/<source>/` | table, or incremental | `<source>_silver_full`, `<source>_silver_incremental` |
| Gold dimension | `dim_<entity>` | `models/base-table/30_gold/gold/` | table | `<source>_gold` |
| Gold fact | `fct_<process>` | `models/base-table/30_gold/gold/` | table, or incremental for snapshots | `<source>_gold` |
| BI view | `v_<name>` | `models/base-view/30_gold/gold/` | view | `vw_<source>_gold` |
| Semantic view | `<name>` | `models/base-view/30_gold/semantic_views/` | `semantic_view` | project tag |
| Seed | `<subject>_map` | `seeds/` | seed | n/a |
| Snapshot | `snap_<source>__<entity>` | `snapshots/<source>/` | snapshot | `snap_<source>` |

`<source>` is the short name of the source system (for example `sfdc`, `epic`, `sap`).
Normalized (3NF) Silver tables also use `s_`. Use a `3nf` subfolder only when the design
needs a separate normalized layer.

## 2. Dependencies

`source -> Silver -> Gold dimension and fact -> BI view -> semantic view`

- Silver reads sources and seeds only.
- Gold reads Silver and other Gold models. Gold does not read raw sources.
- A view reads Gold only.
- No model reads a model in a later layer. No cyclic `ref()`.

## 3. Materialization choice

| Condition | Choice |
|---|---|
| Small table, cheap to rebuild | table |
| Large table with a reliable change timestamp | incremental, merge on the key |
| BI view over Gold | view |
| History must not be rebuilt (daily snapshot) | incremental, merge on date and key |
| History comes from a source with no history | dbt snapshot |

Tags: a model runs in the scheduled job only if its tag is in the job selection (in this project `deployment.yml`). Check the selection. Add a tag to it when a new tag is not covered.

Incremental needs: a unique key, a change timestamp, a look-back, an empty-target rule, a
deletion rule, and a full-refresh note. Read the incremental reference in
`dbt-silver`.

## 4. Column rules

| Item | Rule |
|---|---|
| Case | lower snake_case |
| Keys | `<entity>_id` (source ID), `<entity>_key` (surrogate) |
| Dates and times | `_date` for a date, `_at` for a timestamp |
| Amounts | `<measure>_<ccy>` for a converted amount, such as `amount_usd`. Keep `amount_original` and `currency_code`. |
| Flags | `is_` or `has_`, boolean, never null in Gold |
| Counts and durations | `_count`, `_days` |
| Ratios | State 0 to 1 or 0 to 100 in the description |
| Audit | `loaded_at`, `source_changed_at` where the source has them |

## 5. YAML and tests

Write SQL and YAML together. Document each column. Use dbt Core 1.9.4 syntax: put generic
test arguments directly under the test name. See `dbt-yaml-tests`.

| Test | Where |
|---|---|
| `unique`, `not_null` | Primary key of each model |
| `unique_combination_of_columns` | Composite grain |
| `relationships` | Each required FK |
| `accepted_values` | Status, flag, and class columns |
| Singular test in `tests/` | Reconciliation, partition checks, forbidden columns |

## 6. Environment

Confirm the resolved schema before any build. In this project the `ci` target writes to
`DBT_CI_PR_<n>_SILVER` and `DBT_CI_PR_<n>_GOLD`. The `dev` target writes to the shared
`SILVER` and `GOLD` schemas. Use `ci` for a first build. Snapshots bypass this routing.

## 7. Other platforms

For a non-Snowflake or non-dbt project, keep these rules: layer order, `s_`, `fct_`, `dim_`
names, grain and key rules, tests, and the 13-section specification. Replace `source()`,
`ref()`, and the config block with the platform equivalents. Write the replacement in section 10.
