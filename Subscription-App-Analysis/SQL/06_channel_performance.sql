-- MIDTERM PROJECT: SUBSCRIPTION APP ANALYSIS
-- 06_channel_performance.sql

-- 01. CHANNEL PERFORMANCE: monthly acquisition, payment, retention and spend
-- One row per month and first-touch acquisition channel; export this result only.
-- Acquisition metrics refer to signup cohorts; payments and revenue use transaction month.
-- M1 retention = share of signups with a paid event in the next calendar month.
-- Observed cohort LTV = all observed net revenue of users acquired in that month / signups.
-- Signup CAC = direct channel spend / signups in the same month.
-- Paid CAC = direct channel spend / first payments made in that month (not necessarily new signups).
-- Revenue/spend ratio is a historical attribution proxy, not causal campaign ROAS.
-- Global overhead is excluded; zero-spend channels have CAC 0 and undefined ROAS ratio.
WITH user_events AS (
SELECT u.user_id, u.acquisition_channel,
DATE_FORMAT(u.signup_date, '%Y-%m') AS signup_month,
MIN(CASE WHEN t.transaction_type = 'trial_start' THEN t.`date` END) AS first_trial_date,
MIN(CASE WHEN t.transaction_type = 'first_payment' THEN t.`date` END) AS first_payment_date,
MAX(CASE WHEN t.transaction_type IN ('first_payment', 'renewal', 'upgrade')
AND DATE_FORMAT(t.`date`, '%Y-%m') = DATE_FORMAT(DATE_ADD(CAST(DATE_FORMAT(u.signup_date, '%Y-%m-01') AS DATE), INTERVAL 1 MONTH), '%Y-%m')
THEN 1 ELSE 0 END) AS paid_in_m1,
SUM(COALESCE(t.amount_usd, 0)) AS observed_user_net_revenue_usd
FROM users u
LEFT JOIN transactions t ON u.user_id = t.user_id
GROUP BY u.user_id, u.acquisition_channel, u.signup_date
),
signup_cohorts AS (
SELECT signup_month AS report_month, acquisition_channel AS channel,
COUNT(*) AS registered_users,
SUM(first_trial_date IS NOT NULL) AS trial_users,
SUM(first_payment_date IS NOT NULL) AS cohort_paying_users,
SUM(first_trial_date IS NOT NULL AND first_payment_date >= first_trial_date) AS trial_to_paid_users,
SUM(paid_in_m1) AS m1_paying_users,
SUM(observed_user_net_revenue_usd) AS observed_cohort_net_revenue_usd
FROM user_events
GROUP BY signup_month, acquisition_channel
),
first_payments_monthly AS (
SELECT DATE_FORMAT(first_payment_date, '%Y-%m') AS report_month,
acquisition_channel AS channel, COUNT(*) AS new_paid_customers
FROM user_events
WHERE first_payment_date IS NOT NULL
GROUP BY DATE_FORMAT(first_payment_date, '%Y-%m'), acquisition_channel
),
transaction_revenue AS (
SELECT DATE_FORMAT(t.`date`, '%Y-%m') AS report_month,
u.acquisition_channel AS channel,
SUM(t.amount_usd) AS monthly_attributed_net_revenue_usd
FROM transactions t
INNER JOIN users u ON t.user_id = u.user_id
GROUP BY DATE_FORMAT(t.`date`, '%Y-%m'), u.acquisition_channel
),
channel_spend AS (
SELECT `month` AS report_month, channel, SUM(spend_usd) AS direct_spend_usd
FROM marketing_spend
WHERE country <> 'Global'
GROUP BY `month`, channel
),
month_channels AS (
SELECT report_month, channel FROM signup_cohorts
UNION
SELECT report_month, channel FROM first_payments_monthly
UNION
SELECT report_month, channel FROM transaction_revenue
UNION
SELECT report_month, channel FROM channel_spend
)
SELECT mc.report_month,
mc.channel,
COALESCE(sc.registered_users, 0) AS registered_users,
COALESCE(sc.trial_users, 0) AS trial_users,
COALESCE(sc.cohort_paying_users, 0) AS cohort_paying_users,
COALESCE(sc.trial_to_paid_users, 0) AS trial_to_paid_users,
CASE WHEN DATE_FORMAT(DATE_ADD(CAST(CONCAT(mc.report_month, '-01') AS DATE), INTERVAL 1 MONTH), '%Y-%m')
<= (SELECT DATE_FORMAT(MAX(`date`), '%Y-%m') FROM transactions)
THEN COALESCE(sc.m1_paying_users, 0) ELSE NULL END AS m1_paying_users,
COALESCE(fp.new_paid_customers, 0) AS new_paid_customers,
ROUND(COALESCE(sc.observed_cohort_net_revenue_usd, 0), 2) AS observed_cohort_net_revenue_usd,
ROUND(COALESCE(tr.monthly_attributed_net_revenue_usd, 0), 2) AS monthly_attributed_net_revenue_usd,
COALESCE(cs.direct_spend_usd, 0) AS direct_spend_usd,
ROUND(100.0 * sc.cohort_paying_users / NULLIF(sc.registered_users, 0), 2) AS signup_to_paid_pct,
ROUND(100.0 * sc.trial_to_paid_users / NULLIF(sc.trial_users, 0), 2) AS trial_to_paid_pct,
CASE WHEN DATE_FORMAT(DATE_ADD(CAST(CONCAT(mc.report_month, '-01') AS DATE), INTERVAL 1 MONTH), '%Y-%m')
<= (SELECT DATE_FORMAT(MAX(`date`), '%Y-%m') FROM transactions)
THEN ROUND(100.0 * sc.m1_paying_users / NULLIF(sc.registered_users, 0), 2)
ELSE NULL END AS m1_payment_retention_pct,
ROUND(sc.observed_cohort_net_revenue_usd / NULLIF(sc.registered_users, 0), 2) AS observed_cohort_ltv_usd,
ROUND(COALESCE(cs.direct_spend_usd, 0) / NULLIF(sc.registered_users, 0), 2) AS signup_cac_usd,
ROUND(COALESCE(cs.direct_spend_usd, 0) / NULLIF(fp.new_paid_customers, 0), 2) AS paid_cac_usd,
ROUND(tr.monthly_attributed_net_revenue_usd / NULLIF(cs.direct_spend_usd, 0), 2) AS attributed_revenue_spend_ratio
FROM month_channels mc
LEFT JOIN signup_cohorts sc ON mc.report_month = sc.report_month AND mc.channel = sc.channel
LEFT JOIN first_payments_monthly fp ON mc.report_month = fp.report_month AND mc.channel = fp.channel
LEFT JOIN transaction_revenue tr ON mc.report_month = tr.report_month AND mc.channel = tr.channel
LEFT JOIN channel_spend cs ON mc.report_month = cs.report_month AND mc.channel = cs.channel
ORDER BY mc.report_month, mc.channel;

-- REVIEW NOTES:
-- Across the export: SUM(registered_users) = 5000; SUM(new_paid_customers) = 3602.
-- SUM(monthly_attributed_net_revenue_usd) = 343563.00 USD.
-- SUM(direct_spend_usd) = 91780 USD (excludes 92750 USD Global overhead).
-- SUM(trial_users) = 3831; SUM(trial_to_paid_users) = 2452.
-- Never sum percentage/ratio columns; calculate overall rates from summed numerators/denominators.
-- M1 for the latest cohort may be unobservable; exclude incomplete cohort-months when comparing M1.
-- Export all rows once as 06_channel_performance_data.csv; do not create extra files.
