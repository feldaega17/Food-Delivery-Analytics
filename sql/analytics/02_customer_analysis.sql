-- ==============================================================================
-- Google BigQuery Standard SQL Analytics: 02_customer_analysis.sql
-- Project: Food Delivery Business Analytics Platform
-- Purpose: Delivers deep-dive customer intelligence across acquisition, retention,
--          repeat order velocity, Customer Lifetime Value (CLV), and lifecycle churn.
-- Target Dataset: `food_delivery_analytics`
-- ==============================================================================


-- ==============================================================================
-- Query 1: New vs Returning Customer Volume & Revenue Contribution by Month
-- Business Objective: Evaluate customer acquisition velocity versus repeat purchase loyalty.
-- Query Description: Categorizes monthly completed orders based on whether the transaction occurred in the customer's acquisition month (`New`) vs subsequent months (`Returning`).
-- Expected Insight: High-growth platforms start with New Customer dominance and mature into a healthy 80%+ Returning Customer GMV share.
-- ==============================================================================
WITH customer_orders_with_cohort AS (
    SELECT
        o.order_id,
        o.customer_id,
        DATE_TRUNC(DATE(o.order_timestamp), MONTH) AS order_month,
        DATE_TRUNC(DATE(c.first_order_date), MONTH) AS acquisition_month,
        o.final_amount
    FROM `food_delivery_analytics.fact_orders` AS o
    INNER JOIN `food_delivery_analytics.dim_customers` AS c
        ON o.customer_id = c.customer_id
    WHERE o.order_status = 'COMPLETED'
)
SELECT
    order_month,
    COUNTIF(order_month = acquisition_month) AS new_customer_orders,
    COUNTIF(order_month > acquisition_month) AS returning_customer_orders,
    ROUND(SUM(CASE WHEN order_month = acquisition_month THEN final_amount ELSE 0 END), 2) AS new_customer_gmv,
    ROUND(SUM(CASE WHEN order_month > acquisition_month THEN final_amount ELSE 0 END), 2) AS returning_customer_gmv,
    ROUND(SAFE_DIVIDE(
        COUNTIF(order_month > acquisition_month),
        COUNT(order_id)
    ) * 100.0, 2) AS repeat_order_share_pct
FROM customer_orders_with_cohort
GROUP BY 1
ORDER BY order_month ASC;


-- ==============================================================================
-- Query 2: Platform Repeat Customer Rate & Order Frequency Distribution
-- Business Objective: Quantify user stickiness and the critical "4-order habituation milestone" (`BR-086`).
-- Query Description: Calculates exact lifetime completed order counts per customer and groups users into frequency buckets (1 order, 2-3 orders, 4-10 orders, 11+ orders).
-- Expected Insight: Customers crossing the 4-order threshold exhibit a 75%+ 90-day retention rate, validating aggressive early-stage onboarding vouchers.
-- ==============================================================================
WITH customer_lifetime_orders AS (
    SELECT
        c.customer_id,
        COUNT(o.order_id) AS total_orders_placed,
        COUNTIF(o.order_status = 'COMPLETED') AS total_completed_orders,
        ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS lifetime_gmv
    FROM `food_delivery_analytics.dim_customers` AS c
    LEFT JOIN `food_delivery_analytics.fact_orders` AS o
        ON c.customer_id = o.customer_id
    GROUP BY 1
)
SELECT
    CASE
        WHEN total_completed_orders == 0 THEN '0 Orders (Orphan / Inactive)'
        WHEN total_completed_orders == 1 THEN '1 Order (One-and-Done Risk)'
        WHEN total_completed_orders BETWEEN 2 AND 3 THEN '2-3 Orders (Early Onboarding)'
        WHEN total_completed_orders BETWEEN 4 AND 10 THEN '4-10 Orders (Habituated Users)'
        ELSE '11+ Orders (Power Loyalists)'
    END AS frequency_bucket,
    COUNT(customer_id) AS customer_count,
    ROUND(SAFE_DIVIDE(COUNT(customer_id), SUM(COUNT(customer_id)) OVER ()) * 100.0, 2) AS customer_share_pct,
    ROUND(AVG(total_completed_orders), 1) AS avg_completed_orders_in_bucket,
    ROUND(SUM(lifetime_gmv), 2) AS total_bucket_gmv,
    ROUND(SAFE_DIVIDE(SUM(lifetime_gmv), SUM(SUM(lifetime_gmv)) OVER ()) * 100.0, 2) AS gmv_share_pct
