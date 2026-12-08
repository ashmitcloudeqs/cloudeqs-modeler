# Model Specification template

Copy this template into a new file in `docs/`, or in the path that the user gives. Name it `<domain>-model-spec-<requirement-id>.md`. Ask the user before you create it.
Delete a section only when the case allows it (section 13). Keep prose in ASD-STE100 style.
Mark each query "skeleton: verify names against the real schema".

---

```markdown
# Model Specification: <Title> (<Requirement ID>)

## 1. Header

| Item | Value |
|---|---|
| Requirement | <ID and name> |
| Domain | <Sales, Healthcare, Finance, ...> |
| Case | New domain / New KPI / Changed KPI / Enhancement |
| Status | Draft for approval |
| Date | <date> |
| Reporting currency and unit | <code and rule; or "not applicable"> |
| Repository | <branch and commit> |
| Related documents | <links> |

## 2. Build list

| No. | Item | Type | Action | Layer | Grain | Depends on | Tag | Section |
|---|---|---|---|---|---|---|---|---|
| 1 | | source / seed / variable / s_ / dim_ / fct_ / view / semantic metric / test | NEW / CHANGE / EXISTS (an existing model that you only read, such as `dim_date`, is EXISTS) | | One row per ... | | | |

## 3. Sources

For each new or changed source:

| Item | Value |
|---|---|
| Table | |
| Grain | One row per ... |
| Key | |
| Change timestamp | |
| Deletion flag | |
| Load rule | |

| Column | Type | Meaning | Null rule |
|---|---|---|---|

YAML declaration:

    (source YAML)

Discovery query: (SQL, SQL patterns, pattern 1)

## 4. Model diagram

Pattern chosen: <pattern> because <one reason>.

(diagram)

| Parent | Child | Key | Cardinality | Required |
|---|---|---|---|---|

## 5. Silver specifications

For each `s_` model:

| Item | Value |
|---|---|
| Model | `s_<source>__<entity>` |
| Action | NEW / CHANGE |
| Grain | One row per ... |
| Primary key | |
| Natural key | |
| Materialization | table / incremental (merge on <key>) |
| Tag | |
| Change rule | Change timestamp, look-back, deletion rule |
| Winner rule | Dedup rule and tie-break |

| Target column | Source | Rule | Null rule | Meaning |
|---|---|---|---|---|

SQL skeleton: (SQL)

Tests: (list)

## 6. Gold specifications

For each `fct_` and `dim_` model:

| Item | Value |
|---|---|
| Model | |
| Action | NEW / CHANGE |
| Grain | One row per ... |
| Primary key | |
| Foreign keys | Required or optional, unknown member |
| SCD type | (dimensions) |
| Fact type | transaction / periodic snapshot / accumulating snapshot / factless (facts) |
| Tag | |

| Column | Rule | Measure class | Meaning |
|---|---|---|---|

SQL skeleton: (SQL)

Tests: (list)

## 7. KPI cards

For each KPI (see the KPI modeling reference):

| Field | Value |
|---|---|
| Name | |
| Definition | |
| Formula | |
| Numerator, denominator | |
| Grain | |
| Time basis | |
| Filters | |
| Unit | |
| Null rule, zero rule | |
| Additivity | |
| Base model and columns | |
| Delivered by | |
| Status | EXISTS / CHANGE / NEW |

KPI query: (SQL, SQL patterns, pattern 8)

## 8. Seeds and variables

| Seed | Grain | Columns | Sample rows | Owner |
|---|---|---|---|---|

| Variable | Default | Use | Production value |
|---|---|---|---|

## 9. Data quality and tests

| Model | Test | Severity |
|---|---|---|

| Check | Expected value | Source of the expected value |
|---|---|---|

Validation SQL: (SQL, SQL patterns, pattern 9)

## 10. Load and build

| Step | Command or action | Note |
|---|---|---|

| Item | Rule |
|---|---|
| Order | |
| Refresh | |
| Full refresh models | |
| Backfill | |
| Target schema check | |

## 11. Assumptions

| ID | Question | Assumption | Where to change |
|---|---|---|---|

## 12. Acceptance

| No. | Check | Pass rule |
|---|---|---|

## 13. Change impact (change cases; write "Not applicable: new model" for a new domain)

| Item | Effect | Action |
|---|---|---|

| Field | Value |
|---|---|
| Compatibility path | |
| Data action | |
| Tests to add or change | |
| Deprecations | |

Impact SQL: (SQL, SQL patterns, pattern 10)
```

## Fill rules

1. Fill sections in this order: 1, 2, 4, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13. Build list (2) last, so it matches the rest.
2. Each build-list row has a section number (3, 5, 6, 7, 8, or 9). Each source, seed, model, KPI, and test in those sections has a build-list row. Sections 1, 4 and 10 to 13 are not build items.
3. Use one row for each column. Write the meaning in one phrase.
4. Keep the document at 15 pages or less. Move long column lists into a table, not into prose.
5. Write "None" for an empty cell. Do not leave a cell blank.
