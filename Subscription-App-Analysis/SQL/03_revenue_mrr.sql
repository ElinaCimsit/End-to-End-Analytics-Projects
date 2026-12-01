-- MIDTERM PROJECT: SUBSCRIPTION APP ANALYSIS
-- 03_revenue_mrr.sql

-- 01. REVENUE OVERVIEW: gross revenue, refunds and net revenue
SELECT COUNT(*) AS total_transactions,
SUM(transaction_type IN ('first_payment', 'renewal', 'upgrade')) AS payment_transactions,
ROUND(SUM(CASE WHEN transaction_type IN ('first_payment', 'renewal', 'upgrade') THEN amount_usd ELSE 0 END), 2) AS gross_revenue_usd,
ROUND(-SUM(CASE WHEN transaction_type = 'refund' THEN amount_usd ELSE 0 END), 2) AS refunded_usd,
ROUND(SUM(CASE WHEN transaction_type <> 'trial_start' THEN amount_usd ELSE 0 END), 2) AS net_revenue_usd,
COUNT(DISTINCT CASE WHEN transaction_type = 'first_payment' THEN user_id END) AS paying_users
FROM transactions;

-- 02. MONTHLY REVENUE: payments, refunds and month-over-month growth
WITH monthly AS (
SELECT DATE_FORMAT(`date`, '%Y-%m') AS revenue_month,
SUM(CASE WHEN transaction_type IN ('first_payment', 'renewal', 'upgrade') THEN amount_usd ELSE 0 END) AS gross_revenue_usd,
SUM(CASE WHEN transaction_type = 'refund' THEN amount_usd ELSE 0 END) AS refund_amount_usd,
SUM(CASE WHEN transaction_type <> 'trial_start' THEN amount_usd ELSE 0 END) AS net_revenue_usd
FROM transactions
GROUP BY DATE_FORMAT(`date`, '%Y-%m')
),
monthly_growth AS (
SELECT revenue_month, gross_revenue_usd, refund_amount_usd, net_revenue_usd,
LAG(net_revenue_usd) OVER (ORDER BY revenue_month) AS previous_month_revenue
FROM monthly
)
SELECT revenue_month,
ROUND(gross_revenue_usd, 2) AS gross_revenue_usd,
ROUND(-refund_amount_usd, 2) AS refunded_usd,
ROUND(net_revenue_usd, 2) AS net_revenue_usd,
ROUND(100.0 * (net_revenue_usd - previous_month_revenue) / NULLIF(previous_month_revenue, 0), 2) AS mom_growth_pct
FROM monthly_growth
ORDER BY revenue_month;

-- 03. REVENUE BY COUNTRY: monetary contribution of each market
SELECT u.country,
COUNT(DISTINCT CASE WHEN t.transaction_type = 'first_payment' THEN t.user_id END) AS paying_users,
ROUND(SUM(CASE WHEN t.transaction_type <> 'trial_start' THEN t.amount_usd ELSE 0 END), 2) AS net_revenue_usd
FROM transactions t
INNER JOIN users u ON t.user_id = u.user_id
GROUP BY u.country
ORDER BY net_revenue_usd DESC;

-- 04. REVENUE BY PLAN: payment volume and net revenue
SELECT p.plan_id, p.plan_name,
COUNT(CASE WHEN t.transaction_type IN ('first_payment', 'renewal', 'upgrade') THEN 1 END) AS payment_transactions,
ROUND(SUM(CASE WHEN t.transaction_type <> 'trial_start' THEN t.amount_usd ELSE 0 END), 2) AS net_revenue_usd
FROM transactions t
INNER JOIN subscription_plans p ON t.plan_id = p.plan_id
GROUP BY p.plan_id, p.plan_name
ORDER BY net_revenue_usd DESC;

-- 05. REVENUE PER USER: observed ARPU and ARPPU over the full dataset
WITH totals AS (
SELECT SUM(CASE WHEN transaction_type <> 'trial_start' THEN amount_usd ELSE 0 END) AS net_revenue_usd,
COUNT(DISTINCT CASE WHEN transaction_type = 'first_payment' THEN user_id END) AS paying_users
FROM transactions
)
SELECT ROUND(t.net_revenue_usd, 2) AS net_revenue_usd,
(SELECT COUNT(*) FROM users) AS registered_users,
t.paying_users,
ROUND(t.net_revenue_usd / NULLIF((SELECT COUNT(*) FROM users), 0), 2) AS observed_arpu_usd,
ROUND(t.net_revenue_usd / NULLIF(t.paying_users, 0), 2) AS observed_arppu_usd
FROM totals t;