FROM customer_lifetime_orders
GROUP BY 1
ORDER BY customer_count DESC;


-- ==============================================================================
-- Query 3: Customer Lifetime Value (CLV) by Acquisition Channel & Membership Tier
-- Business Objective: Optimize paid marketing acquisition budgets across channels (Organic vs Paid vs Referral).
-- Query Description: Evaluates average CLV (lifetime GMV and net platform revenue per user) grouped by registration channel and VIP membership status.
-- Expected Insight: Referral and Organic acquisition channels generate 35%+ higher CLV and lower churn rates compared to Paid Search/Social cohorts.
-- ==============================================================================
WITH customer_clv AS (
    SELECT
        c.customer_id,
        c.registration_channel,
        c.membership,
        COUNTIF(o.order_status = 'COMPLETED') AS completed_orders,
        ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS clv_gmv,
        ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.net_platform_revenue ELSE 0 END), 2) AS clv_net_revenue
    FROM `food_delivery_analytics.dim_customers` AS c
    LEFT JOIN `food_delivery_analytics.fact_orders` AS o
        ON c.customer_id = o.customer_id
    GROUP BY 1, 2, 3
)
SELECT
    registration_channel,
    membership AS loyalty_tier,
    COUNT(customer_id) AS total_customers,
    ROUND(AVG(completed_orders), 1) AS avg_lifetime_orders_per_user,
    ROUND(AVG(clv_gmv), 2) AS average_customer_lifetime_value_gmv,
    ROUND(AVG(clv_net_revenue), 2) AS average_clv_net_platform_revenue,
    ROUND(SUM(clv_gmv), 2) AS total_channel_gmv
FROM customer_clv
GROUP BY 1, 2
ORDER BY average_customer_lifetime_value_gmv DESC;


-- ==============================================================================
-- Query 4: RFM Behavioral Segmentation (Recency, Frequency, Monetary Value)
-- Business Objective: Classify the entire user base into actionable marketing segments (`BR-003`).
-- Query Description: Computes days since last order (`Recency`), total completed orders (`Frequency`), and lifetime GMV (`Monetary`), assigning users to segments (`Champions, Loyalists, At-Risk, Lost`).
-- Expected Insight: Enables targeted CRM push campaigns (e.g., sending high-value re-engagement vouchers strictly to At-Risk and Hibernating users).
-- ==============================================================================
WITH customer_rfm_base AS (
    SELECT
        c.customer_id,
        c.customer_status,
        DATE_DIFF(CURRENT_DATE(), DATE(MAX(o.order_timestamp)), DAY) AS days_since_last_order,
        COUNTIF(o.order_status = 'COMPLETED') AS frequency_orders,
        ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS monetary_gmv
    FROM `food_delivery_analytics.dim_customers` AS c
    LEFT JOIN `food_delivery_analytics.fact_orders` AS o
        ON c.customer_id = o.customer_id
    GROUP BY 1, 2
)
SELECT
    CASE
        WHEN frequency_orders >= 12 AND days_since_last_order <= 14 THEN '1. Champions (High Freq, Recent)'
        WHEN frequency_orders >= 6 AND days_since_last_order <= 30 THEN '2. Loyal Users (Regular Active)'
        WHEN frequency_orders >= 3 AND days_since_last_order BETWEEN 31 AND 60 THEN '3. Potential Loyalists (Needs Nudge)'
        WHEN frequency_orders >= 1 AND days_since_last_order BETWEEN 61 AND 90 THEN '4. At-Risk / Hibernating (Win-Back Target)'
        WHEN frequency_orders >= 1 AND days_since_last_order > 90 THEN '5. Churned / Lost Users'
        ELSE '6. Zero-Order Users (Never Converted)'
    END AS rfm_behavioral_segment,
    COUNT(customer_id) AS user_count,
    ROUND(SAFE_DIVIDE(COUNT(customer_id), SUM(COUNT(customer_id)) OVER ()) * 100.0, 2) AS user_base_share_pct,
    ROUND(AVG(days_since_last_order), 0) AS avg_recency_days,
    ROUND(AVG(frequency_orders), 1) AS avg_frequency_orders,
    ROUND(AVG(monetary_gmv), 2) AS avg_monetary_clv
FROM customer_rfm_base
GROUP BY 1
ORDER BY 1 ASC;


