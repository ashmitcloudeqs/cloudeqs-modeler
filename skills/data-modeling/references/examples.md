# Examples

Each example shows how the skill handles one case. They are short on purpose. The healthcare
and finance examples are illustrations from general domain knowledge. They are not client
facts. Check every name against the real source.

## 1. Sales, new domain (reference case)

Requirement BR-SALES-001, Salesforce Opportunity Analytics. The full documents are internal to CloudEQS and are not in this plugin. For a complete specification that you can read, see `examples/hr-attrition-model-spec.md` in the plugin repository.

Decisions in that case:

| Topic | Decision |
|---|---|
| Currency | USD only. The existing Silver model already holds `amount_usd`. |
| Region | Country mapping seed (rep country, then account billing country, then `Unassigned`) |
| New sources | `opportunitystage`, `userrole`, `opportunityhistory` |
| Pipeline as it was | Month-end fact built from the history table |
| Unanswered client questions | 15 assumptions in section 11, each with "where to change" |
| Demo window | Variable `sales_reporting_anchor_date`, because the data ends in March 2023 |

## 2. Healthcare, new KPI: 30-day readmission rate

**Requirement.** "Show the 30-day all-cause readmission rate by hospital and month."

**Case.** New KPI on an existing encounter model.

| Step | Result |
|---|---|
| Gaps (Blocking) | Which encounter types count? Are transfers readmissions? Which patients are excluded (deaths, left against advice)? Which date counts: discharge or admission? |
| Assumptions | Inpatient encounters only; transfers are not readmissions; deceased patients are excluded; index event is the discharge date |
| KPI card | Readmission rate = index discharges with a new inpatient admission within 30 days / index discharges. Grain: hospital and discharge month. Non-additive. Numerator and denominator stored. |
| Fact | `fct_inpatient_encounter`. One row per encounter. Columns: `admit_date`, `discharge_date`, `patient_key`, `hospital_key`, `is_index_discharge`, `readmitted_within_30d_flag`, `days_to_next_admit`. |
| Dimensions | `dim_patient` (SCD 1; personal data masked), `dim_hospital`, `dim_date` (role: discharge date) |
| Silver | `s_ehr__encounter`, `s_ehr__patient` |
| Key risk | Patient identity across hospitals. State the matching rule. Do not merge patients without it. |
| Security | Patient name and date of birth are classified as personal data. Row access by hospital. |

KPI query skeleton:

```sql
select
    hospital_key,
    date_trunc('month', discharge_date)                            as discharge_month,
    count_if(is_index_discharge)                                   as index_discharges,
    count_if(is_index_discharge and readmitted_within_30d_flag)    as readmissions,
    count_if(is_index_discharge and readmitted_within_30d_flag)
      / nullif(count_if(is_index_discharge), 0)                    as readmission_rate
from {{ ref('fct_inpatient_encounter') }}
group by 1, 2
```

## 3. Finance, changed KPI: days sales outstanding (DSO)

**Requirement.** "Change DSO from invoice-date basis to due-date basis, and use the
closing receivable balance of each month."

**Case.** Changed KPI. The grain and the rule change.

| Step | Result |
|---|---|
| Classify | High risk: reported values change |
| Base | `fct_receivable_balance_month` (periodic snapshot, one row per customer per month). Balance is semi-additive. |
| New KPI card | DSO = closing receivable balance / credit sales in the period x days in the period. Numerator and denominator stored. Credit sales come from `fct_invoice`. |
| Compatibility | Keep `dso_invoice_basis`. Add `dso_due_basis`. Remove the old KPI after business sign-off. |
| Data action | Add `due_date` to `s_erp__invoice`. Full refresh that model and `fct_invoice`. |
| Tests | Closing balance equals opening balance plus invoices minus receipts. Credit sales sum equals the ledger for the month. |
| Section 13 | Before-and-after comparison for the last 12 months. Each difference is explained by the basis change. |

## 4. How the three cases differ

| Item | Sales | Healthcare | Finance |
|---|---|---|---|
| Case | New domain | New KPI | Changed KPI |
| Section 13 | No | Yes (small) | Yes (main part) |
| Main fact type | Transaction, plus periodic snapshot | Transaction | Periodic snapshot |
| Main risk | Many unanswered questions | Identity and exclusions | Value change and backfill |
