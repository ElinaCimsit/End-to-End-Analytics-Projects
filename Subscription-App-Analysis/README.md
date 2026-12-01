
# Subscription App Analysis

### User Conversion, Revenue Growth, Retention & Marketing Efficiency

![SQL](https://img.shields.io/badge/SQL-4479A1?style=flat-square)
![MySQL](https://img.shields.io/badge/MySQL-00758F?style=flat-square)
![Excel](https://img.shields.io/badge/Microsoft_Excel-217346?style=flat-square)
![Tableau](https://img.shields.io/badge/Tableau-E97627?style=flat-square)

**Author:** Elina Cimsit | Data & BI Analyst  
**Analysis period:** February 2024 – August 2025

[View Interactive Tableau Dashboard](https://public.tableau.com/views/SubscriptionAppAnalysis_17955451079130/BusinessOverview)

## 1. Project Overview

An end-to-end business analytics project evaluating the performance of a subscription-based mobile English-learning application across six international markets.

The analysis focuses on customer acquisition, subscription conversion, revenue growth, payment retention, unit economics, marketing efficiency, and subscription monetization.

## 2. Business Objectives

- Identify key revenue and conversion drivers.
- Evaluate subscription funnel performance.
- Analyze customer retention and payment inactivity.
- Compare market-level unit economics.
- Assess marketing channel efficiency.
- Evaluate Black Friday cohort performance.
- Investigate Facebook Ads acquisition cost dynamics.
- Identify opportunities to improve subscription monetization.

## 3. Dataset Overview

| Database Table | Records |
|---|---:|
| Users | 5,000 |
| Subscription Plans | 5 |
| Transactions | 23,020 |
| Marketing Spend | 407 |

**Markets:** United States, United Kingdom, Germany, Brazil, Mexico, and Poland.

**Analysis scope:** 19 months, 6 markets, 7 acquisition channels, and 5 subscription plans.

## 4. Tools & Technologies

| Technology | Application |
|---|---|
| MySQL | Relational database analysis |
| SQL | Data validation, joins, CTEs, window functions, aggregation and KPI development |
| DBeaver | Database management and query execution |
| Microsoft Excel | Data transformation, analytical calculations and quality assurance |
| Tableau | Interactive dashboards, calculated fields, filters and business intelligence |
| GitHub | Project documentation and portfolio management |

## 5. Analytical Workflow

1. Business objectives and analytical scope definition.
2. Database exploration and data quality validation.
3. SQL data extraction and KPI calculation.
4. Excel analysis and cross-source reconciliation.
5. Tableau dashboard development.
6. Business insights and actionable recommendations.
7. Analytical reporting and documentation.

### Project Deliverables

- 8 structured SQL analysis scripts
- 12 Excel worksheets
- 26 successful Excel QA checks
- 5 interactive Tableau dashboards
- 20 analytical visualizations
- 9 KPI cards
- 5-page business analytics report

## 6. Key Performance Indicators

| Metric | Result |
|---|---:|
| Registered Users | 5,000 |
| Trial Users | 3,831 |
| Paying Users | 3,602 |
| Signup-to-Paid Conversion | 72.04% |
| Trial-to-Paid Conversion | 64.00% |
| Direct Paying Users | 1,150 |
| Net Revenue | $343,563.00 |
| Estimated Recurring Revenue | $268,314.37 |
| Direct Marketing Spend | $91,780.00 |
| Observed Revenue per Signup (LTV Proxy) | $68.71 |
| Signup CAC (Direct Spend) | $18.36 |
| Observed LTV/CAC Ratio | 3.74x |
| Renewal Rate | 69.27% |
| Upgrade Rate | 14.85% |
| Monthly Plan Revenue Share | 67.66% |

## 7. Interactive Tableau Dashboards

### Dashboard 01 — Business Overview

![Business Overview](./Tableau/01_Business_Overview.png)

Executive KPIs, monthly revenue dynamics, subscription conversion paths, and revenue contribution by market.

### Dashboard 02 — Retention & Unit Economics

![Retention and Unit Economics](./Tableau/02_Retention_Unit_Economics.png)

Cohort payment retention, observed churn, country-level LTV, CAC, and LTV/CAC ratios.

### Dashboard 03 — Marketing Performance

![Marketing Performance](./Tableau/03_Marketing_Performance.png)

Acquisition volume, conversion, customer acquisition costs, observed LTV, and attributed revenue-to-spend ratios across seven marketing channels.

### Dashboard 04 — Advanced Growth Analysis

![Advanced Growth Analysis](./Tableau/04_Advanced_Growth_Analysis.png)

Black Friday cohort comparison, 90-day observed LTV, M1 and M2 payment retention, and Facebook Ads CAC dynamics.

### Dashboard 05 — Subscription & Monetization Analysis

![Subscription and Monetization](./Tableau/05_Subscription_Monetization.png)

Revenue by subscription plan, renewal and upgrade conversion, and monthly subscription revenue contribution.

## 8. Key Business Findings

### Strong subscription conversion

72.04% of registered users became paying customers. Direct payments accounted for 1,150 users, demonstrating the importance of maintaining both trial-based and direct subscription paths.

### Sustained revenue growth

Monthly net revenue increased from approximately $1.3K in February 2024 to $34.3K in August 2025.

### Significant differences in market efficiency

The United States generated the highest net revenue and observed LTV per signup, while Brazil and Mexico achieved the highest observed LTV/CAC ratios of 7.21x and 5.97x, respectively.

### Marketing efficiency varies across channels

Influencer marketing achieved the highest attributed revenue-to-direct-spend ratio of 6.68x, followed by TikTok Ads at 3.52x. Google Ads generated the largest acquisition volume.

### Black Friday acquisition volume did not translate into higher customer value

The November 2024 cohort recorded 436 registrations, compared with 311 in both October and December.

However, its 90-day observed LTV and M1/M2 payment retention were lower than those of both comparison cohorts.

### Monthly subscriptions dominate monetization

The Monthly plan generated $232,459.64, representing 67.66% of total net revenue.

Among paying users, 69.27% recorded a renewal and 14.85% recorded an upgrade during the observation period.

## 9. Business Recommendations

| Priority | Recommended Action | Success Metrics |
|---|---|---|
| High | Improve trial-to-paid conversion through onboarding and targeted experiments | Trial-to-paid conversion |
| High | Prioritize monthly subscriber retention | Renewal rate, payment retention |
| High | Test incremental marketing investment in efficient channels and markets | CAC, 90-day LTV, revenue-to-spend ratio |
| Medium | Evaluate promotional cohorts beyond acquisition volume | M1/M2 retention, 90-day LTV |
| Medium | Test targeted annual subscription offers | Upgrade conversion, net revenue |
| Medium | Monitor Facebook Ads acquisition cost fluctuations | Signup CAC, paid CAC |

## 10. Data Quality & Methodology

The analytical workbook includes 26 successful quality assurance checks covering cross-source consistency, revenue reconciliation, user counts, payment transactions, and supplementary subscription metrics.

Key methodological considerations:

- Estimated recurring revenue is an allocation-based proxy rather than contractual month-end MRR.
- Observed LTV represents historical net revenue per registered user, not predicted lifetime value.
- Marketing efficiency metrics use direct marketing expenditure and exclude unallocated global overhead.
- Cohort retention measures payment activity rather than confirmed active subscription status.
- Observed churn is based on payment inactivity rather than explicit cancellation events.
- Renewal and upgrade are independent observed events measured against all first-paying users.
- Black Friday analysis compares signup cohorts and does not establish causal promotional impact.

## 11. Project Files

| Resource | Description |
|---|---|
| [SQL Scripts](./SQL/) | Database validation and eight analytical SQL blocks |
| [Excel Analysis](./Excel/Subscription_Analysis.xlsx) | Analytical workbook, calculations and QA checks |
| [Tableau Dashboards](./Tableau/) | Dashboard screenshots |
| [Business Analytics Report](./Report/Subscription_App_Analysis_Report.pdf) | Executive findings, visualizations and business recommendations |
| [Interactive Tableau Workbook](https://public.tableau.com/views/SubscriptionAppAnalysis_17955451079130/BusinessOverview) | Full interactive business intelligence solution |

## About the Author

**Elina Cimsit | Data & BI Analyst**

Business, financial and operational analytics, with a focus on data-driven decision-making, business intelligence and actionable insights.

[Explore My GitHub Portfolio](https://github.com/ElinaCimsit)

