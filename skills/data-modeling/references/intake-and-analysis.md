# Intake and analysis

## 1. Read each input type

| Input | Extract | Watch for |
|---|---|---|
| BRD, functional requirements | Objective, KPIs, dimensions, filters, history, refresh, security, output, acceptance | Undefined terms, missing owners, circular approval |
| KPI definitions | Name, formula, grain, time basis, unit, filters | Missing denominator, unit, or rate rule |
| Source documentation | Objects, keys, change timestamp, deletion flag, load pattern | Quoted or mixed-case names, soft deletes, copy lag |
| Existing data model | Entities, grain, keys, tags, consumers | A model that looks reusable but has another grain |
| Data dictionary | Column meaning, type, null rule | Conflicts with the DDL or with the data |
| SQL DDL | Tables, types, keys, constraints | Constraints that the platform does not enforce |
| dbt models | Lineage, materialization, tests, YAML contracts | Hidden filters, demo branches, hard-coded values |
| Enhancement request | What changes, why, which consumers | A request that changes grain, key, or a KPI value silently |

## 2. Extract these items from any input

1. Business process and goal (one sentence).
2. KPIs: name, formula, unit.
3. Dimensions and filters (who, what, where, when).
4. Entities and relationships.
5. History: window, as-was need, change tracking.
6. Latency: refresh time, acceptable delay.
7. Security: row access, masking, export.
8. Consumers: tool, users, extract size.
9. Acceptance: reference reports, tolerance.

## 3. Requirement gap checklist

Check each item. Write a question for each gap.

| Area | Check |
|---|---|
| Definitions | Is each business term defined once? Does each KPI have a formula, a unit, and a grain? |
| Currency and unit | Reporting currency, rate source, rate date, rounding, unit scale |
| Dates | Which date drives the report? Calendar or fiscal? Time zone? |
| Status and filters | Which statuses count? How are deleted, test, and duplicate records handled? |
| Null and zero | Does a blank count? Does a zero count? Show the number excluded. |
| Attribution | Who gets credit when two parties are involved? |
| Hierarchy and region | Where does the hierarchy or region come from? Is it stored in the source? |
| History | Rolling or fixed window? As-was needed? Is the source history on? |
| Refresh | Time, time zone, failure alert, fallback |
| Security | Who sees which rows? Who can export? |
| Output | Tool, audience, export content |
| Targets | KPI targets or thresholds? |
| Ownership | Owner and approver for each KPI |
| Acceptance | Reference report, tolerance, currency |

Group each question:

| Group | Meaning |
|---|---|
| Blocking | The answer changes the model or a KPI value |
| Important | The answer changes what users expect |
| Minor | Document quality and governance |

## 4. Ask or assume

1. Ask the user first for each Blocking question.
2. If the user cannot ask the client, choose the recommended answer. Write it as an assumption.
3. Put each assumption in section 11: ID, question, assumption, where to change.
4. Make the assumption easy to change: a variable, a seed, or one model.
5. Never hide an assumption inside a model rule without a section 11 row.

## 5. Source discovery order

1. Declared sources in the project (`sources.yml`) and existing models.
2. Warehouse profiling with read-only queries (see [SQL patterns](sql-patterns.md)).
3. The source system standard schema, as the last option. Mark each such item "from standard schema, not verified in the client source".

Counts from a stand-in copy are examples, not client facts. Label them.
