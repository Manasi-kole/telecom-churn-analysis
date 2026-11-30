# Telecom Customer Churn & Revenue-at-Risk Analysis

**Tools:** MySQL (MySQL Workbench) · Tableau Public · Excel source files
**Dashboard:** [View the 3 dashboards on Tableau Public](https://public.tableau.com/app/profile/manasi.kole7992/viz/TelecomCustomerChurnRevenue-at-RiskAnalysis/1_ChurnOverview28_4ofcustomersleftcosting139Kamonth_1)

[![Churn Overview dashboard](https://public.tableau.com/static/images/Te/TelecomCustomerChurnRevenue-at-RiskAnalysis/1_ChurnOverview28_4ofcustomersleftcosting139Kamonth_1/1.png)](https://public.tableau.com/app/profile/manasi.kole7992/viz/TelecomCustomerChurnRevenue-at-RiskAnalysis/1_ChurnOverview28_4ofcustomersleftcosting139Kamonth_1)

*Click the image to open all 3 interactive dashboards: Churn Overview, Churn Drivers, and At-Risk Customers & Action Plan.*

## The business problem
A California telecom company lost more than 1 in 4 of its customers in one quarter.
Leadership wants to know:
1. **How big is the problem?** How many customers and how much revenue were lost?
2. **Why do customers leave?**
3. **Who leaves?** Which contracts, tenures, offers and services churn most?
4. **Where?** Which cities are worst hit?
5. **Who is at risk now?** Which current customers should the retention team call first?
6. **What would fixing it be worth?**

## The data
IBM's *Telco Customer Churn (11.1.3+)* sample dataset, from
[Kaggle](https://www.kaggle.com/datasets/ylchang/telco-customer-churn-1113). The source is IBM Cognos Analytics sample data.
The company is **fictional**: 7,043 customers in California, one quarter (Q3).

| Table | Rows | Contents |
|---|---|---|
| Demographics | 7,043 | Age, gender, married, dependents |
| Location | 7,043 | City, zip code, latitude/longitude |
| Population | 1,671 | Population per zip code |
| Services | 7,043 | Tenure, contract, offer, internet type, add-ons, charges, revenue |
| Status | 7,043 | Stayed / Churned / Joined, churn category and reason, CLTV |

## Approach
1. **Data quality checks** (`mysql/01_data_quality_checks.sql`): 11 checks covering row counts, join coverage, blanks, revenue reconciliation, value ranges, and old vs new version.
2. **Clean table** (`mysql/02_build_clean_table.sql`): joined the 5 tables into one row per customer (`customer_360`), filled meaningful blanks, and added analysis columns.
3. **Business analysis** (`mysql/03_business_analysis.sql`): 17 queries answering the six questions.
4. **Tableau dashboard:** built on the exported `customer_360` table. Every number was checked against the SQL results.

## Data quality: what I found and what I did
| Check | Finding | Action |
|---|---|---|
| Rows, duplicates, joins | 7,043 customers in every table, 0 duplicates, 0 missing joins | None needed |
| Revenue adds up | 0 mismatches | None needed |
| Blank Offer (3,877) | Customer took no offer | Filled with "No Offer" |
| Blank Internet Type (1,526) | Exactly the customers with no internet | Filled with "No Internet" |
| Blank Churn Reason (5,174) | Exactly the customers who did not churn | Filled with "Not Churned" |
| Single-value columns | Count, Quarter, Country, State | Dropped |
| **Two versions of the data** | The download also has an older single-table version. It differs on **519 churn reasons, 265 contracts, 244 churn scores and 260 zip codes**, and has 11 blank charges | Used the newer 5-table version as the single source of truth |
| Inconsistent category | "Poor expertise of online support" appears under 2 churn categories | Noted; grouped by reason where it matters |
| **Data leakage** | Satisfaction score 1–2 = 100% churn, 4–5 = 0% churn | Not used to flag at-risk customers |
| "Joined" customers (454) | Signed up this quarter (tenure ≤ 3 months) | Excluded from churn rate (base = Stayed + Churned) |

## Key findings
| # | Finding |
|---|---|
| 1 | **28.4% churn:** 1,869 of 6,589 customers left, taking **$139K of monthly revenue (~$1.67M a year)**, which is 31.9% of the base's monthly revenue |
| 2 | **45% of churners went to competitors**, mainly for better devices and better offers |
| 3 | **20.7% left because of the customer-care experience** (support staff attitude, poor support expertise, no self-service): 386 customers and $27K a month. "Attitude of support person" is the #3 reason overall |
| 4 | **Month-to-month contracts churn at 51.7%** vs 10.9% for one-year and 2.6% for two-year contracts |
| 5 | **77.2% of customers in their first 6 months churned** |
| 6 | Fiber optic customers churn at 42.1%. Customers without premium tech support churn at 34.0% vs 15.5% with it |
| 7 | **San Diego churns at 66.5%**, and 82% of those customers left for a competitor. Fallbrook (63.4%) and Temecula (61.1%) show the same pattern, which points to a regional competitor |
| 8 | Offer E shows 67.6% churn, but it goes mostly to new customers (average tenure 4.3 months), so part of that is new-customer churn |

## Who is at risk now?
A simple **risk score** gives one point for each warning sign known *before* a customer leaves:
month-to-month contract · tenure ≤ 12 months · fiber optic · no premium tech support · Offer E · San Diego.

Tested on past customers, churn rises from **4.0% (0 points) to 73.8% (4 points) and 87.5% (5 points)**.

| Risk level | Current customers | Monthly revenue at stake |
|---|---|---|
| High (4+ points) | **445** (124 high-value) | **$26,255** |
| Medium (3 points) | 894 | $54,761 |
| Low (0–2 points) | 3,835 | $235,970 |

## Recommendations
1. **Call the 445 high-risk customers first**, starting with the most valuable (`q6c_retention_call_list`). Keeping just 25% of them protects about **$6.6K a month (~$79K a year)**.
2. **Move month-to-month customers onto 1-year contracts** with a loyalty incentive. Contract type is the strongest churn driver.
3. **Fix the customer-care experience:** support staff training and better self-service address about 21% of all churn.
4. **Respond to the competitor in the San Diego area** with a targeted device or data offer.
5. **Bundle premium tech support** for new fiber customers during their first 6 months.

## Limitations
- The company is fictional (IBM sample data) and covers one quarter only, so there are no trends over time.
- The risk score is a simple rule-based score, not a machine-learning model.
- The what-if figure assumes a 25% save rate; it's an assumption, not a forecast.

## Project files
```
├── mysql/
│   ├── 00_create_tables_and_load_data.zip   creates the database and loads all rows (unzip first; 5.7 MB)
│   ├── 01_data_quality_checks.sql
│   ├── 02_build_clean_table.sql
│   └── 03_business_analysis.sql
├── results/                            output of every query (CSV)
├── tableau/telco_customer_360.csv      clean table used by Tableau
└── README.md
```

## How to run it
1. Unzip `mysql/00_create_tables_and_load_data.zip`.
2. In **MySQL Workbench**, open each file with *File → Open* and click **Run**, in order: `00`, `01`, `02`, `03`.
3. Each query's output appears in its own result tab and matches the CSV with the same name in `results/`.
4. In Tableau, connect to `tableau/telco_customer_360.csv`.
