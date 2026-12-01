-- MIDTERM PROJECT: SUBSCRIPTION APP ANALYSIS
-- 08_facebook_ads_cac.sql

-- 01. FACEBOOK ADS CAC TREND: monthly acquisition cost and channel mix
-- First-touch acquisition is based on signup month; Global spend is excluded.
-- Paid users are those with an observed first_payment by the dataset end.
-- CAC uses same-month direct spend and the corresponding signup cohort.
-- Revenue is not required for this CAC trend; do not confuse spend share with ROAS.
WITH paying_users AS (
SELECT DISTINCT user_id
FROM transactions
WHERE transaction_type = 'first_payment'
),
monthly_users AS (
SELECT DATE_FORMAT(u.signup_date, '%Y-%m') AS report_month,
u.acquisition_channel AS channel,
COUNT(*) AS registered_users,
COUNT(p.user_id) AS paying_users
FROM users u
LEFT JOIN paying_users p ON u.user_id = p.user_id
GROUP BY DATE_FORMAT(u.signup_date, '%Y-%m'), u.acquisition_channel
),
monthly_spend AS (
SELECT `month` AS report_month,
channel,
SUM(spend_usd) AS direct_spend_usd
FROM marketing_spend
WHERE country <> 'Global'
GROUP BY `month`, channel
),
month_channels AS (
SELECT report_month, channel FROM monthly_users
UNION
SELECT report_month, channel FROM monthly_spend
),
monthly AS (
SELECT mc.report_month,
mc.channel,
COALESCE(mu.registered_users, 0) AS registered_users,
COALESCE(mu.paying_users, 0) AS paying_users,
COALESCE(ms.direct_spend_usd, 0) AS direct_spend_usd
FROM month_channels mc
LEFT JOIN monthly_users mu ON mc.report_month = mu.report_month AND mc.channel = mu.channel
LEFT JOIN monthly_spend ms ON mc.report_month = ms.report_month AND mc.channel = ms.channel
),
monthly_metrics AS (
SELECT report_month,
channel,
registered_users,
paying_users,
direct_spend_usd,
ROUND(direct_spend_usd / NULLIF(registered_users, 0), 2) AS signup_cac_usd,
ROUND(direct_spend_usd / NULLIF(paying_users, 0), 2) AS paid_cac_usd,
ROUND(100.0 * direct_spend_usd / NULLIF(SUM(direct_spend_usd) OVER (PARTITION BY report_month), 0), 2) AS direct_spend_share_pct,
ROUND(100.0 * registered_users / NULLIF(SUM(registered_users) OVER (PARTITION BY report_month), 0), 2) AS signup_share_pct
FROM monthly
),
trends AS (
SELECT report_month,
channel,
registered_users,
paying_users,
direct_spend_usd,
signup_cac_usd,
paid_cac_usd,
direct_spend_share_pct,
signup_share_pct,
LAG(signup_cac_usd) OVER (PARTITION BY channel ORDER BY report_month) AS previous_signup_cac_usd,
LAG(paid_cac_usd) OVER (PARTITION BY channel ORDER BY report_month) AS previous_paid_cac_usd
FROM monthly_metrics
)
SELECT report_month,
channel,
registered_users,
paying_users,
direct_spend_usd,
signup_cac_usd,
paid_cac_usd,
direct_spend_share_pct,
signup_share_pct,
ROUND(100.0 * (signup_cac_usd - previous_signup_cac_usd) / NULLIF(previous_signup_cac_usd, 0), 2) AS signup_cac_mom_pct,
ROUND(100.0 * (paid_cac_usd - previous_paid_cac_usd) / NULLIF(previous_paid_cac_usd, 0), 2) AS paid_cac_mom_pct
FROM trends
ORDER BY report_month, channel;

-- REVIEW NOTES:
-- Export this result only as 08_facebook_ads_cac_data.csv.
-- Compare Facebook Ads with other paid channels, not organic zero-spend channels.
-- Same-month spend / signups is a cohort proxy for CAC, not user-level attribution.
-- Global overhead is excluded; August 2025 has limited payment observation time.
-- Compare month-over-month changes with channel spend/signup shares before interpreting spikes.
