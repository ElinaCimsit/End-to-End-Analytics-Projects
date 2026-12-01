-- MIDTERM PROJECT: SUBSCRIPTION APP ANALYSIS
-- 07_black_friday.sql

-- 01. ANNUAL PLAN PRICING: October, November and December 2024
-- Compare prices within each country; list_price_usd is the US reference price.
SELECT DATE_FORMAT(t.`date`, '%Y-%m') AS payment_month,
u.country,
COUNT(*) AS annual_first_payments,
ROUND(AVG(t.amount_usd), 2) AS avg_annual_price_usd,
ROUND(MIN(t.amount_usd), 2) AS min_annual_price_usd,
ROUND(MAX(t.amount_usd), 2) AS max_annual_price_usd
FROM transactions t
INNER JOIN users u ON t.user_id = u.user_id
WHERE t.transaction_type = 'first_payment'
AND t.plan_id = 'P04'
AND t.`date` >= '2024-10-01'
AND t.`date` < '2025-01-01'
GROUP BY DATE_FORMAT(t.`date`, '%Y-%m'), u.country
ORDER BY payment_month, u.country;

-- 02. BLACK FRIDAY COHORT COMPARISON: equal 90-day observation window
-- November signups are a proxy for the Black Friday cohort, not proof of exposure.
-- M1/M2 are months with a payment, not confirmed active-subscription retention.
-- Revenue includes refunds and is measured within 90 days after each signup.
WITH user_activity AS (
SELECT u.user_id,
u.country,
DATE_FORMAT(u.signup_date, '%Y-%m') AS signup_cohort,
MAX(CASE WHEN t.transaction_type = 'first_payment'
AND t.`date` >= u.signup_date
AND t.`date` < DATE_ADD(u.signup_date, INTERVAL 90 DAY)
THEN 1 ELSE 0 END) AS paid_within_90d,
SUM(CASE WHEN t.transaction_type IN ('first_payment','renewal','upgrade','refund')
AND t.`date` >= u.signup_date
AND t.`date` < DATE_ADD(u.signup_date, INTERVAL 90 DAY)
THEN t.amount_usd ELSE 0 END) AS net_revenue_90d_usd,
MAX(CASE WHEN t.transaction_type IN ('first_payment','renewal','upgrade')
AND t.`date` >= DATE_ADD(CAST(DATE_FORMAT(u.signup_date, '%Y-%m-01') AS DATE), INTERVAL 1 MONTH)
AND t.`date` < DATE_ADD(CAST(DATE_FORMAT(u.signup_date, '%Y-%m-01') AS DATE), INTERVAL 2 MONTH)
THEN 1 ELSE 0 END) AS m1_payment_active,
MAX(CASE WHEN t.transaction_type IN ('first_payment','renewal','upgrade')
AND t.`date` >= DATE_ADD(CAST(DATE_FORMAT(u.signup_date, '%Y-%m-01') AS DATE), INTERVAL 2 MONTH)
AND t.`date` < DATE_ADD(CAST(DATE_FORMAT(u.signup_date, '%Y-%m-01') AS DATE), INTERVAL 3 MONTH)
THEN 1 ELSE 0 END) AS m2_payment_active
FROM users u
LEFT JOIN transactions t ON u.user_id = t.user_id
WHERE u.signup_date >= '2024-10-01'
AND u.signup_date < '2025-01-01'
GROUP BY u.user_id, u.country, u.signup_date
)
SELECT signup_cohort,
CASE WHEN signup_cohort = '2024-11' THEN 'Black Friday month' ELSE 'Comparison month' END AS cohort_group,
country,
COUNT(*) AS registered_users,
SUM(paid_within_90d) AS paying_users_90d,
SUM(m1_payment_active) AS m1_paying_users,
SUM(m2_payment_active) AS m2_paying_users,
ROUND(100.0 * SUM(m1_payment_active) / NULLIF(COUNT(*), 0), 2) AS m1_payment_retention_pct,
ROUND(100.0 * SUM(m2_payment_active) / NULLIF(COUNT(*), 0), 2) AS m2_payment_retention_pct,
ROUND(SUM(net_revenue_90d_usd), 2) AS net_revenue_90d_usd,
ROUND(SUM(net_revenue_90d_usd) / NULLIF(COUNT(*), 0), 2) AS observed_ltv_90d_usd
FROM user_activity
GROUP BY signup_cohort, country
ORDER BY signup_cohort, country;

-- REVIEW NOTES:
-- Export query 02 only as 07_black_friday_data.csv.
-- November's acquisition cohort may include users who did not use the promotion.
-- Compare countries separately because base plan prices vary by region.
-- A 90-day observed LTV is not a lifetime prediction or proof of campaign impact.
