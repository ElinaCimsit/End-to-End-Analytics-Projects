-- MIDTERM PROJECT: SUBSCRIPTION APP ANALYSIS
-- 02_users_funnel.sql

-- 01. USER OVERVIEW: registered, paying and non-paying users
WITH first_payments AS (
SELECT user_id, MIN(`date`) AS first_payment_date
FROM transactions
WHERE transaction_type = 'first_payment'
GROUP BY user_id
)
SELECT COUNT(*) AS total_users,
COUNT(fp.user_id) AS paying_users,
COUNT(*) - COUNT(fp.user_id) AS non_paying_users,
ROUND(100.0 * COUNT(fp.user_id) / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct
FROM users u
LEFT JOIN first_payments fp ON u.user_id = fp.user_id;

-- 02. MONTHLY SIGNUPS: number of new users by registration month
SELECT DATE_FORMAT(signup_date, '%Y-%m') AS signup_month,
COUNT(*) AS new_users
FROM users
GROUP BY DATE_FORMAT(signup_date, '%Y-%m')
ORDER BY signup_month;

-- 03. SUBSCRIPTION FUNNEL: registration, trial and first payment
-- trial_to_paid counts a first payment occurring on or after the first trial.
WITH trial_events AS (
SELECT user_id, MIN(`date`) AS first_trial_date
FROM transactions
WHERE transaction_type = 'trial_start'
GROUP BY user_id
),
first_payments AS (
SELECT user_id, MIN(`date`) AS first_payment_date
FROM transactions
WHERE transaction_type = 'first_payment'
GROUP BY user_id
)
SELECT COUNT(*) AS registered_users,
COUNT(te.user_id) AS trial_users,
COUNT(fp.user_id) AS paying_users,
SUM(CASE WHEN te.user_id IS NOT NULL AND fp.first_payment_date >= te.first_trial_date THEN 1 ELSE 0 END) AS trial_to_paid_users,
ROUND(100.0 * COUNT(te.user_id) / NULLIF(COUNT(*), 0), 2) AS signup_to_trial_pct,
ROUND(100.0 * SUM(CASE WHEN te.user_id IS NOT NULL AND fp.first_payment_date >= te.first_trial_date THEN 1 ELSE 0 END) / NULLIF(COUNT(te.user_id), 0), 2) AS trial_to_paid_pct,
ROUND(100.0 * COUNT(fp.user_id) / NULLIF(COUNT(*), 0), 2) AS signup_to_paid_pct
FROM users u
LEFT JOIN trial_events te ON u.user_id = te.user_id
LEFT JOIN first_payments fp ON u.user_id = fp.user_id;

-- 04. TIME TO FIRST PAYMENT: average and range in days
-- signup_date has no time of day; elapsed time assumes midnight at signup.
WITH first_payments AS (
SELECT user_id, MIN(`date`) AS first_payment_date
FROM transactions
WHERE transaction_type = 'first_payment'
GROUP BY user_id
)
SELECT COUNT(*) AS paying_users,
ROUND(AVG(TIMESTAMPDIFF(SECOND, u.signup_date, fp.first_payment_date) / 86400.0), 2) AS avg_days_to_first_payment,
MIN(DATEDIFF(fp.first_payment_date, u.signup_date)) AS min_days_to_payment,
MAX(DATEDIFF(fp.first_payment_date, u.signup_date)) AS max_days_to_payment
FROM users u
INNER JOIN first_payments fp ON u.user_id = fp.user_id;

-- 05. COUNTRY CONVERSION: paying users and conversion rate
WITH first_payments AS (
SELECT DISTINCT user_id
FROM transactions
WHERE transaction_type = 'first_payment'
)
SELECT u.country,
COUNT(*) AS total_users,
COUNT(fp.user_id) AS paying_users,
ROUND(100.0 * COUNT(fp.user_id) / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct
FROM users u
LEFT JOIN first_payments fp ON u.user_id = fp.user_id
GROUP BY u.country
ORDER BY conversion_rate_pct DESC;

-- 06. CHANNEL CONVERSION: first-touch acquisition channels
WITH first_payments AS (
SELECT DISTINCT user_id
FROM transactions
WHERE transaction_type = 'first_payment'
)
SELECT u.acquisition_channel,
COUNT(*) AS total_users,
COUNT(fp.user_id) AS paying_users,
ROUND(100.0 * COUNT(fp.user_id) / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct
FROM users u
LEFT JOIN first_payments fp ON u.user_id = fp.user_id
GROUP BY u.acquisition_channel
ORDER BY conversion_rate_pct DESC;

-- 07. PLATFORM CONVERSION: iOS, Android and Web
WITH first_payments AS (
SELECT DISTINCT user_id
FROM transactions
WHERE transaction_type = 'first_payment'
)
SELECT u.platform,
COUNT(*) AS total_users,
COUNT(fp.user_id) AS paying_users,
ROUND(100.0 * COUNT(fp.user_id) / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct
FROM users u
LEFT JOIN first_payments fp ON u.user_id = fp.user_id
GROUP BY u.platform
ORDER BY conversion_rate_pct DESC;

-- 08. MONTHLY COHORT CONVERSION: conversion by signup month
-- Recent cohorts have less time to convert before the last transaction date.
WITH first_payments AS (
SELECT user_id, MIN(`date`) AS first_payment_date
FROM transactions
WHERE transaction_type = 'first_payment'
GROUP BY user_id
)
SELECT DATE_FORMAT(u.signup_date, '%Y-%m') AS signup_month,
COUNT(*) AS registered_users,
COUNT(fp.user_id) AS paying_users,
COUNT(*) - COUNT(fp.user_id) AS non_paying_users,
ROUND(100.0 * COUNT(fp.user_id) / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct
FROM users u
LEFT JOIN first_payments fp ON u.user_id = fp.user_id
GROUP BY DATE_FORMAT(u.signup_date, '%Y-%m')
ORDER BY signup_month;

-- 09. PAYMENT PATH: trial-to-paid versus direct first payment
-- A trial counts only if it occurred on or before the user's first payment.
WITH first_payments AS (
SELECT user_id, MIN(`date`) AS first_payment_date
FROM transactions
WHERE transaction_type = 'first_payment'
GROUP BY user_id
),
trial_before_payment AS (
SELECT DISTINCT t.user_id
FROM transactions t
INNER JOIN first_payments fp ON t.user_id = fp.user_id
WHERE t.transaction_type = 'trial_start'
AND t.`date` <= fp.first_payment_date
)
SELECT CASE WHEN tbp.user_id IS NOT NULL THEN 'Trial to Paid' ELSE 'Direct Payment' END AS payment_path,
COUNT(*) AS paying_users
FROM first_payments fp
LEFT JOIN trial_before_payment tbp ON fp.user_id = tbp.user_id
GROUP BY payment_path
ORDER BY paying_users DESC;

-- REVIEW NOTES:
-- Total registered users should equal 5000 (from 01_data_validation.sql).
-- Country, channel, platform and signup-month user totals should each equal 5000.
-- Trial-to-Paid + Direct Payment should equal paying_users in query 01.
-- Save query results for later Excel and Tableau exports after validation.


-- 10. EXPORT DATASET: complete user funnel analysis
WITH first_payments AS (
SELECT user_id, MIN(`date`) AS first_payment_date
FROM transactions
WHERE transaction_type = 'first_payment'
GROUP BY user_id
),
trial_events AS (
SELECT user_id, MIN(`date`) AS first_trial_date
FROM transactions
WHERE transaction_type = 'trial_start'
GROUP BY user_id
)
SELECT u.user_id,
u.signup_date,
DATE_FORMAT(u.signup_date, '%Y-%m') AS signup_month,
u.country,
u.platform,
u.acquisition_channel,
u.age_group,
CASE WHEN te.user_id IS NOT NULL THEN 1 ELSE 0 END AS has_trial,
CASE WHEN fp.user_id IS NOT NULL THEN 1 ELSE 0 END AS has_payment,
CASE WHEN te.first_trial_date <= fp.first_payment_date THEN 1 ELSE 0 END AS trial_to_paid,
CASE
WHEN fp.user_id IS NULL THEN 'Non-Paying'
WHEN te.first_trial_date <= fp.first_payment_date THEN 'Trial to Paid'
ELSE 'Direct Payment'
END AS payment_path,
te.first_trial_date,
fp.first_payment_date,
ROUND(TIMESTAMPDIFF(SECOND, u.signup_date,
fp.first_payment_date) / 86400.0, 2) AS days_to_first_payment
FROM users u
LEFT JOIN first_payments fp ON u.user_id = fp.user_id
LEFT JOIN trial_events te ON u.user_id = te.user_id
ORDER BY u.user_id;

-- 11. EXTENDED SUBSCRIPTION FUNNEL:
-- Renewal and Upgrade by country and overall

WITH user_events AS (
    SELECT
        u.user_id,
        u.country,
        MIN(CASE WHEN t.transaction_type = 'first_payment'
            THEN t.`date` END) AS first_payment_date,
        MIN(CASE WHEN t.transaction_type = 'renewal'
            THEN t.`date` END) AS first_renewal_date,
        MIN(CASE WHEN t.transaction_type = 'upgrade'
            THEN t.`date` END) AS first_upgrade_date,
        MIN(CASE WHEN t.transaction_type = 'trial_start'
            THEN t.`date` END) AS first_trial_date
    FROM users u
    LEFT JOIN transactions t
        ON u.user_id = t.user_id
    GROUP BY u.user_id, u.country
),
user_flags AS (
    SELECT
        user_id,
        country,
        CASE WHEN first_trial_date IS NOT NULL
            THEN 1 ELSE 0 END AS has_trial,
        CASE WHEN first_payment_date IS NOT NULL
            THEN 1 ELSE 0 END AS has_payment,
        CASE WHEN first_trial_date <= first_payment_date
            THEN 1 ELSE 0 END AS trial_to_paid,
        CASE WHEN first_renewal_date >= first_payment_date
            THEN 1 ELSE 0 END AS has_renewal,
        CASE WHEN first_upgrade_date >= first_payment_date
            THEN 1 ELSE 0 END AS has_upgrade
    FROM user_events
)
SELECT
    COALESCE(country, 'TOTAL') AS country,
    COUNT(*) AS registered_users,
    SUM(has_trial) AS trial_users,
    SUM(has_payment) AS paying_users,
    SUM(trial_to_paid) AS trial_to_paid_users,
    SUM(has_payment) - SUM(trial_to_paid)
        AS direct_paying_users,
    SUM(has_renewal) AS renewed_users,
    SUM(has_upgrade) AS upgraded_users,
    ROUND(100.0 * SUM(has_trial)
        / NULLIF(COUNT(*), 0), 2)
        AS signup_to_trial_pct,
    ROUND(100.0 * SUM(trial_to_paid)
        / NULLIF(SUM(has_trial), 0), 2)
        AS trial_to_paid_pct,
    ROUND(100.0 * SUM(has_payment)
        / NULLIF(COUNT(*), 0), 2)
        AS signup_to_paid_pct,
    ROUND(100.0 * SUM(has_renewal)
        / NULLIF(SUM(has_payment), 0), 2)
        AS paid_to_renewal_pct,
    ROUND(100.0 * SUM(has_upgrade)
        / NULLIF(SUM(has_payment), 0), 2)
        AS paid_to_upgrade_pct
FROM user_flags
GROUP BY country WITH ROLLUP;
