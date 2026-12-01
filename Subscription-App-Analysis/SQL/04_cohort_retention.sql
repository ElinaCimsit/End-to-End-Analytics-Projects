-- MIDTERM PROJECT: SUBSCRIPTION APP ANALYSIS
-- 04_cohort_retention.sql

-- 01. COHORT RETENTION: paying users by signup cohort and month since signup
-- A user is retained in a month if they have first_payment, renewal or upgrade.
-- M0 is payment activity during signup month, not automatically 100%.
WITH RECURSIVE months AS (
SELECT CAST(DATE_FORMAT(MIN(signup_date), '%Y-%m-01') AS DATE) AS month_start
FROM users
UNION ALL
SELECT DATE_ADD(month_start, INTERVAL 1 MONTH)
FROM months
WHERE month_start < (SELECT CAST(DATE_FORMAT(MAX(`date`), '%Y-%m-01') AS DATE) FROM transactions)
),
cohorts AS (
SELECT DATE_FORMAT(signup_date, '%Y-%m') AS signup_cohort,
CAST(DATE_FORMAT(signup_date, '%Y-%m-01') AS DATE) AS cohort_start,
COUNT(*) AS cohort_size
FROM users
GROUP BY DATE_FORMAT(signup_date, '%Y-%m'), CAST(DATE_FORMAT(signup_date, '%Y-%m-01') AS DATE)
),
paid_months AS (
SELECT DISTINCT t.user_id, DATE_FORMAT(t.`date`, '%Y-%m') AS payment_month
FROM transactions t
WHERE t.transaction_type IN ('first_payment', 'renewal', 'upgrade')
)
SELECT c.signup_cohort,
TIMESTAMPDIFF(MONTH, c.cohort_start, m.month_start) AS cohort_month,
DATE_FORMAT(m.month_start, '%Y-%m') AS activity_month,
c.cohort_size,
COUNT(pm.user_id) AS paying_users,
ROUND(100.0 * COUNT(pm.user_id) / NULLIF(c.cohort_size, 0), 2) AS retention_rate_pct
FROM cohorts c
INNER JOIN months m ON m.month_start >= c.cohort_start
INNER JOIN users u ON DATE_FORMAT(u.signup_date, '%Y-%m') = c.signup_cohort
LEFT JOIN paid_months pm ON pm.user_id = u.user_id
AND pm.payment_month = DATE_FORMAT(m.month_start, '%Y-%m')
GROUP BY c.signup_cohort, c.cohort_start, m.month_start, c.cohort_size
ORDER BY c.signup_cohort, cohort_month;

-- 02. CHURN SNAPSHOT: no subsequent paid event within twice the last plan duration
-- Exclude Lifetime; only classify when the full observation window has elapsed.
-- This is a payment-inactivity proxy, not a cancellation event or monthly churn rate.
WITH last_paid AS (
SELECT t.user_id, t.`date` AS last_payment_date, t.plan_id,
ROW_NUMBER() OVER (PARTITION BY t.user_id ORDER BY t.`date` DESC, t.transaction_id DESC) AS rn
FROM transactions t
WHERE t.transaction_type IN ('first_payment', 'renewal', 'upgrade')
),
user_status AS (
SELECT DATE_FORMAT(u.signup_date, '%Y-%m') AS signup_cohort,
DATE_ADD(lp.last_payment_date, INTERVAL (2 * p.duration_days) DAY) AS churn_deadline,
(SELECT MAX(`date`) FROM transactions) AS observation_end
FROM users u
INNER JOIN last_paid lp ON u.user_id = lp.user_id AND lp.rn = 1
INNER JOIN subscription_plans p ON lp.plan_id = p.plan_id
WHERE p.duration_days IS NOT NULL AND p.duration_days > 0
)
SELECT signup_cohort,
COUNT(*) AS renewable_paying_users,
SUM(churn_deadline <= observation_end) AS observed_churned_users,
SUM(churn_deadline > observation_end) AS not_yet_classifiable,
ROUND(100.0 * SUM(churn_deadline <= observation_end) / NULLIF(COUNT(*), 0), 2) AS observed_churn_share_pct
FROM user_status
GROUP BY signup_cohort
ORDER BY signup_cohort;

