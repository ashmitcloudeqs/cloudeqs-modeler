# Modeling concepts and decision rules

Use this file to decide. Write only the decision in the specification, with one line of
reason. Do not copy definitions into the output.

## 1. Model levels

| Level | Content | When |
|---|---|---|
| Conceptual | Business entities and relationships, glossary terms | Always, as a short list in section 4 |
| Logical | Entities, attributes, keys, cardinality, no platform detail | Section 4 and sections 5 and 6 |
| Physical | Tables, types, materialization, clustering | Sections 5, 6, and 10 |

Keep a glossary row for each business term that a KPI uses. Keep a data dictionary row
(column, type, meaning, null rule) for each output column.

## 2. Entities and relationships

- State cardinality (1:1, 1:N, N:M) and optionality (required or optional) for each
  relationship. Resolve N:M with a bridge or an intersection table that has its own grain.
- Subtypes: use one table with a type column when attributes are mostly shared. Use
  separate tables when attributes differ much. State the reason.
- Hierarchies: parent-child (self reference), level-based (fixed depth), or ragged
  (variable depth). For a ragged hierarchy, store the parent link in Silver and a
  flattened path or a bridge in Gold. Never create a cyclic `ref()`.
- Reference and master data: one owner, one key, one table. Use a seed for a small
  mapping that a business user can edit. Use a table for a large or fast-changing list.

## 3. Keys

| Key | Rule |
|---|---|
| Natural or business key | Take from the source. Keep it even when you add a surrogate key. Test it. |
| Surrogate key | Add in Gold dimensions. Build it from the full natural tuple with a verified macro. |
| Composite key | Test with `unique_combination_of_columns`. Test each required part `not_null`. |
| Foreign key | State required or optional. Required FK values must exist in the parent, or map to the unknown member. |
| Source scope | With many sources or tenants, include the source or tenant in the key. Do not merge identities without an agreed matching rule. |

Never hash an ambiguous concatenation. Do not use a hash as proof of uniqueness.

## 4. Grain

Write the grain as one sentence: "One row per ...". Write it before the columns. A
change of grain is a breaking change: see [change impact](change-impact.md). A surrogate
key does not repair a wrong grain.

## 5. Normalization

| Form | Check |
|---|---|
| 1NF | Values are atomic for the business. Repeating groups become child rows. |
| 2NF | No attribute depends on a part of a composite key. |
| 3NF | For each dependency X to A, X is a key, or A is part of a key. Move transitive groups to their owner entity. |
| BCNF | Stricter: every determinant is a key. Use only when a design needs it. |

Record functional dependencies from business rules, not only from sample data. Check that
a decomposition is lossless (rejoin gives the same rows). Denormalize on purpose, and only
in Gold. Write the reason.

## 6. Dimensional modeling (Gold)

| Concept | Rule |
|---|---|
| Star schema | Default. One fact, many dimensions. |
| Snowflake schema | Use an outrigger only for a large, shared, slow-changing attribute set. |
| Bus matrix | Rows are processes, columns are conformed dimensions. Include it when two or more facts exist. |
| Conformed dimension | One definition for a dimension shared by many facts (for example date, customer). |
| Transaction fact | One row per event. Additive measures. |
| Periodic snapshot | One row per entity per period (day, month). Balances are semi-additive. |
| Accumulating snapshot | One row per process instance, with milestone dates updated in place. |
| Factless fact | Records that an event happened, or that a relationship exists. No measure. |
| Aggregate fact | Pre-summed copy for speed. State the source fact and the grain. |
| Degenerate dimension | Transaction number kept on the fact. No dimension table. |
| Junk dimension | One table for several low-cardinality flags. |
| Role-playing dimension | One dimension used many times (created date, close date). Use one view or alias for each role. |
| Bridge | Resolves N:M between a fact and a dimension. Add a weight column if you must allocate. |
| Mini-dimension | Splits fast-changing attributes from a large dimension. |
| Date and time | One `dim_date`. Add fiscal columns when the business needs them. Put time of day in a separate dimension or column. |
| Unknown member | One row in each dimension for missing or late keys. Facts point to it. Never drop a fact. |

Measure additivity:

| Class | Example | Rule |
|---|---|---|
| Additive | Amount, quantity | Sum on all dimensions |
| Semi-additive | Balance, headcount | Sum across entities, not across time. Use last value or average over time. |
| Non-additive | Ratio, rate, price | Store the numerator and the denominator. Compute at the report grain. |

## 7. History and time

