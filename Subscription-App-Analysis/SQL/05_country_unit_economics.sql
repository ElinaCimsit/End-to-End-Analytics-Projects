-- MIDTERM PROJECT: SUBSCRIPTION APP ANALYSIS
-- 05_country_unit_economics.sql

-- 01. COUNTRY UNIT ECONOMICS: observed LTV, CAC and LTV/CAC
-- Observed LTV = net transaction revenue / all registered users in the country.
-- CAC = country-specific marketing spend / registered users (signup CAC).
-- Global marketing overhead is excluded: no justified allocation to countries.
-- Values are historical observations, not forecasts or true lifetime LTV.
WITH country_users AS (
SELECT country, COUNT(*) AS registered_users
FROM users
GROUP BY country
),
country_payers AS (
SELECT u.country, COUNT(DISTINCT t.user_id) AS paying_users
FROM transactions t
INNER JOIN users u ON t.user_id = u.user_id
WHERE t.transaction_type = 'first_payment'
GROUP BY u.country
),
country_revenue AS (
SELECT u.country,
SUM(CASE WHEN t.transaction_type IN ('first_payment', 'renewal', 'upgrade') THEN t.amount_usd ELSE 0 END) AS gross_revenue_usd,
SUM(CASE WHEN t.transaction_type = 'refund' THEN -t.amount_usd ELSE 0 END) AS refunded_usd,
SUM(t.amount_usd) AS net_revenue_usd
FROM transactions t
INNER JOIN users u ON t.user_id = u.user_id
GROUP BY u.country
),
country_spend AS (
SELECT country, SUM(spend_usd) AS marketing_spend_usd
FROM marketing_spend
WHERE country <> 'Global'
GROUP BY country
)
SELECT cu.country,
cu.registered_users,
COALESCE(cp.paying_users, 0) AS paying_users,
ROUND(100.0 * COALESCE(cp.paying_users, 0) / NULLIF(cu.registered_users, 0), 2) AS signup_to_paid_pct,
ROUND(COALESCE(cr.gross_revenue_usd, 0), 2) AS gross_revenue_usd,
ROUND(COALESCE(cr.refunded_usd, 0), 2) AS refunded_usd,
ROUND(COALESCE(cr.net_revenue_usd, 0), 2) AS net_revenue_usd,
COALESCE(cs.marketing_spend_usd, 0) AS marketing_spend_usd,
ROUND(COALESCE(cr.net_revenue_usd, 0) / NULLIF(cu.registered_users, 0), 2) AS observed_ltv_usd,
ROUND(COALESCE(cs.marketing_spend_usd, 0) / NULLIF(cu.registered_users, 0), 2) AS signup_cac_usd,
ROUND(
(COALESCE(cr.net_revenue_usd, 0) / NULLIF(cu.registered_users, 0)) /
NULLIF(COALESCE(cs.marketing_spend_usd, 0) / NULLIF(cu.registered_users, 0), 0), 2
) AS ltv_cac_ratio
FROM country_users cu
LEFT JOIN country_payers cp ON cu.country = cp.country
LEFT JOIN country_revenue cr ON cu.country = cr.country
LEFT JOIN country_spend cs ON cu.country = cs.country
ORDER BY cu.country;

-- 02. SPEND RECONCILIATION: country spend vs unallocated Global overhead
-- This is a validation check only; do not export it as another CSV.
SELECT COUNT(*) AS spend_records,
SUM(spend_usd) AS total_marketing_spend_usd,
SUM(CASE WHEN country = 'Global' THEN spend_usd ELSE 0 END) AS unallocated_global_usd,
SUM(CASE WHEN country <> 'Global' THEN spend_usd ELSE 0 END) AS country_spend_usd
FROM marketing_spend;

-- REVIEW NOTES:
-- Export the result of query 01 only as 05_country_unit_economics_data.csv.
-- Query 01 should return six countries; user and net revenue totals should
-- match earlier blocks (5000 users, 3602 payers, 343563.00 USD net revenue).
-- Country-specific CAC excludes Global overhead and should be labeled accordingly.
-- Both LTV and CAC use all observed periods, not matched acquisition cohorts.
