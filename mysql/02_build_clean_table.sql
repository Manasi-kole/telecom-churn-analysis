-- =====================================================================
-- 02_build_clean_table.sql
-- Step 2: join the five tables into ONE clean table: customer_360
-- (one row per customer). This is the table exported to Tableau.
--   * blanks with a meaning are filled (No Offer / No Internet / Not Churned)
--   * single-value columns are dropped (record_count, quarter, country, state)
--   * new columns are added for analysis (tenure band, age group, value tier,
--     number of paid add-ons, churn base flag, risk points)
-- =====================================================================
USE telco_churn;

DROP TABLE IF EXISTS customer_360;

CREATE TABLE customer_360 AS
SELECT
    -- customer and location
    st.customer_id,
    lo.city,
    lo.zip_code,
    lo.latitude,
    lo.longitude,
    po.population AS zip_population,

    -- demographics
    de.gender,
    de.age,
    CASE WHEN de.age < 30 THEN '19-29'
         WHEN de.age < 45 THEN '30-44'
         WHEN de.age < 65 THEN '45-64'
         ELSE '65+' END AS age_group,
    de.married,
    de.number_of_dependents,

    -- account
    sv.tenure_in_months,
    CASE WHEN sv.tenure_in_months <= 6  THEN '1. 0-6 months'
         WHEN sv.tenure_in_months <= 12 THEN '2. 7-12 months'
         WHEN sv.tenure_in_months <= 24 THEN '3. 13-24 months'
         WHEN sv.tenure_in_months <= 48 THEN '4. 25-48 months'
         ELSE '5. 49-72 months' END AS tenure_band,
    sv.contract,
    COALESCE(sv.offer, 'No Offer') AS offer,
    sv.payment_method,
    sv.paperless_billing,
    sv.referred_a_friend,

    -- services
    sv.phone_service,
    sv.internet_service,
    COALESCE(sv.internet_type, 'No Internet') AS internet_type,
    sv.premium_tech_support,
    sv.online_security,
    sv.unlimited_data,
    (CASE WHEN sv.online_security        = 'Yes' THEN 1 ELSE 0 END
   + CASE WHEN sv.online_backup          = 'Yes' THEN 1 ELSE 0 END
   + CASE WHEN sv.device_protection_plan = 'Yes' THEN 1 ELSE 0 END
   + CASE WHEN sv.premium_tech_support   = 'Yes' THEN 1 ELSE 0 END
   + CASE WHEN sv.unlimited_data         = 'Yes' THEN 1 ELSE 0 END) AS paid_addons,

    -- money
    sv.monthly_charge,
    sv.total_charges,
    sv.total_refunds,
    sv.total_revenue,

    -- status and outcome
    st.customer_status,
    st.churn_value AS churned,
    -- churn rates are calculated on Stayed + Churned only;
    -- "Joined" customers signed up this quarter and had no time to churn
    CASE WHEN st.customer_status IN ('Stayed', 'Churned') THEN 1 ELSE 0 END AS in_churn_base,
    st.satisfaction_score,
    st.churn_score,
    st.cltv,
    CASE WHEN st.cltv >= 5000 THEN 'High'
         WHEN st.cltv >= 3500 THEN 'Medium'
         ELSE 'Low' END AS value_tier,
    COALESCE(st.churn_category, 'Not Churned') AS churn_category,
    COALESCE(st.churn_reason,   'Not Churned') AS churn_reason,

    -- risk points: one point for each warning sign known BEFORE a customer leaves
    (CASE WHEN sv.contract = 'Month-to-Month'     THEN 1 ELSE 0 END
   + CASE WHEN sv.tenure_in_months <= 12          THEN 1 ELSE 0 END
   + CASE WHEN sv.internet_type = 'Fiber Optic'   THEN 1 ELSE 0 END
   + CASE WHEN sv.premium_tech_support = 'No'     THEN 1 ELSE 0 END
   + CASE WHEN sv.offer = 'Offer E'               THEN 1 ELSE 0 END
   + CASE WHEN lo.city = 'San Diego'              THEN 1 ELSE 0 END) AS risk_points
FROM raw_status st
JOIN raw_services     sv ON sv.customer_id = st.customer_id
JOIN raw_demographics de ON de.customer_id = st.customer_id
JOIN raw_location     lo ON lo.customer_id = st.customer_id
JOIN raw_population   po ON po.zip_code    = lo.zip_code;

-- name: v01_check_clean_table
-- Check after cleaning: still 7,043 customers, no blanks left, revenue unchanged.
SELECT
    COUNT(*)                    AS customers,
    COUNT(DISTINCT customer_id) AS unique_customers,
    SUM(CASE WHEN offer IS NULL OR internet_type IS NULL OR churn_category IS NULL
             THEN 1 ELSE 0 END) AS blanks_left,
    ROUND(SUM(total_revenue), 2) AS total_revenue,
    SUM(churned)                AS churned_customers,
    SUM(in_churn_base)          AS customers_in_churn_base
FROM customer_360;
-- Expected: 7043 | 7043 | 0 | 21371131.69 | 1869 | 6589