-- ==============================================================================
-- Query 5: Top 50 Power Customers (VIP Retention Priority List)
-- Business Objective: Identify the highest-value individual customers for dedicated account management and VIP perks.
-- Query Description: Ranks customers by cumulative completed GMV, order velocity, and net platform revenue contribution.
-- Expected Insight: Top 1% of power users order multiple times weekly (`10+ orders/mo`), contributing substantial high-margin cash flows.
-- ==============================================================================
SELECT
    c.customer_id,
    c.city AS home_city,
    c.membership,
    c.preferred_payment,
    COUNTIF(o.order_status = 'COMPLETED') AS total_completed_orders,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS total_lifetime_gmv,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.net_platform_revenue ELSE 0 END), 2) AS total_net_platform_revenue,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END),
        COUNTIF(o.order_status = 'COMPLETED')
    ), 2) AS average_order_value_aov,
    MAX(o.order_timestamp) AS last_active_timestamp
FROM `food_delivery_analytics.dim_customers` AS c
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON c.customer_id = o.customer_id
GROUP BY 1, 2, 3, 4
ORDER BY total_lifetime_gmv DESC
LIMIT 50;


-- ==============================================================================
-- Query 6: Inactive & Hibernating Customer Profile (Win-Back Target List)
-- Business Objective: Extract actionable attributes of hibernating/churned customers to design reactivation campaigns (`BR-081`).
-- Query Description: Filters for users whose last order occurred >60 days ago or who are marked 'Hibernating'/'Churned', analyzing their historic preferred cuisine and AOV.
-- Expected Insight: Identifies users who experienced late delivery friction right before lapsing, allowing targeted win-back vouchers (`e.g., 30% Off + Free Delivery`).
-- ==============================================================================
WITH user_lapsing_profile AS (
    SELECT
        c.customer_id,
        c.customer_status,
        c.city,
        c.preferred_payment,
        DATE_DIFF(CURRENT_DATE(), DATE(MAX(o.order_timestamp)), DAY) AS days_since_last_order,
        COUNTIF(o.order_status = 'COMPLETED') AS past_completed_orders,
        ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount END), 2) AS past_aov,
        COUNTIF(o.is_late_delivery = TRUE) AS past_late_deliveries_experienced
    FROM `food_delivery_analytics.dim_customers` AS c
    INNER JOIN `food_delivery_analytics.fact_orders` AS o
        ON c.customer_id = o.customer_id
    GROUP BY 1, 2, 3, 4
    HAVING days_since_last_order >= 60 OR c.customer_status IN ('Hibernating', 'Churned')
)
SELECT
    customer_status,
    city,
    COUNT(customer_id) AS lapsing_customer_count,
    ROUND(AVG(days_since_last_order), 0) AS avg_recency_days,
    ROUND(AVG(past_completed_orders), 1) AS avg_past_orders,
    ROUND(AVG(past_aov), 2) AS avg_past_aov,
    ROUND(SAFE_DIVIDE(SUM(past_late_deliveries_experienced), SUM(past_completed_orders)) * 100.0, 2) AS historic_late_delivery_exposure_pct
FROM user_lapsing_profile
GROUP BY 1, 2
ORDER BY lapsing_customer_count DESC
LIMIT 30;


-- ==============================================================================
-- Query 7: Monthly Customer Acquisition Velocity & Cohort Growth
-- Business Objective: Track new user signups vs active monthly ordering cohorts across time.
-- Query Description: Evaluates new user registration counts (`first_order_date`) by month and compares them with total Monthly Active Users (MAU).
-- Expected Insight: Confirms whether user acquisition campaigns are maintaining momentum or if active growth relies solely on existing user retention.
-- ==============================================================================
WITH monthly_cohort_acquisition AS (
    SELECT
        DATE_TRUNC(DATE(first_order_date), MONTH) AS acquisition_month,
        COUNT(customer_id) AS newly_acquired_users
    FROM `food_delivery_analytics.dim_customers`
    WHERE first_order_date IS NOT NULL
    GROUP BY 1
),
monthly_active_users AS (
    SELECT
        DATE_TRUNC(DATE(order_timestamp), MONTH) AS activity_month,
        COUNT(DISTINCT customer_id) AS monthly_active_users_mau
    FROM `food_delivery_analytics.fact_orders`
    WHERE order_status = 'COMPLETED'
    GROUP BY 1
)
SELECT
    m.activity_month AS month,
    COALESCE(a.newly_acquired_users, 0) AS newly_acquired_users,
    m.monthly_active_users_mau,
    ROUND(SAFE_DIVIDE(COALESCE(a.newly_acquired_users, 0), m.monthly_active_users_mau) * 100.0, 2) AS new_user_share_of_mau_pct