-- 03. EXPORT DATASET: cohort retention plus churn snapshot in one CSV
-- Filter metric_type in Excel/Tableau; churn rows have cohort_month = NULL.
WITH RECURSIVE months AS (
SELECT CAST(DATE_FORMAT(MIN(signup_date), '%Y-%m-01') AS DATE) AS month_start
FROM users
UNION ALL
SELECT DATE_ADD(month_start, INTERVAL 1 MONTH)
FROM months
WHERE month_start < (SELECT CAST(DATE_FORMAT(MAX(`date`), '%Y-%m-01') AS DATE) FROM transactions)
),
cohorts AS (
SELECT DATE_FORMAT(signup_date, '%Y-%m') AS signup_cohort,
CAST(DATE_FORMAT(signup_date, '%Y-%m-01') AS DATE) AS cohort_start,
COUNT(*) AS cohort_size
FROM users
GROUP BY DATE_FORMAT(signup_date, '%Y-%m'), CAST(DATE_FORMAT(signup_date, '%Y-%m-01') AS DATE)
),
paid_months AS (
SELECT DISTINCT user_id, DATE_FORMAT(`date`, '%Y-%m') AS payment_month
FROM transactions
WHERE transaction_type IN ('first_payment', 'renewal', 'upgrade')
),
retention AS (
SELECT c.signup_cohort,
TIMESTAMPDIFF(MONTH, c.cohort_start, m.month_start) AS cohort_month,
DATE_FORMAT(m.month_start, '%Y-%m') AS activity_month,
c.cohort_size,
COUNT(pm.user_id) AS paying_users
FROM cohorts c
INNER JOIN months m ON m.month_start >= c.cohort_start
INNER JOIN users u ON DATE_FORMAT(u.signup_date, '%Y-%m') = c.signup_cohort
LEFT JOIN paid_months pm ON pm.user_id = u.user_id
AND pm.payment_month = DATE_FORMAT(m.month_start, '%Y-%m')
GROUP BY c.signup_cohort, c.cohort_start, m.month_start, c.cohort_size
),
last_paid AS (
SELECT t.user_id, t.`date` AS last_payment_date, t.plan_id,
ROW_NUMBER() OVER (PARTITION BY t.user_id ORDER BY t.`date` DESC, t.transaction_id DESC) AS rn
FROM transactions t
WHERE t.transaction_type IN ('first_payment', 'renewal', 'upgrade')
),
churn AS (
SELECT DATE_FORMAT(u.signup_date, '%Y-%m') AS signup_cohort,
COUNT(*) AS renewable_paying_users,
SUM(DATE_ADD(lp.last_payment_date, INTERVAL (2 * p.duration_days) DAY)
<= (SELECT MAX(`date`) FROM transactions)) AS churned_users,
SUM(DATE_ADD(lp.last_payment_date, INTERVAL (2 * p.duration_days) DAY)
> (SELECT MAX(`date`) FROM transactions)) AS not_yet_classifiable
FROM users u
INNER JOIN last_paid lp ON u.user_id = lp.user_id AND lp.rn = 1
INNER JOIN subscription_plans p ON lp.plan_id = p.plan_id
WHERE p.duration_days IS NOT NULL AND p.duration_days > 0
GROUP BY DATE_FORMAT(u.signup_date, '%Y-%m')
)
SELECT 'retention' AS metric_type,
r.signup_cohort, r.cohort_month, r.activity_month, r.cohort_size,
r.paying_users,
ROUND(100.0 * r.paying_users / NULLIF(r.cohort_size, 0), 2) AS retention_rate_pct,
NULL AS renewable_paying_users,
NULL AS observed_churned_users,
NULL AS not_yet_classifiable
FROM retention r
UNION ALL
SELECT 'churn_snapshot',
c.signup_cohort, NULL, NULL, c.cohort_size,
NULL, NULL,
COALESCE(ch.renewable_paying_users, 0),
COALESCE(ch.churned_users, 0),
COALESCE(ch.not_yet_classifiable, 0)
FROM cohorts c
LEFT JOIN churn ch ON c.signup_cohort = ch.signup_cohort
ORDER BY signup_cohort, metric_type DESC, cohort_month;

-- REVIEW NOTES:
-- Sum of cohort sizes across distinct signup_cohort values should equal 5000.
-- In retention rows, paying_users cannot exceed cohort_size.
-- The final activity month is incomplete (last transaction: 2025-08-30).
-- Churn is an as-of-data-end proxy; Lifetime is excluded from the denominator.
-- Export query 03 once as 04_cohort_retention_data.csv.
