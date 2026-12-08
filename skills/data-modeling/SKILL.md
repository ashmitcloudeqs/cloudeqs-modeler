---
name: data-modeling
description: Design or change an enterprise data model from business requirements, KPI definitions, source documentation, existing models, DDL, dbt models, or enhancement requests, in any business domain. Produces one compact developer-ready Model Specification (build list, mappings, SQL skeletons, KPI cards, tests). Use before dbt-silver, dbt-gold, and dbt-yaml-tests; do not use for a single model edit with a settled design.
---

# Data modeling (requirement to developer specification)

This skill is domain-independent. Use it for Sales, Healthcare, Finance, HR, Supply
Chain, Insurance, Banking, Operations, or any other domain. It designs the model. The
build skills implement it. Hand over to them in step 8.

## Fixed rules

- Silver tables use the prefix `s_`: `s_<source>__<entity>`. This includes normalized
  (3NF) Silver tables. Do not create new `n_` tables.
- Gold tables use `fct_<process>` and `dim_<entity>`. BI views keep `v_<name>`.
- Write every document in ASD-STE100 style. See [STE rules](references/ste100-rules.md).
- State the reporting currency and unit in every specification. Do not assume one.
- Put demo-only or unconfirmed values in variables or seeds, not in model rules.
- Never commit, push, or publish unless the user asks.

## Inputs and cases

Accept any of: business requirements document (BRD), functional requirements, KPI
definitions, source documentation, existing data models, data dictionaries, SQL DDL,
dbt models, enhancement requests. Classify the case:

| Case | Meaning | Extra output |
|---|---|---|
| New domain | No model exists for the domain in the project | Section 13 says "Not applicable: new model" |
| New KPI | A model for the domain exists in the project and the KPI is new. If none exists, use New domain. | Section 13 |
| Changed KPI | KPI definition changes | Section 13 |
| Enhancement | New source, attribute, grain, key, or history rule | Section 13 |

## Workflow

1. **Intake.** List the inputs you have and the inputs you miss. Classify the case.
   See [intake and analysis](references/intake-and-analysis.md).
2. **Inspect.** Read `sources.yml`, nearby models, macros, seeds, and the DDL you
   received. Reuse an item before you create one. Mark each item EXISTS, CHANGE, or NEW.
3. **Analyse gaps.** Find undefined terms, missing rules, and conflicts. Group each
   question as Blocking, Important, or Minor. Ask the user first. If the user cannot
   ask the client, write an assumption for each question (section 11 of the output).
4. **Define KPIs.** Write one card for each KPI. See [KPI modeling](references/kpi-modeling.md).
5. **Design.** Choose the grain, keys, entities, layers, and pattern. Give one line
   of reason for each choice. See [modeling concepts](references/modeling-concepts.md)
   and [layer standards](references/layer-standards.md).
6. **Assess change impact.** For a KPI change or an enhancement only. See
   [change impact](references/change-impact.md).
7. **Write the specification.** Use the [template](references/spec-template.md) and the
   [SQL patterns](references/sql-patterns.md). Ask the user before you write a new
   document. Use a new file name. Never overwrite an earlier document.
8. **Gate and hand over.** Run the [quality gate](references/quality-gate.md). Then give
   the specification to the build skills below.

## Output: the Model Specification

One document, 8 to 15 pages, 13 sections. Each section is a table, a short list, or a
short SQL block. Do not explain modeling theory in the output. Show decisions only.

| No. | Section |
|---|---|
| 1 | Header |
| 2 | Build list (the developer task list) |
| 3 | Sources, with discovery queries |
| 4 | Model diagram and relationship table |
| 5 | Silver specifications, with SQL skeletons |
| 6 | Gold specifications, with SQL skeletons |
| 7 | KPI cards, with KPI queries |
| 8 | Seeds and variables |
| 9 | Data quality, tests, and validation SQL |
| 10 | Load and build |
| 11 | Assumptions |
| 12 | Acceptance |
| 13 | Change impact (change cases only) |

Output rules:

- Every column has a one-phrase business meaning.
- Every build-list item has a specification section (3, 5, 6, 7, 8, or 9). Sections 1, 4 and 10 to 13 are not build items.
- Every query is a skeleton in the project dialect, marked "verify names against the
  real schema". Do not present an unchecked query as tested.
- Say which counts come from a stand-in copy and which come from the client source.
- Optional outputs, only on request: client clarification list, full model, HTML.

## Hand-over map

| Specification section | Build skill |
|---|---|
| 3, 5, 8 (sources, Silver, seeds) | `dbt-silver` |
| 6, 7 (Gold, KPI views) | `dbt-gold` |
| 5, 6, 9 (YAML and tests) | `dbt-yaml-tests` |
| Semantic metrics | `dbt-semantic-view` |
| Normalization decisions | `dbt-3nf` (name tables `s_`, not `n_`) |
| Paths, tags, validation | `dbt-conventions` |

## Reference files

| File | Use |
|---|---|
| [modeling-concepts.md](references/modeling-concepts.md) | Concept library and decision rules |
| [intake-and-analysis.md](references/intake-and-analysis.md) | Input reading and gap checklist |
| [kpi-modeling.md](references/kpi-modeling.md) | KPI card and additivity |
| [change-impact.md](references/change-impact.md) | New KPI, changed KPI, enhancement |
| [layer-standards.md](references/layer-standards.md) | Layers, names, materialization |
| [spec-template.md](references/spec-template.md) | The 13-section template |
| [sql-patterns.md](references/sql-patterns.md) | Query skeletons |
| [ste100-rules.md](references/ste100-rules.md) | Writing rules |
| [quality-gate.md](references/quality-gate.md) | Review checklist |
| [examples.md](references/examples.md) | Sales, healthcare, finance |
