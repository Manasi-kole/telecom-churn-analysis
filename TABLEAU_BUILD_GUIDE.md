# Tableau build guide: Telecom Churn dashboard

Data source: `tableau/telco_customer_360.csv` (7,043 rows, one per customer).
Every number below is the SQL result the chart must match.

## 1. Calculated fields (Analysis → Create Calculated Field)
| Name | Formula | Format |
|---|---|---|
| Churn Rate | `SUM([Churned]) / SUM([In Churn Base])` | Percentage, 1 decimal |
| Churned Customers | `SUM([Churned])` | Number, 0 decimals |
| Monthly Revenue Lost | `SUM(IF [Churned] = 1 THEN [Monthly Charge] ELSE 0 END)` | Currency, 0 decimals |
| Risk Level | `IF [Risk Points] >= 4 THEN "1. High" ELSEIF [Risk Points] = 3 THEN "2. Medium" ELSE "3. Low" END` | — |
| High Risk Customers | `SUM(IF [Customer Status] <> "Churned" AND [Risk Points] >= 4 THEN 1 ELSE 0 END)` | Number |
| Revenue at Risk | `SUM(IF [Customer Status] <> "Churned" AND [Risk Points] >= 4 THEN [Monthly Charge] ELSE 0 END)` | Currency, 0 decimals |
| Reason Group | `IF [Churned] = 0 THEN "Not Churned" ELSEIF CONTAINS([Churn Reason],"Attitude") OR CONTAINS([Churn Reason],"expertise") OR CONTAINS([Churn Reason],"self-service") THEN "Customer care experience" ELSEIF [Churn Category] = "Competitor" THEN "Competitor" ELSE "Other reasons" END` | — |

Set a default format: in the Data pane, open the field's dropdown → Default Properties → Number Format.

## 2. Worksheets
Use horizontal bar charts with labels on (toolbar "T" button) and bars sorted descending.

| # | Sheet name | Rows | Columns | Filter | Must show |
|---|---|---|---|---|---|
| 1 | KPI Churn Rate | — | — | — | Churn Rate on Text: **28.4%** |
| 2 | KPI Churned | — | — | — | Churned Customers: **1,869** |
| 3 | KPI Revenue Lost | — | — | — | Monthly Revenue Lost: **$139,131** |
| 4 | KPI At Risk | — | — | — | High Risk Customers **445** and Revenue at Risk **$26,255** |
| 5 | Churn by Contract | Contract | Churn Rate | — | Month-to-Month **51.7%**, One Year 10.9%, Two Year 2.6% |
| 6 | Churn by Tenure | Tenure Band | Churn Rate | — | 0–6 months **77.2%** … 49–72 months 9.5% |
| 7 | Churn by Internet Type | Internet Type | Churn Rate | — | Fiber Optic **42.1%** |
| 8 | Churn by Offer | Offer | Churn Rate | — | Offer E **67.6%** |
| 9 | Churn by Tech Support | Premium Tech Support | Churn Rate | — | No 34.0% / Yes 15.5% |
| 10 | Why Customers Leave | Churn Category | Churned Customers | Churned = 1 | Competitor **841** |
| 11 | Customer Care Share | Reason Group | Churned Customers | Churned = 1 | Customer care **386** (20.7%) |
| 12 | Top Churn Reasons | Churn Reason | Churned Customers | Churned = 1, Top 10 by Churned Customers | #1 Competitor had better devices **313** |
| 13 | Churn Map | Latitude (avg) | Longitude (avg) | — | Detail = City · Size = Churned Customers · Color = Churn Rate (San Diego 66.5%) |
| 14 | Risk Score Check | Risk Points | Churn Rate | Customer Status = Stayed, Churned | 0 pts 4.0% → 5 pts 87.5% |
| 15 | At-Risk by Level | Risk Level | Number of customers + Revenue | Customer Status = Stayed, Joined | High 445 / $26,255 |
| 16 | Retention Call List | Customer Id, City, Contract, Internet Type, Offer | Measure Values: Monthly Charge, Cltv, Risk Points | Customer Status = Stayed, Joined; Risk Points ≥ 4 | 445 rows, sorted by Cltv descending |

## 3. Dashboards (size: 1200 × 800)
**Dashboard 1: Overview** · KPI sheets 1–4 across the top · Why Customers Leave · Customer Care Share · Churn Map.
**Dashboard 2: Churn Drivers** · Contract · Tenure · Internet Type · Offer · Tech Support · Top Churn Reasons.
**Dashboard 3: At-Risk Customers & Action Plan** · KPI At Risk · Risk Score Check · At-Risk by Level · Retention Call List · a text box with the 5 recommendations from the README.

Add a title text box on each dashboard, e.g. "Telecom Customer Churn: 28.4% of customers left, costing $139K a month". Add a source note at the bottom: "Data: IBM Telco Customer Churn sample (fictional company), via Kaggle."

## 4. Publish
Click **Publish As** and name it "Telecom Customer Churn & Revenue-at-Risk Analysis". Then copy the link into the README and your resume.
