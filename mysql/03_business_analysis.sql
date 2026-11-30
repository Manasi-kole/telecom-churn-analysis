-- =====================================================================
-- 03_business_analysis.sql
-- Step 3: answer the business questions using customer_360.
-- Churn rate = churned customers / (Stayed + Churned customers).
-- "Revenue" = monthly charge (the recurring monthly bill).
-- =====================================================================
USE telco_churn;

-- ---------------------------------------------------------------------
-- Q1. HOW BIG IS THE PROBLEM?
-- ---------------------------------------------------------------------

-- name: q1_headline_kpis
SELECT
    COUNT(*)                                                         AS customers,
    SUM(churned)                                                     AS churned_customers,
    ROUND(100 * AVG(churned), 1)                                     AS churn_rate_pct,
    ROUND(SUM(CASE WHEN churned = 1 THEN monthly_charge ELSE 0 END), 0) AS monthly_revenue_lost,
    ROUND(100 * SUM(CASE WHEN churned = 1 THEN monthly_charge ELSE 0 END)
              / SUM(monthly_charge), 1)                              AS pct_of_monthly_revenue_lost,
    ROUND(12 * SUM(CASE WHEN churned = 1 THEN monthly_charge ELSE 0 END), 0) AS yearly_revenue_lost
FROM customer_360
WHERE in_churn_base = 1;

-- ---------------------------------------------------------------------
-- Q2. WHY DO CUSTOMERS LEAVE?
-- ---------------------------------------------------------------------

-- name: q2a_churn_by_category
-- SUM(COUNT(*)) OVER () = total of all rows, used to get each category's share.
SELECT
    churn_category,
    COUNT(*)                                              AS churned_customers,
    ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)      AS pct_of_churn,
    ROUND(SUM(monthly_charge), 0)                         AS monthly_revenue_lost
FROM customer_360
WHERE churned = 1
GROUP BY churn_category
ORDER BY churned_customers DESC;

-- name: q2b_top_churn_reasons
-- RANK() numbers the reasons from most to least common.
SELECT
    RANK() OVER (ORDER BY COUNT(*) DESC)  AS reason_rank,
    churn_reason,
    COUNT(*)                              AS churned_customers,
    ROUND(SUM(monthly_charge), 0)         AS monthly_revenue_lost
FROM customer_360
WHERE churned = 1
GROUP BY churn_reason
ORDER BY reason_rank
LIMIT 10;

-- name: q2c_customer_care_churn
-- How much churn comes from the customer-care / support experience?
SELECT
    CASE WHEN churn_reason IN ('Attitude of support person',
                               'Attitude of service provider',
                               'Poor expertise of online support',
                               'Poor expertise of phone support',
                               'Lack of self-service on Website')
              THEN 'Customer care experience'
         WHEN churn_category = 'Competitor' THEN 'Competitor'
         ELSE 'Other reasons' END                         AS reason_group,
    COUNT(*)                                              AS churned_customers,
    ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)      AS pct_of_churn,
    ROUND(SUM(monthly_charge), 0)                         AS monthly_revenue_lost
FROM customer_360
WHERE churned = 1
GROUP BY reason_group
ORDER BY churned_customers DESC;

-- ---------------------------------------------------------------------
-- Q3. WHO LEAVES? (same simple pattern for each customer attribute)
-- ---------------------------------------------------------------------

-- name: q3a_churn_by_contract
SELECT contract,
       COUNT(*) AS customers,
       SUM(churned) AS churned_customers,
       ROUND(100 * AVG(churned), 1) AS churn_rate_pct
FROM customer_360
WHERE in_churn_base = 1
GROUP BY contract
ORDER BY churn_rate_pct DESC;

-- name: q3b_churn_by_tenure
SELECT tenure_band,
       COUNT(*) AS customers,
       SUM(churned) AS churned_customers,
       ROUND(100 * AVG(churned), 1) AS churn_rate_pct
FROM customer_360
WHERE in_churn_base = 1
GROUP BY tenure_band
ORDER BY tenure_band;

-- name: q3c_churn_by_offer
SELECT offer,
       COUNT(*) AS customers,
       ROUND(AVG(tenure_in_months), 1) AS avg_tenure_months,
       ROUND(100 * AVG(churned), 1) AS churn_rate_pct
FROM customer_360
WHERE in_churn_base = 1
GROUP BY offer
ORDER BY churn_rate_pct DESC;
-- Note: Offer E goes mostly to brand-new customers (avg tenure ~4 months),
-- so part of its high churn is really "new customer" churn.

-- name: q3d_churn_by_internet_type
SELECT internet_type,
       COUNT(*) AS customers,
       ROUND(100 * AVG(churned), 1) AS churn_rate_pct
FROM customer_360
WHERE in_churn_base = 1
GROUP BY internet_type
ORDER BY churn_rate_pct DESC;

-- name: q3e_churn_by_tech_support
SELECT premium_tech_support,
       COUNT(*) AS customers,
       ROUND(100 * AVG(churned), 1) AS churn_rate_pct
