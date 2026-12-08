# Quality gate

Run this gate before you hand over the specification. Each item is pass or fail. Fix each
failure, or record it in section 11 with a reason.

## 1. Completeness

| No. | Check |
|---|---|
| 1 | Section 1 to 12 exist. Section 13 exists for a change case. |
| 2 | The build list has a row for each source, seed, model, view, and test. |
| 3 | Each build-list row points to a specification section (3, 5, 6, 7, 8, or 9). Each source, model, seed, and KPI in those sections has a build-list row. |
| 4 | Each KPI in the requirement has a card. Each card names a base model and columns. |
| 5 | Each output column has a one-phrase meaning and a null rule. |

## 2. Model correctness

| No. | Check |
|---|---|
| 6 | Each model has a grain sentence ("One row per ...") before its columns. |
| 7 | Each model has a primary key, and the natural key is kept. |
| 8 | Each FK is required or optional. Required FK values exist in the parent or map to the unknown member. |
| 9 | Each join keeps the grain. No join multiplies rows without a stated reason. |
| 10 | Each dimension has an unknown member and a stated SCD type. |
| 11 | Each measure has an additivity class. Each ratio has a stored numerator and denominator. |
| 12 | Each deduplication has a winner rule and a tie-break. |
| 13 | Each incremental model has a key, a change timestamp, a look-back, an empty-target rule, and a deletion rule. |
| 14 | No Silver model has KPI logic. No Gold model reads a raw source. |
| 15 | Normalized tables record the functional dependencies and a lossless check. |

## 3. Currency, units, and time

| No. | Check |
|---|---|
| 16 | The reporting currency, rate table, rate date, and rate direction are stated. |
| 17 | No amount converts twice. The original amount and currency are kept. |
| 18 | Time zone, calendar (calendar or fiscal), and ratio scale are stated. |

## 4. Naming and format

| No. | Check |
|---|---|
| 19 | Silver names start with `s_`. Gold names start with `fct_` or `dim_`. Views start with `v_`. No new `n_` table. |
| 20 | Columns follow the rules in [layer standards](layer-standards.md). |
| 21 | Prose follows [STE rules](ste100-rules.md). The document says it is not checked with a certified tool. |
| 22 | The document is 15 pages or less and has no modeling theory. |

## 5. Tests and evidence

| No. | Check |
|---|---|
| 23 | Each key, required FK, flag, and important transformation has a test. |
| 24 | Dbt Core 1.9.4 syntax is used when CI pins that version. |
| 25 | Each expected value states its source: stand-in copy or client source. |
| 26 | Each query is marked "skeleton: verify names against the real schema". |
| 27 | No test is weakened to pass. A warning has a stated business reason. |

## 6. Assumptions and scope

| No. | Check |
|---|---|
| 28 | Each unanswered question has a row in section 11 with "where to change". |
| 29 | A demo-only value is a variable or a seed. |
| 30 | The document lists what it does not change. Unrelated models are untouched. |
| 31 | Nothing is committed, pushed, or published without a request. |

## 7. Report to the user

State: the document path, the case type, the number of build-list items, the count of
assumptions, the checks that failed or stay open, and the data that is not verified in the
client source.