-- 06. ESTIMATED MONTHLY RECURRING REVENUE: recurring billings allocated over plan durations
-- This is a revenue-recognition proxy, not contractual end-of-month MRR.
-- Lifetime payments and refunds are excluded; overlapping upgrades may overstate the estimate.
WITH RECURSIVE months AS (
SELECT CAST(DATE_FORMAT(MIN(`date`), '%Y-%m-01') AS DATE) AS month_start
FROM transactions
UNION ALL
SELECT DATE_ADD(month_start, INTERVAL 1 MONTH)
FROM months
WHERE month_start < (SELECT CAST(DATE_FORMAT(MAX(`date`), '%Y-%m-01') AS DATE) FROM transactions)
),
recurring_payments AS (
SELECT t.user_id, t.amount_usd, t.`date` AS period_start,
DATE_ADD(t.`date`, INTERVAL p.duration_days DAY) AS period_end,
p.duration_days
FROM transactions t
INNER JOIN subscription_plans p ON t.plan_id = p.plan_id
WHERE t.transaction_type IN ('first_payment', 'renewal', 'upgrade')
AND p.duration_days IS NOT NULL AND p.duration_days > 0
)
SELECT DATE_FORMAT(m.month_start, '%Y-%m') AS revenue_month,
ROUND(COALESCE(SUM(r.amount_usd * GREATEST(0,
TIMESTAMPDIFF(SECOND,
GREATEST(r.period_start, CAST(m.month_start AS DATETIME)),
LEAST(r.period_end, DATE_ADD(m.month_start, INTERVAL 1 MONTH)))
) / (r.duration_days * 86400.0)), 0), 2) AS estimated_recurring_revenue_usd
FROM months m
LEFT JOIN recurring_payments r
ON r.period_start < DATE_ADD(m.month_start, INTERVAL 1 MONTH)
AND r.period_end > m.month_start
GROUP BY m.month_start
ORDER BY m.month_start;

-- 07. EXPORT DATASET: monthly country revenue and estimated recurring revenue
-- One row per month/country; supports country filters, monthly charts and totals.
WITH RECURSIVE months AS (
SELECT CAST(DATE_FORMAT(MIN(`date`), '%Y-%m-01') AS DATE) AS month_start
FROM transactions
UNION ALL
SELECT DATE_ADD(month_start, INTERVAL 1 MONTH)
FROM months
WHERE month_start < (SELECT CAST(DATE_FORMAT(MAX(`date`), '%Y-%m-01') AS DATE) FROM transactions)
),
monthly_revenue AS (
SELECT DATE_FORMAT(t.`date`, '%Y-%m') AS revenue_month,
u.country,
COUNT(*) AS transaction_count,
SUM(CASE WHEN t.transaction_type IN ('first_payment', 'renewal', 'upgrade') THEN t.amount_usd ELSE 0 END) AS gross_revenue_usd,
SUM(CASE WHEN t.transaction_type = 'refund' THEN t.amount_usd ELSE 0 END) AS refund_amount_usd,
SUM(CASE WHEN t.transaction_type <> 'trial_start' THEN t.amount_usd ELSE 0 END) AS net_revenue_usd
FROM transactions t
INNER JOIN users u ON t.user_id = u.user_id
GROUP BY DATE_FORMAT(t.`date`, '%Y-%m'), u.country
),
recurring_payments AS (
SELECT u.country, t.amount_usd, t.`date` AS period_start,
DATE_ADD(t.`date`, INTERVAL p.duration_days DAY) AS period_end,
p.duration_days
FROM transactions t
INNER JOIN users u ON t.user_id = u.user_id
INNER JOIN subscription_plans p ON t.plan_id = p.plan_id
WHERE t.transaction_type IN ('first_payment', 'renewal', 'upgrade')
AND p.duration_days IS NOT NULL AND p.duration_days > 0
),
monthly_recurring AS (
SELECT DATE_FORMAT(m.month_start, '%Y-%m') AS revenue_month,
r.country,
SUM(r.amount_usd * GREATEST(0,
TIMESTAMPDIFF(SECOND,
GREATEST(r.period_start, CAST(m.month_start AS DATETIME)),
LEAST(r.period_end, DATE_ADD(m.month_start, INTERVAL 1 MONTH)))
) / (r.duration_days * 86400.0)) AS estimated_recurring_revenue_usd
FROM months m
INNER JOIN recurring_payments r
ON r.period_start < DATE_ADD(m.month_start, INTERVAL 1 MONTH)
AND r.period_end > m.month_start
GROUP BY m.month_start, r.country
)
SELECT mr.revenue_month, mr.country,
mr.transaction_count,
ROUND(mr.gross_revenue_usd, 2) AS gross_revenue_usd,
ROUND(-mr.refund_amount_usd, 2) AS refunded_usd,
ROUND(mr.net_revenue_usd, 2) AS net_revenue_usd,
ROUND(COALESCE(mc.estimated_recurring_revenue_usd, 0), 2) AS estimated_recurring_revenue_usd
FROM monthly_revenue mr
LEFT JOIN monthly_recurring mc
ON mc.revenue_month = mr.revenue_month AND mc.country = mr.country
ORDER BY mr.revenue_month, mr.country;

-- REVIEW NOTES:
-- Query 07 is the only CSV export needed for this block: 03_revenue_data.csv.
-- Monthly revenue is cash-flow by transaction date, net of negative refunds.
-- Observed ARPU/ARPPU use cumulative net revenue over the whole dataset.
-- Estimated recurring revenue is not exact contractual end-of-month MRR.
-- Lifetime payments, refunds and subscription overlaps require care when interpreting the estimate.