FROM customer_360
WHERE in_churn_base = 1
GROUP BY premium_tech_support;

-- name: q3f_churn_by_payment_method
SELECT payment_method,
       COUNT(*) AS customers,
       ROUND(100 * AVG(churned), 1) AS churn_rate_pct
FROM customer_360
WHERE in_churn_base = 1
GROUP BY payment_method
ORDER BY churn_rate_pct DESC;

-- name: q3g_churn_by_age_group
SELECT age_group,
       COUNT(*) AS customers,
       ROUND(100 * AVG(churned), 1) AS churn_rate_pct
FROM customer_360
WHERE in_churn_base = 1
GROUP BY age_group
ORDER BY age_group;

-- ---------------------------------------------------------------------
-- Q4. WHERE? Cities with at least 30 customers, ranked by churn rate.
-- ---------------------------------------------------------------------

-- name: q4_churn_by_city
WITH city_stats AS (
    SELECT
        city,
        COUNT(*)      AS customers,
        SUM(churned)  AS churned_customers,
        SUM(CASE WHEN churn_category = 'Competitor' THEN 1 ELSE 0 END) AS lost_to_competitor
    FROM customer_360
    WHERE in_churn_base = 1
    GROUP BY city
    HAVING COUNT(*) >= 30
)
SELECT
    RANK() OVER (ORDER BY churned_customers / customers DESC)  AS churn_rank,
    city,
    customers,
    churned_customers,
    ROUND(100 * churned_customers / customers, 1)              AS churn_rate_pct,
    ROUND(100 * lost_to_competitor / churned_customers, 1)     AS pct_lost_to_competitor
FROM city_stats
ORDER BY churn_rank;

-- ---------------------------------------------------------------------
-- DATA LEAKAGE CHECK: why satisfaction score is NOT used to predict churn.
-- ---------------------------------------------------------------------

-- name: q5_leakage_check_satisfaction
SELECT satisfaction_score,
       COUNT(*) AS customers,
       ROUND(100 * AVG(churned), 1) AS churn_rate_pct
FROM customer_360
WHERE in_churn_base = 1
GROUP BY satisfaction_score
ORDER BY satisfaction_score;
-- Scores 1-2 = 100% churn and 4-5 = 0% churn: the score was clearly recorded
-- knowing the outcome, so using it to "predict" churn would be cheating.

-- ---------------------------------------------------------------------
-- Q5. WHO IS AT RISK NOW?
-- risk_points (built in 02_build_clean_table.sql) = one point each for:
-- month-to-month contract, tenure <= 12 months, fiber optic internet,
-- no premium tech support, Offer E, lives in San Diego.
-- ---------------------------------------------------------------------

-- name: q6a_risk_points_tested_on_past_customers
-- Does the score work? Check it on customers whose outcome we already know.
SELECT
    risk_points,
    COUNT(*)                      AS customers,
    ROUND(100 * AVG(churned), 1)  AS churn_rate_pct
FROM customer_360
WHERE in_churn_base = 1
GROUP BY risk_points
ORDER BY risk_points;

-- name: q6b_current_customers_by_risk
-- Current customers (Stayed + Joined) grouped by risk level.
SELECT
    CASE WHEN risk_points >= 4 THEN '1. High (4-6 points)'
         WHEN risk_points = 3  THEN '2. Medium (3 points)'
         ELSE '3. Low (0-2 points)' END            AS risk_level,
    COUNT(*)                                       AS customers,
    ROUND(SUM(monthly_charge), 0)                  AS monthly_revenue_at_stake,
    SUM(CASE WHEN value_tier = 'High' THEN 1 ELSE 0 END) AS high_value_customers
FROM customer_360
WHERE customer_status IN ('Stayed', 'Joined')
GROUP BY risk_level
ORDER BY risk_level;

-- name: q6c_retention_call_list
-- The retention team's call list: high-risk current customers,
-- most valuable first (ROW_NUMBER gives each one a call order).
SELECT
    ROW_NUMBER() OVER (ORDER BY cltv DESC, monthly_charge DESC) AS call_order,
    customer_id,
    city,
    tenure_in_months,
    contract,
    internet_type,
    offer,
    monthly_charge,
    cltv,
    risk_points
FROM customer_360
WHERE customer_status IN ('Stayed', 'Joined')
  AND risk_points >= 4
ORDER BY call_order;

-- ---------------------------------------------------------------------
-- Q6. WHAT WOULD FIXING IT BE WORTH? (simple what-if, assumptions stated)
-- ---------------------------------------------------------------------

-- name: q7_what_if_save_high_risk
-- If the retention team keeps 25% of high-risk customers:
SELECT
    COUNT(*)                                  AS high_risk_customers,
    ROUND(0.25 * COUNT(*), 0)                 AS customers_kept,
    ROUND(0.25 * SUM(monthly_charge), 0)      AS monthly_revenue_protected,
    ROUND(12 * 0.25 * SUM(monthly_charge), 0) AS yearly_revenue_protected
FROM customer_360
WHERE customer_status IN ('Stayed', 'Joined')
  AND risk_points >= 4;