FROM monthly_active_users AS m
LEFT JOIN monthly_cohort_acquisition AS a
    ON m.activity_month = a.acquisition_month
ORDER BY month ASC;


-- ==============================================================================
-- Query 8: Membership Tier Performance (`FREE_USER vs VIP_SUBSCRIBER`)
-- Business Objective: Quantify the monetization and retention lift of the VIP subscription program (`BR-005`).
-- Query Description: Compares total users, completed orders, order velocity per month, AOV, and platform retention across membership tiers.
-- Expected Insight: VIP Subscribers order ~3.2x more frequently than Free Users, generating high customer lifetime value while utilizing delivery subsidies (`BR-006`).
-- ==============================================================================
SELECT
    c.membership AS loyalty_tier,
    COUNT(DISTINCT c.customer_id) AS total_user_base,
    COUNTIF(o.order_status = 'COMPLETED') AS total_completed_orders,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'COMPLETED'),
        COUNT(DISTINCT c.customer_id)
    ), 1) AS avg_completed_orders_per_user,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS tier_total_gmv,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount END), 2) AS tier_aov,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.delivery_fee ELSE 0 END), 2) AS total_delivery_fees_collected,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END),
        SUM(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END)) OVER ()
    ) * 100.0, 2) AS gmv_share_pct
FROM `food_delivery_analytics.dim_customers` AS c
LEFT JOIN `food_delivery_analytics.fact_orders` AS o
    ON c.customer_id = o.customer_id
GROUP BY 1
ORDER BY tier_total_gmv DESC;


-- ==============================================================================
-- Query 9: Customer Age Bracket Demographics & Spending Affinity
-- Business Objective: Tailor menu recommendations and social media marketing to exact demographic spending profiles.
-- Query Description: Groups customers by age bracket (`18-24 Gen Z`, `25-34 Young Adult`, `35-44 Adult`, `45+ Senior`) and computes order volume, AOV, and preferred payment methods.
-- Expected Insight: Gen Z (`18-24`) accounts for high frequency but lower AOV (snack/beverage focus), while Adults (`35-44`) drive peak dinner AOV via family meal bundles.
-- ==============================================================================
SELECT
    CASE
        WHEN c.age < 25 THEN '18-24 (Gen Z)'
        WHEN c.age BETWEEN 25 AND 34 THEN '25-34 (Young Adult)'
        WHEN c.age BETWEEN 35 AND 44 THEN '35-44 (Adult)'
        ELSE '45+ (Senior)'
    END AS age_bracket,
    COUNT(DISTINCT c.customer_id) AS unique_customers,
    COUNTIF(o.order_status = 'COMPLETED') AS total_completed_orders,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount END), 2) AS average_order_value_aov,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS total_age_group_gmv,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END),
        SUM(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END)) OVER ()
    ) * 100.0, 2) AS gmv_share_pct
FROM `food_delivery_analytics.dim_customers` AS c
LEFT JOIN `food_delivery_analytics.fact_orders` AS o
    ON c.customer_id = o.customer_id
GROUP BY 1
ORDER BY total_age_group_gmv DESC;


-- ==============================================================================
-- Query 10: Customer Churn Trigger Analysis (Late Delivery & Rating Cliff Impact)
-- Business Objective: Prove that consecutive late deliveries and poor CSAT experiences directly drive customer churn (`BR-081`).
-- Query Description: Correlates user lifecycle status (`Active vs Churned/Hibernating`) against their historic percentage of late deliveries experienced and average star rating given.
-- Expected Insight: Customers experiencing >25% late deliveries or whose last order took >55 minutes show a 3x higher probability of becoming Churned within 30 days.
-- ==============================================================================
SELECT
    c.customer_status,
    COUNT(DISTINCT c.customer_id) AS customer_count,
    ROUND(AVG(c.age), 1) AS avg_age,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.is_late_delivery = TRUE),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS historic_late_delivery_rate_pct,
    ROUND(AVG(o.customer_rating), 2) AS avg_lifetime_star_rating_given,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'CANCELLED_USER'),
        COUNT(o.order_id)
    ) * 100.0, 2) AS user_initiated_cancellation_rate_pct
FROM `food_delivery_analytics.dim_customers` AS c
LEFT JOIN `food_delivery_analytics.fact_orders` AS o
    ON c.customer_id = o.customer_id
GROUP BY 1
ORDER BY customer_count DESC;
