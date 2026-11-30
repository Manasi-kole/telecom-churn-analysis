-- =====================================================================
-- 01_data_quality_checks.sql
-- Step 1: check the raw data BEFORE cleaning it.
-- Run each query one by one in MySQL Workbench (Ctrl + Enter).
-- =====================================================================
USE telco_churn;

-- name: dq01_row_counts
-- Check 1: every customer table should have 7,043 rows and 7,043 unique customers.
SELECT 'demographics' AS table_name, COUNT(*) AS row_count, COUNT(DISTINCT customer_id) AS unique_customers FROM raw_demographics
UNION ALL
SELECT 'location', COUNT(*), COUNT(DISTINCT customer_id) FROM raw_location
UNION ALL
SELECT 'services', COUNT(*), COUNT(DISTINCT customer_id) FROM raw_services
UNION ALL
SELECT 'status', COUNT(*), COUNT(DISTINCT customer_id) FROM raw_status
UNION ALL
SELECT 'population (zip codes)', COUNT(*), COUNT(DISTINCT zip_code) FROM raw_population;

-- name: dq02_missing_in_joins
-- Check 2: is any customer missing from a table? (LEFT JOIN + IS NULL finds them)
SELECT
    SUM(CASE WHEN sv.customer_id IS NULL THEN 1 ELSE 0 END) AS missing_in_services,
    SUM(CASE WHEN de.customer_id IS NULL THEN 1 ELSE 0 END) AS missing_in_demographics,
    SUM(CASE WHEN lo.customer_id IS NULL THEN 1 ELSE 0 END) AS missing_in_location,
    SUM(CASE WHEN po.zip_code    IS NULL THEN 1 ELSE 0 END) AS zip_missing_population
FROM raw_status st
LEFT JOIN raw_services     sv ON sv.customer_id = st.customer_id
LEFT JOIN raw_demographics de ON de.customer_id = st.customer_id
LEFT JOIN raw_location     lo ON lo.customer_id = st.customer_id
LEFT JOIN raw_population   po ON po.zip_code    = lo.zip_code;

-- name: dq03_blank_values
-- Check 3: which columns have blanks, and do the blanks mean something?
SELECT
    SUM(CASE WHEN offer IS NULL THEN 1 ELSE 0 END)                                   AS blank_offer,
    SUM(CASE WHEN internet_type IS NULL THEN 1 ELSE 0 END)                           AS blank_internet_type,
    SUM(CASE WHEN internet_type IS NULL AND internet_service = 'Yes' THEN 1 ELSE 0 END) AS blank_type_but_has_internet
FROM raw_services;
-- Expected: blank_offer = 3877 (no offer taken), blank_internet_type = 1526,
-- and 0 customers with internet but no internet type -> blanks simply mean "No Internet".

-- name: dq04_blank_churn_reason
-- Check 4: churn reason should be blank ONLY for customers who did not churn.
SELECT
    customer_status,
    COUNT(*) AS customers,
    SUM(CASE WHEN churn_reason IS NULL THEN 1 ELSE 0 END) AS blank_reason
FROM raw_status
GROUP BY customer_status;

-- name: dq05_single_value_columns
-- Check 5: columns with only one value carry no information and can be dropped.
SELECT 'quarter' AS column_name, COUNT(DISTINCT quarter) AS distinct_values FROM raw_services
UNION ALL
SELECT 'record_count', COUNT(DISTINCT record_count) FROM raw_services
UNION ALL
SELECT 'country', COUNT(DISTINCT country) FROM raw_location
UNION ALL
SELECT 'state', COUNT(DISTINCT state) FROM raw_location;

-- name: dq06_status_vs_churn_flag
-- Check 6: customer status, churn label and churn value must agree.
SELECT customer_status, churn_label, churn_value, COUNT(*) AS customers
FROM raw_status
GROUP BY customer_status, churn_label, churn_value
ORDER BY customer_status;

-- name: dq07_revenue_adds_up
-- Check 7: total revenue = total charges - refunds + extra data + long distance.
SELECT
    COUNT(*) AS customers,
    SUM(CASE WHEN ABS(total_revenue - (total_charges - total_refunds
                 + total_extra_data_charges + total_long_distance_charges)) > 0.01
             THEN 1 ELSE 0 END) AS rows_not_adding_up
FROM raw_services;

-- name: dq08_value_ranges
-- Check 8: are any values impossible (negative charges, age 200, etc.)?
SELECT
    MIN(sv.tenure_in_months) AS min_tenure, MAX(sv.tenure_in_months) AS max_tenure,
    MIN(sv.monthly_charge)   AS min_monthly_charge, MAX(sv.monthly_charge) AS max_monthly_charge,
    MIN(de.age)              AS min_age, MAX(de.age) AS max_age,
    MIN(st.satisfaction_score) AS min_satisfaction, MAX(st.satisfaction_score) AS max_satisfaction
FROM raw_services sv
JOIN raw_demographics de ON de.customer_id = sv.customer_id
JOIN raw_status       st ON st.customer_id = sv.customer_id;

-- name: dq09_joined_customers_tenure
-- Check 9: "Joined" customers signed up this quarter, so tenure should be 3 months or less.
SELECT st.customer_status, COUNT(*) AS customers,
       MIN(sv.tenure_in_months) AS min_tenure, MAX(sv.tenure_in_months) AS max_tenure
FROM raw_status st
JOIN raw_services sv ON sv.customer_id = st.customer_id
GROUP BY st.customer_status;

-- name: dq10_old_vs_new_version
-- Check 10: the download also has an OLDER single-table version of the same
-- customers. Count how many customers have different values in each version.
SELECT
    COUNT(*) AS customers_compared,
    SUM(CASE WHEN TRIM(lg.total_charges) = '' THEN 1 ELSE 0 END)          AS old_version_blank_charges,
    SUM(CASE WHEN lg.churn_label <> st.churn_label THEN 1 ELSE 0 END)     AS churn_label_different,
    SUM(CASE WHEN LOWER(lg.contract) <> LOWER(sv.contract) THEN 1 ELSE 0 END) AS contract_different,
    SUM(CASE WHEN COALESCE(lg.churn_reason, '') <> COALESCE(st.churn_reason, '') THEN 1 ELSE 0 END) AS churn_reason_different,
    SUM(CASE WHEN lg.churn_score <> st.churn_score THEN 1 ELSE 0 END)     AS churn_score_different,
    SUM(CASE WHEN lg.zip_code <> lo.zip_code THEN 1 ELSE 0 END)           AS zip_code_different
FROM raw_legacy_single_table lg
JOIN raw_status   st ON st.customer_id = lg.customer_id
JOIN raw_services sv ON sv.customer_id = lg.customer_id
JOIN raw_location lo ON lo.customer_id = lg.customer_id;
-- Decision: use the newer five-table version as the single source of truth.

-- name: dq11_reason_in_two_categories
-- Check 11: each churn reason should belong to exactly one churn category.
SELECT churn_reason, COUNT(DISTINCT churn_category) AS categories
FROM raw_status
WHERE churn_reason IS NOT NULL
GROUP BY churn_reason
HAVING COUNT(DISTINCT churn_category) > 1;
