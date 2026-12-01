-- MIDTERM PROJECT: SUBSCRIPTION APP ANALYSIS
-- 01_data_validation.sql

-- 01. DATABASE STRUCTURE: available tables
SHOW TABLES;

-- 02. DATABASE STRUCTURE: columns, types, nullability, keys
SELECT table_name, ordinal_position, column_name, data_type,
       is_nullable, column_key
FROM information_schema.columns
WHERE table_schema = DATABASE()
  AND table_name IN ('users', 'subscription_plans',
                     'transactions', 'marketing_spend')
ORDER BY table_name, ordinal_position;

-- 03. ROW COUNT: total records in each table
SELECT 'users' AS table_name, COUNT(*) AS row_count FROM users
UNION ALL
SELECT 'subscription_plans', COUNT(*) FROM subscription_plans
UNION ALL
SELECT 'transactions', COUNT(*) FROM transactions
UNION ALL
SELECT 'marketing_spend', COUNT(*) FROM marketing_spend;

-- 04. MISSING VALUES: nulls in fields essential for analysis
-- duration_days is intentionally NULL for Lifetime (P05), so excluded.
SELECT 'users' AS table_name, COUNT(*) AS row_count,
       SUM(user_id IS NULL) AS missing_id,
       SUM(signup_date IS NULL) AS missing_date,
       SUM(country IS NULL OR TRIM(country) = '') AS missing_country,
       SUM(acquisition_channel IS NULL OR TRIM(acquisition_channel) = '') AS missing_channel
FROM users
UNION ALL
SELECT 'subscription_plans', COUNT(*),
       SUM(plan_id IS NULL), NULL,
       SUM(plan_name IS NULL OR TRIM(plan_name) = ''),
       SUM(list_price_usd IS NULL)
FROM subscription_plans
UNION ALL
SELECT 'transactions', COUNT(*),
       SUM(transaction_id IS NULL),
       SUM(`date` IS NULL),
       SUM(user_id IS NULL),
       SUM(transaction_type IS NULL OR TRIM(transaction_type) = '')
FROM transactions
UNION ALL
SELECT 'marketing_spend', COUNT(*),
       NULL,
       SUM(`month` IS NULL OR TRIM(`month`) = ''),
       SUM(country IS NULL OR TRIM(country) = ''),
       SUM(channel IS NULL OR TRIM(channel) = '')
FROM marketing_spend;
-- Interpretation: column labels differ by table. Inspect aliases in SELECT.

-- 05. DUPLICATES: primary-key duplicates (marketing_spend has no documented PK)
SELECT 'users.user_id' AS check_name,
       COUNT(*) - COUNT(DISTINCT user_id) AS duplicate_or_null_excess
FROM users
UNION ALL
SELECT 'subscription_plans.plan_id',
       COUNT(*) - COUNT(DISTINCT plan_id)
FROM subscription_plans
UNION ALL
SELECT 'transactions.transaction_id',
       COUNT(*) - COUNT(DISTINCT transaction_id)
FROM transactions;
-- Null keys are already flagged by query 04.

-- 06. DATE RANGE VALIDATION
SELECT
    'users' AS table_name,
    MIN(signup_date) AS earliest,
    MAX(signup_date) AS latest
FROM users
UNION ALL
SELECT
    'transactions',
    DATE(MIN(`date`)),
    DATE(MAX(`date`))
FROM transactions
UNION ALL
SELECT
    'marketing_spend',
    STR_TO_DATE(CONCAT(MIN(`month`), '-01'), '%Y-%m-%d'),
    STR_TO_DATE(CONCAT(MAX(`month`), '-01'), '%Y-%m-%d')
FROM marketing_spend;

-- 07. TRANSACTION TYPES: volume and monetary totals
SELECT transaction_type,
       COUNT(*) AS transaction_count,
       ROUND(SUM(amount_usd), 2) AS total_amount_usd,
       SUM(amount_usd IS NULL) AS null_amount_count
FROM transactions
GROUP BY transaction_type
ORDER BY transaction_count DESC;

-- 08. DATA CONSISTENCY: transaction amount/type and trial rules
SELECT
    SUM(transaction_type NOT IN
        ('trial_start','first_payment','renewal','upgrade','refund')
        OR transaction_type IS NULL) AS invalid_transaction_type,
    SUM(transaction_type = 'trial_start'
        AND (amount_usd IS NULL OR amount_usd <> 0 OR plan_id IS NULL OR plan_id <> 'P01'))
        AS invalid_trial,
    SUM(transaction_type = 'refund'
        AND (amount_usd IS NULL OR amount_usd >= 0)) AS invalid_refund,
    SUM(transaction_type IN ('first_payment','renewal','upgrade')
        AND (amount_usd IS NULL OR amount_usd <= 0)) AS invalid_positive_payment,
    SUM(transaction_type = 'renewal' AND plan_id = 'P05') AS lifetime_renewals
FROM transactions;

-- 09. DATA CONSISTENCY: plan prices/durations and marketing spend
SELECT 'plan_negative_price' AS check_name,
       COUNT(*) AS problem_rows
FROM subscription_plans
WHERE list_price_usd IS NULL OR list_price_usd <= 0
UNION ALL
SELECT 'plan_duration_invalid', COUNT(*)
FROM subscription_plans
WHERE (plan_id = 'P05' AND duration_days IS NOT NULL)
   OR (plan_id <> 'P05' AND (duration_days IS NULL OR duration_days <= 0))
UNION ALL
SELECT 'negative_or_missing_marketing_spend', COUNT(*)
FROM marketing_spend
WHERE spend_usd IS NULL OR spend_usd < 0;

-- 10. REFERENTIAL INTEGRITY: transactions referencing nonexistent users
SELECT COUNT(*) AS transactions_without_user
FROM transactions t
LEFT JOIN users u ON t.user_id = u.user_id
WHERE t.user_id IS NOT NULL AND u.user_id IS NULL;

-- 11. REFERENTIAL INTEGRITY: transactions referencing nonexistent plans
SELECT COUNT(*) AS transactions_without_plan
FROM transactions t
LEFT JOIN subscription_plans p ON t.plan_id = p.plan_id
WHERE t.plan_id IS NOT NULL AND p.plan_id IS NULL;

-- REVIEW NOTES:
-- Expected 0 for error counts unless the training data intentionally
-- includes anomalies. Do not remove observations without documenting them.
-- Transactions before signup, unusual categories, monthly marketing coverage,
-- and user-level subscription sequences can be examined if these checks
-- reveal an issue or are needed in later analysis.