| Need | Pattern |
|---|---|
| Current state only | SCD type 1 (overwrite) |
| Never change | SCD type 0 |
| Full history of an attribute | SCD type 2: `valid_from`, `valid_to`, `is_current`, version key |
| Previous value only | SCD type 3 |
| Fast-changing attribute | Mini-dimension (type 4) |
| Hybrid | Type 6, only with a stated reason |
| Business validity versus load time | Bi-temporal: keep valid time and transaction time as two pairs of columns |
| As it was on a past date | Periodic snapshot, or type 2 plus an effective-date join |
| Late-arriving fact | Join the dimension version valid at the event time. If none exists, use the unknown member and re-key later. |
| Late-arriving dimension | Insert a placeholder row. Update it when the real row arrives. |
| Deletion | Keep a deletion flag in Silver. Filter in Gold on purpose. |

State for each dimension: SCD type, the attributes that trigger a new version, and the
join rule for facts.

## 8. Pattern choice

| Pattern | Choose when |
|---|---|
| Silver cleaned entities plus Gold star | Default for reporting and KPIs |
| Normalized (3NF) Silver | Many sources feed one entity, or integrity matters more than speed |
| Data Vault (hub, link, satellite) | Many changing sources, strong audit need, many teams. Add a business vault and a Gold star on top. |
| One Big Table | One small, stable consumer. Avoid for shared KPIs. |
| ODS | Near-real-time operational reads |
| Activity schema | Event analytics with one row per activity |

Write the choice and one reason in section 4.

## 9. Layers

| Layer | May do | May not do |
|---|---|---|
| Bronze (raw) | Store the source as loaded | Change values |
| Silver `s_` | Cast, rename, deduplicate, keep deletion flags, add source-level flags | Business KPIs, cross-domain aggregates |
| Gold `fct_` `dim_` | Conform, join, add measures, flags, SCD | Read raw sources |
| BI view `v_` | Group and filter Gold at a stated grain | Join raw or Silver |
| Published | Contracted outputs for consumers | Hold logic that is not in Gold |

## 10. Units and measures

- State the reporting currency. State the rate table, the rate type (dated or fixed), the
  rate date rule (event date, report date, month end), and the rate direction.
- Never convert an amount twice. Keep the original amount and currency beside the converted amount.
- State time zone, fiscal calendar start, rounding rule, and units (0 to 1 or 0 to 100 for ratios).
- State null and zero rules for each measure: does a zero count in a count or an average?

## 11. Data quality

| Need | Pattern |
|---|---|
| Bad record that you must keep | Quarantine table with a reason. Keep accepted and rejected sets disjoint and complete. |
| Missing value | Default label such as `Unknown` on labels only. Never invent keys. |
| Duplicate | Deduplicate only with a defined winner and a tie-break (change time, then a stable ID). |
| Orphan key | Map to the unknown member. Count and report. |
| Variant spellings | Mapping seed with a raw value and a clean value |
| Reconciliation | Source count and sum compared to target, with a stated tolerance |

## 12. Load design

| Item | Rule |
|---|---|
| Full or incremental | Full when small. Incremental when volume justifies and a correct change key exists. |
| Change capture | Watermark with a look-back, or CDC. A watermark and merge do not capture deletions. State the deletion rule. |
| Late data | Look-back window, or a re-process of affected keys |
| Idempotency | A re-run gives the same result. Use merge on a unique key. |
| Backfill | Full refresh of affected incremental models. List them in section 10. |
| Order | Sources, seeds, Silver, Gold dimensions, Gold facts, views, tests |

## 13. Performance and cost

State: materialization for each model (view, table, incremental), clustering or
partition key for a large table, and an aggregate fact when a KPI scans a large fact often.
Choose the simplest option that meets the refresh time.

## 14. Security and governance

For each model with personal or sensitive data, state: the classification, the masking or
access rule, the retention rule, the owner, and the lineage source. Row-level access
rules need a column in the model (for example region or owner). Mark certified KPIs.

## 15. Metadata, tests, contracts

Document every column. Test the key, the null policy, each required FK, accepted values,
and each important transformation. Use the dbt version rules in
`dbt-yaml-tests`. Version a breaking change.

## 16. Naming

| Item | Rule |
|---|---|
| Silver | `s_<source>__<entity>` |
| Gold | `fct_<process>`, `dim_<entity>`; BI view `v_<name>` |
| Seed | `<subject>_map` or `<subject>_ref` |
| Columns | snake_case. `_id` for source IDs, `_key` for surrogate keys, `_date`, `_at`, `_usd` (or the currency code), `_count`, `_days`, `is_`, `has_` |
| Owner FK in Gold | `owner_user_id` |
| Preserve | Existing names at existing interfaces |
