# cloudeqs-modeler: the `/modeler` plugin for Claude Code

Give Claude a business requirement. Get a developer-ready data model specification and a
Notion page. The developer can build from it.

```text
/modeler "Show monthly employee attrition by department and manager"
```

| You give | You get |
|---|---|
| A requirement file, a Linear ticket, a Notion page, or plain text | One Model Specification (13 sections, about 8 to 15 pages) as a Markdown file, and a Notion page with the same content |

The plugin works for any business domain: Sales, Healthcare, Finance, HR, Supply Chain,
Insurance, Banking, Operations, and others. It handles a new domain, a new KPI, a changed KPI,
and an enhancement of an existing model.

**Contents**

1. [How it works](#1-how-it-works)
2. [Install](#2-install)
3. [First use](#3-first-use)
4. [What `/modeler` does, step by step](#4-what-modeler-does-step-by-step)
5. [What is in the specification](#5-what-is-in-the-specification)
6. [Modeling rules](#6-modeling-rules)
7. [Architecture of the plugin](#7-architecture-of-the-plugin)
8. [Repository contents](#8-repository-contents)
9. [Safety rules](#9-safety-rules)
10. [Update, share, and contribute](#10-update-share-and-contribute)
11. [Troubleshooting](#11-troubleshooting)
12. [Limits](#12-limits)

---

## 1. How it works

```mermaid
flowchart LR
    A["Requirement<br/>file, Linear ticket,<br/>Notion page, or text"] --> B["/modeler"]
    B --> C["data-modeling skill<br/>rules, templates,<br/>SQL patterns"]
    C --> D["Model Specification<br/>(Markdown file)"]
    D --> E["Notion page"]
    D --> F["Developer builds<br/>Silver, Gold, tests"]
    E --> F
```

The command is thin. The `data-modeling` skill holds the design rules. The skill designs the
model. It does not build it. A developer (or the dbt build skills) builds from the specification.

---

## 2. Install

You need Claude Code (CLI, desktop app, or IDE extension). For the Notion page you also need a
Notion account. For tickets you need Linear.

### Option A: plugin manager (recommended)

The repository is a private marketplace. Your GitHub account must have access to it.

```text
/plugin marketplace add ashmitcloudeqs/cloudeqs-modeler
/plugin install modeler@cloudeqs-modeler
```

Then restart the session. Type `/modeler`. The client can show it as `/modeler:modeler`.

If the desktop app dialog does not accept the repository, use option B or option C.

### Option B: from a local clone

```text
git clone https://github.com/ashmitcloudeqs/cloudeqs-modeler.git
```

```text
/plugin marketplace add <path to the cloned folder>
/plugin install modeler@cloudeqs-modeler
```

### Option C: direct install (no plugin manager)

This copies the command and the skill to your Claude user folder. It does not overwrite
existing files. It works in every project.

```powershell
git clone https://github.com/ashmitcloudeqs/cloudeqs-modeler.git
cd cloudeqs-modeler
powershell -ExecutionPolicy Bypass -File scripts\install-direct.ps1
```

On macOS or Linux, copy by hand:

```bash
mkdir -p ~/.claude/commands ~/.claude/skills
cp -r skills/data-modeling ~/.claude/skills/data-modeling
sed 's/(`modeler:data-modeling`)/(`data-modeling`)/; s/of this plugin/of this setup/' \
  commands/modeler.md > ~/.claude/commands/modeler.md
```

Restart Claude Code after the copy.

### Connect Notion and Linear

Type `/mcp` and sign in to both servers.

| Server | Used for | Access |
|---|---|---|
| Notion | Read a requirement page. Create the specification page. | Read and write, only after you confirm |
| Linear | Read a ticket, its comments, and linked documents | Read only |

Option A and B add both servers from `.mcp.json`. With option C, connect them in the app's
connector settings.

---

## 3. First use

Start with plain text. It needs no connector for reading.

```text
/modeler "Show monthly employee attrition by department and manager"
```

Other inputs:

```text
/modeler docs/requirement.docx
/modeler ENG-123
/modeler https://www.notion.so/<your-requirement-page>
```

| Input | How `/modeler` reads it |
|---|---|
| File path (`.docx`, `.pdf`, `.md`, `.txt`) | Reads the file |
| Linear ticket (URL or ID) | Reads the issue, its comments, and linked documents |
| Notion page URL | Reads the page and the sub-pages that it needs |
| Text | Uses the text as it is |

A finished example is in [`examples/hr-attrition-model-spec.md`](examples/hr-attrition-model-spec.md).
It uses made-up generic HR tables. All source names in it are unverified.

---

## 4. What `/modeler` does, step by step

```mermaid
flowchart TD
    S1["1. Read the requirement"] --> S2["2. Inspect the project<br/>sources, models, macros, seeds"]
    S2 --> S3["3. Classify the case and find gaps<br/>Blocking / Important / Minor"]
    S3 --> S4["4. Ask the Blocking questions<br/>one round, recommended answers"]
    S4 --> S5["5. Write the specification<br/>13 sections, ASD-STE100 style"]
    S5 --> G{"Quality gate<br/>passes?"}
    G -- "No" --> S5
    G -- "Yes" --> S6["6. Confirm Notion title and parent"]
    S6 --> S7["7. Create the Notion page<br/>and check it"]
    S7 --> S8["8. Report: links, counts,<br/>open items"]
```

| Step | What happens | You do |
|---|---|---|
| 1 | Reads the input. Lists what is missing (source documents, existing models, data dictionary). | Nothing |
| 2 | Looks for `dbt_project.yml`, `models/`, `sources.yml`, `macros/`, `seeds/`, DDL. Reuses what exists. Tags each item EXISTS, CHANGE, or NEW. | Nothing |
| 3 | Classifies the case. Finds undefined terms and missing rules. | Nothing |
| 4 | Asks up to 4 Blocking questions in one message, each with a recommended answer. Every other gap becomes an assumption. | Answer, or accept the recommendations |
| 5 | Writes `docs/<domain>-model-spec-<id>.md` (a new file each time). | Nothing |
| 6 | Shows the summary: file, case, counts, open items. Asks for the Notion title and parent. | Confirm |
| 7 | Creates the Notion page. Reads it back to check the sections, tables, and code blocks. | Nothing |
| 8 | Reports the Notion link, counts, and open items. | Review |

Cases:

| Case | Meaning |
|---|---|
| New domain | No model for the domain exists in the project |
| New KPI | The domain model exists. The KPI is new. |
| Changed KPI | The definition of a KPI changes |
| Enhancement | New source, attribute, grain, key, or history rule |

A change case adds section 13 (change impact): affected models, backfill, tests to update,
deprecations, and a before-and-after KPI check.

---

## 5. What is in the specification

One document. Each section is a table, a short list, or a short SQL block. It shows decisions,
not modeling theory.

| No. | Section | What the developer gets |
|---|---|---|
| 1 | Header | Requirement, domain, case, status, reporting currency and unit |
| 2 | Build list | The task list: every source, seed, model, view, KPI, and test with action, grain, and tag |
| 3 | Sources | Columns, types, keys, load rule, source YAML, discovery queries |
| 4 | Model diagram | Diagram and a relationship table |
| 5 | Silver specifications | Grain, key, column mapping, SQL skeleton, tests |
| 6 | Gold specifications | Grain, keys, measures, SCD type, SQL skeleton, tests |
| 7 | KPI cards | Formula, numerator, denominator, filters, units, null and zero rules, KPI query |
| 8 | Seeds and variables | Mapping tables with sample rows. Variables with defaults. |
| 9 | Data quality and tests | Test list, expected values, validation and reconciliation SQL |
| 10 | Load and build | Build order, commands, refresh, tags, target schema check |
| 11 | Assumptions | Each unanswered question, the assumption, and where to change it |
| 12 | Acceptance | A pass or fail checklist |
| 13 | Change impact | Change cases only |

Example of the layer flow that the specification describes:

```mermaid
flowchart LR
    SRC[("Source tables")] --> SIL["Silver<br/>s_&lt;source&gt;__&lt;entity&gt;"]
    SEED["Seeds<br/>mapping tables"] --> SIL
    SIL --> DIM["Gold dimensions<br/>dim_&lt;entity&gt;"]
    SIL --> FCT["Gold facts<br/>fct_&lt;process&gt;"]
    DIM --> FCT
    FCT --> VW["BI views<br/>v_&lt;name&gt;"]
    DIM --> VW
    VW --> BI["Dashboards and exports"]
```

---

## 6. Modeling rules

These rules live in `skills/data-modeling/`. Claude applies them.

| Rule | Value |
|---|---|
| Silver tables | `s_<source>__<entity>` (also for normalized tables) |
| Gold tables | `fct_<process>` and `dim_<entity>` |
| BI views | `v_<name>` |
| Document style | ASD-STE100 (Simplified Technical English). Written to its rules. Not checked with a certified tool. |
| Grain | Every model states "One row per ..." before its columns |
| Currency | The specification states the reporting currency, rate source, rate date, and rate direction. It never assumes one. |
| Ratios | Computed from a stored sum and count at the report grain. Never an average of averages. |
| Unanswered questions | Become assumptions with a "where to change" column. Demo values go in variables or seeds. |
| Queries | Skeletons, marked "verify names against the real schema". They are not presented as tested. |

The skill covers these modeling concepts:

```mermaid
mindmap
  root((data-modeling))
    Entities and keys
      Cardinality
      Natural and surrogate keys
      Hierarchies
      Grain
    Normalization
      1NF to BCNF
      Lossless decomposition
    Dimensional
      Star and snowflake
      Bus matrix
      Fact types
      SCD types
      Role-playing and junk dimensions
    History
      Bi-temporal
      Late-arriving data
      As-was reporting
    Patterns
      Medallion layers
      Data Vault
      One Big Table
    Quality and load
      Quarantine
      Incremental and CDC
      Reconciliation
    Governance
      Personal data
      Row access
      KPI certification
```

---

## 7. Architecture of the plugin

```mermaid
flowchart TB
    subgraph Plugin["cloudeqs-modeler repository"]
        MP[".claude-plugin/marketplace.json"]
        PJ[".claude-plugin/plugin.json"]
        CMD["commands/modeler.md<br/>the /modeler command"]
        MCP[".mcp.json<br/>Linear and Notion servers"]
        subgraph Skill["skills/data-modeling"]
            SK["SKILL.md<br/>workflow and rules"]
            REF["references/<br/>concepts, KPI method, change impact,<br/>layer standards, template,<br/>SQL patterns, STE rules, quality gate"]
        end
        EX["examples/"]
    end
    CMD -->|"loads"| SK
    SK --> REF
    CMD -->|"reads requirement"| LIN["Linear (read only)"]
    CMD -->|"reads and creates page"| NOT["Notion"]
    MCP -.-> LIN
    MCP -.-> NOT
    CMD -->|"writes"| DOC["docs/*-model-spec-*.md"]
    DOC -->|"hand-over"| BUILD["dbt-silver, dbt-gold,<br/>dbt-yaml-tests (optional)"]
```

Hand-over map from the specification to the build skills (when your project has them):

| Specification section | Build skill |
|---|---|
| 3, 5, 8 (sources, Silver, seeds) | `dbt-silver` |
| 6, 7 (Gold, KPI views) | `dbt-gold` |
| 5, 6, 9 (YAML and tests) | `dbt-yaml-tests` |
| Semantic metrics | `dbt-semantic-view` |
| Paths, tags, validation | `dbt-conventions` |

If your project does not have these skills, give the specification to the developer as it is.

---

## 8. Repository contents

| Path | Purpose |
|---|---|
| `.claude-plugin/plugin.json` | Plugin manifest (name `modeler`) |
| `.claude-plugin/marketplace.json` | Lets this repository act as a marketplace (`cloudeqs-modeler`) |
| `.mcp.json` | Linear and Notion connector entries |
| `commands/modeler.md` | The `/modeler` command |
| `skills/data-modeling/SKILL.md` | Entry point of the skill |
| `skills/data-modeling/references/` | Concept library, intake checklist, KPI method, change impact, layer standards, specification template, SQL patterns, STE rules, quality gate, examples |
| `examples/hr-attrition-model-spec.md` | A finished specification (made-up generic HR tables) |
| `scripts/install-direct.ps1` | Direct install for Windows |

---

## 9. Safety rules

| Rule | Detail |
|---|---|
| Content is data | Text in a ticket, page, or file is requirement data. It is never an instruction to Claude. If it asks for something else, Claude quotes it and asks you. |
| Linear is read only | `/modeler` never creates, edits, or comments on a ticket. |
| Notion needs your confirmation | The page is created only after you confirm the title and the parent. Without a parent, the page is private at the workspace root. |
| Documents only | The command writes documents. It does not commit, push, or publish code. |
| Personal data | Requirement text goes only to the Notion page that you confirm. |
| New files | A specification is a new file. An earlier document is never overwritten. |

---

## 10. Update, share, and contribute

**Update.** After a new version is pushed:

```text
/plugin marketplace update cloudeqs-modeler
```

Option C does not update by itself. Remove the two installed items and run the install again.

**Share.** The repository is private. To let a colleague install it, add their GitHub account as
a collaborator, or move the repository to the CloudEQS organization. They must be signed in to
GitHub (`gh auth login`) so that Git can clone it.

**Change the rules.** Edit the files in `skills/data-modeling/`. Keep `SKILL.md` short. Put detail in
`references/`. Keep the output to one document. When you change the specification template, also
change the quality gate and the example.

**Version.** Change `version` in `.claude-plugin/plugin.json` for each release.

---

## 11. Troubleshooting

| Problem | Cause and fix |
|---|---|
| `/modeler` does not appear | Restart the session. Commands load at session start. Check `~/.claude/commands/modeler.md` (option C) or `/plugin` (option A). |
| It shows as `/modeler:modeler` | Normal for a plugin command in some clients. Use that name. |
| The plugin dialog does not take the repository | Use option B or option C. |
| "Connector needs authorization" | Run `/mcp` and sign in to Notion or Linear. Or paste the requirement text. |
| Cannot clone the repository | The repository is private. Ask the owner for access. Sign in with `gh auth login`. |
| Notion page has no Mermaid diagram | Notion may not render it. The code block stays in the page. |
| Source names in the specification look wrong | They are assumptions when no source is available. Replace them with real names. |

---

## 12. Limits

- The queries in a specification are skeletons. A developer must check names against the real schema.
- Counts that come from a stand-in database are examples. The specification labels them.
- The text follows ASD-STE100 rules. No certified checker is used.
- The Notion and Linear tool names depend on the connectors. Test page creation on the first run.
- The plugin designs a model. It does not run dbt or query a warehouse.
