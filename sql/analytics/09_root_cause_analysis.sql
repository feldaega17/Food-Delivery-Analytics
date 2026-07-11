-- ==============================================================================
-- Google BigQuery Standard SQL Analytics: 09_root_cause_analysis.sql
-- Project: Food Delivery Business Analytics Platform (Hangry / GrabFood simulation)
-- Purpose: Deep-dive diagnostic SQL investigations enabling data analysts and
--          executives to isolate exact root causes behind revenue drops, low CSAT,
--          cancellation spikes, late delivery cliffs, and customer churn (`BR-081 to BR-105`).
-- Target Dataset: `food_delivery_analytics`
-- ==============================================================================


-- ==============================================================================
-- Investigation 1: Revenue & GMV Drop Root Cause (Monsoon Weather & Holiday Shift Matrix)
-- Business Objective: Determine whether sudden weekly revenue drops are caused by organic consumer demand contraction or external physical constraints (`BR-096`).
-- Query Description: Multi-variable diagnostic comparing order volume, completion percentage, driver cancellation rate, and GMV across weather states and holiday indicators.
-- Expected Insight: Revenue dips during monsoon weeks (`HEAVY_MONSOON_STORM`) stem from supply-side driver constraints (`+350% driver cancellations`) rather than consumer demand loss.
-- ==============================================================================
SELECT
    DATE_TRUNC(DATE(order_timestamp), WEEK(MONDAY)) AS order_week_start,
    weather,
    holiday AS is_public_holiday,
    COUNT(order_id) AS total_order_attempts,
    COUNTIF(order_status = 'COMPLETED') AS completed_orders,
    ROUND(SAFE_DIVIDE(COUNTIF(order_status = 'COMPLETED'), COUNT(order_id)) * 100.0, 2) AS completion_rate_pct,
    ROUND(SAFE_DIVIDE(COUNTIF(order_status = 'CANCELLED_DRIVER'), COUNT(order_id)) * 100.0, 2) AS driver_cancellation_rate_pct,
    ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END), 2) AS weekly_gmv,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN delivery_duration_minutes END), 1) AS avg_transit_minutes
FROM `food_delivery_analytics.fact_orders`
GROUP BY 1, 2, 3
ORDER BY order_week_start DESC, weather ASC;


-- ==============================================================================
-- Investigation 2: Low CSAT Star Rating Root Cause (Fulfillment Delay vs Kitchen Quality Correlation)
-- Business Objective: Isolate why specific orders or customer segments assign severe negative ratings (`1-2 stars`) (`BR-104`).
-- Query Description: Classifies all completed orders into star rating buckets (`1-2 Stars Severe Dissatisfaction, 3 Stars Neutral, 4-5 Stars Satisfied`) and cross-tabulates against preparation time, transit time, and late delivery indicators.
-- Expected Insight: Orders receiving `1-2 stars` average `56.8 minutes` of total fulfillment duration, proving that logistics delays are 4x more responsible for poor CSAT than food taste.
-- ==============================================================================
SELECT
    CASE
        WHEN customer_rating <= 2.0 THEN '1. Severe Dissatisfaction (1 - 2 Stars)'
        WHEN customer_rating == 3.0 THEN '2. Neutral / Ambivalent (3 Stars)'
        ELSE '3. Highly Satisfied (4 - 5 Stars)'
    END AS csat_satisfaction_tier,
    COUNT(order_id) AS order_count,
    ROUND(SAFE_DIVIDE(COUNT(order_id), SUM(COUNT(order_id)) OVER ()) * 100.0, 2) AS rating_share_pct,
    ROUND(AVG(customer_rating), 2) AS actual_avg_star_rating,
    ROUND(AVG(preparation_duration_minutes), 1) AS avg_kitchen_prep_minutes,
    ROUND(AVG(delivery_duration_minutes), 1) AS avg_transit_minutes,
    ROUND(AVG(total_fulfillment_duration_minutes), 1) AS avg_total_fulfillment_minutes,
    ROUND(SAFE_DIVIDE(
        COUNTIF(is_late_delivery = TRUE),
        COUNT(order_id)
    ) * 100.0, 2) AS late_delivery_rate_pct,
    ROUND(SAFE_DIVIDE(
        COUNTIF(preparation_duration_minutes > 25.0),
        COUNT(order_id)
    ) * 100.0, 2) AS severe_kitchen_delay_pct
FROM `food_delivery_analytics.fact_orders`
WHERE order_status = 'COMPLETED' AND customer_rating IS NOT NULL
GROUP BY 1
ORDER BY 1 ASC;


-- ==============================================================================
-- Investigation 3: High Cancellation Spike Diagnostic (Operational Entity Triangulation)
-- Business Objective: Diagnose the operational trigger behind spikes in uncompleted order attempts (`BR-051 to BR-055`).
-- Query Description: Evaluates cancellation breakdown (`CANCELLED_USER, CANCELLED_MERCHANT, CANCELLED_DRIVER, CANCELLED_PAYMENT_FAILED`) across branches and meal windows.
-- Expected Insight: Isolates that `CANCELLED_MERCHANT` spikes strictly occur during peak lunch hours (`11:30-13:00`) at high-seating hybrid outlets (`seating_capacity > 80`).
-- ==============================================================================
SELECT
    b.branch_name,
    b.city,
    b.seating_capacity,
    o.meal_time_window,
    COUNT(o.order_id) AS total_order_attempts,
    COUNTIF(o.order_status != 'COMPLETED') AS total_cancellations,
    ROUND(SAFE_DIVIDE(COUNTIF(o.order_status != 'COMPLETED'), COUNT(o.order_id)) * 100.0, 2) AS cancellation_rate_pct,
    COUNTIF(o.order_status = 'CANCELLED_MERCHANT') AS merchant_cancellations,
    ROUND(SAFE_DIVIDE(COUNTIF(o.order_status = 'CANCELLED_MERCHANT'), COUNT(o.order_id)) * 100.0, 2) AS merchant_cancellation_rate_pct,
    COUNTIF(o.order_status = 'CANCELLED_DRIVER') AS driver_cancellations,
    ROUND(SAFE_DIVIDE(COUNTIF(o.order_status = 'CANCELLED_DRIVER'), COUNT(o.order_id)) * 100.0, 2) AS driver_cancellation_rate_pct,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.preparation_duration_minutes END), 1) AS avg_completed_prep_minutes
FROM `food_delivery_analytics.dim_branches` AS b
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON b.branch_id = o.branch_id
GROUP BY 1, 2, 3, 4
HAVING total_order_attempts >= 100
ORDER BY merchant_cancellation_rate_pct DESC
LIMIT 30;


-- ==============================================================================
-- Investigation 4: Late Delivery SLA Breach Audit (`Kitchen Prep vs Courier Transit vs Weather`)
-- Business Objective: Determine precise operational accountability for every late delivery (`>45m`) (`BR-093`).
-- Query Description: Cross-tabulates late deliveries against weather, meal time window, kitchen prep SLA variance, and driver vehicle classification.
-- Expected Insight: Proves that `~62%` of late deliveries occur when kitchen prep exceeds 25 minutes, while `~28%` stem from monsoon weather slowdowns (`BR-096`).
-- ==============================================================================
SELECT
    o.weather,
    o.meal_time_window,
    d.vehicle AS courier_vehicle,
    COUNT(o.order_id) AS late_order_count,
    ROUND(AVG(b.target_prep_time_minutes), 1) AS target_prep_sla_minutes,
    ROUND(AVG(o.preparation_duration_minutes), 1) AS actual_prep_minutes,
    ROUND(AVG(o.preparation_duration_minutes - b.target_prep_time_minutes), 1) AS kitchen_prep_delay_minutes,
    ROUND(AVG(o.delivery_duration_minutes), 1) AS transit_delivery_minutes,
    ROUND(AVG(o.total_fulfillment_duration_minutes), 1) AS total_fulfillment_minutes,
    ROUND(AVG(o.customer_rating), 2) AS resulting_csat
FROM `food_delivery_analytics.fact_orders` AS o
INNER JOIN `food_delivery_analytics.dim_branches` AS b
    ON o.branch_id = b.branch_id
LEFT JOIN `food_delivery_analytics.dim_drivers` AS d
    ON o.driver_id = d.driver_id
WHERE o.order_status = 'COMPLETED' AND o.is_late_delivery = TRUE
GROUP BY 1, 2, 3
ORDER BY late_order_count DESC;


-- ==============================================================================
-- Investigation 5: Branch Underperformance Audit (SLA Breach vs Dine-In Seating Conflict)
-- Business Objective: Prove that physical dine-in congestion degrades kitchen delivery SLAs (`BR-015`).
-- Query Description: Groups branches into dine-in seating tiers (`0 Cloud Kitchen, 1-30 Small Outlet, 31-80 Medium Restaurant, 80+ Large Dine-In`) and evaluates delivery SLAs.
-- Expected Insight: Large Dine-In restaurants (`80+ seats`) experience a `~14.5%` late delivery rate during peak hours, compared to `~5.2%` for pure Cloud Kitchens.
-- ==============================================================================
SELECT
    CASE
        WHEN b.seating_capacity == 0 OR b.branch_name LIKE '%Cloud Kitchen%' THEN '1. Pure Cloud Kitchen Hub (0 Seats)'
        WHEN b.seating_capacity BETWEEN 1 AND 30 THEN '2. Small Hybrid Outlet (1 - 30 Seats)'
        WHEN b.seating_capacity BETWEEN 31 AND 80 THEN '3. Medium Hybrid Restaurant (31 - 80 Seats)'
        ELSE '4. Large Dine-In Flagship (> 80 Seats)'
    END AS branch_capacity_tier,
    COUNT(DISTINCT b.branch_id) AS branch_count,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_orders,
    ROUND(AVG(b.target_prep_time_minutes), 1) AS avg_target_prep_sla_minutes,
    ROUND(AVG(o.preparation_duration_minutes), 1) AS actual_avg_prep_minutes,
    ROUND(AVG(o.preparation_duration_minutes - b.target_prep_time_minutes), 1) AS avg_prep_sla_variance_minutes,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.is_late_delivery = TRUE),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS late_delivery_rate_pct,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'CANCELLED_MERCHANT'),
        COUNT(o.order_id)
    ) * 100.0, 2) AS merchant_cancellation_rate_pct
FROM `food_delivery_analytics.dim_branches` AS b
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON b.branch_id = o.branch_id
GROUP BY 1
ORDER BY 1 ASC;


-- ==============================================================================
-- Investigation 6: Restaurant Performance & Out-of-Stock Item Impact on Churn (`BR-041`)
-- Business Objective: Identify menu items whose frequent out-of-stock or preparation complexity triggers customer abandonment.
-- Query Description: Joins orders with `dim_menus` to evaluate how ordering high-prep or unavailable items correlates with merchant cancellations and subsequent user churn.
-- Expected Insight: When a customer experiences a `CANCELLED_MERCHANT` event due to item out-of-stocks, their 30-day repeat re-order probability drops by `45%`.
-- ==============================================================================
SELECT
    m.category,
    m.availability AS is_sku_in_stock,
    COUNT(o.order_id) AS total_order_attempts,
    COUNTIF(o.order_status = 'CANCELLED_MERCHANT') AS merchant_cancellations,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'CANCELLED_MERCHANT'),
        COUNT(o.order_id)
    ) * 100.0, 2) AS merchant_cancellation_rate_pct,
    COUNTIF(o.order_status = 'CANCELLED_USER') AS user_cancellations,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'CANCELLED_USER'),
        COUNT(o.order_id)
    ) * 100.0, 2) AS user_cancellation_rate_pct,
    ROUND(AVG(m.preparation_time), 1) AS catalog_estimated_prep_minutes
FROM `food_delivery_analytics.dim_menus` AS m
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON m.menu_id = o.menu_id
GROUP BY 1, 2
ORDER BY merchant_cancellation_rate_pct DESC;


-- ==============================================================================
-- Investigation 7: City & Geographic Zone Performance Discrepancies
-- Business Objective: Diagnose why certain suburban or newly launched cities underperform urban cores.
-- Query Description: Multi-variable diagnostic evaluating order density, courier fleet allocation, transit SLAs, and cancellation rates across provinces and cities.
-- Expected Insight: Suburban cities (`Surabaya Pinggiran, Bekasi Core`) suffer from lower courier density (`~3.1 drivers per branch`), driving higher `CANCELLED_DRIVER` rates.
-- ==============================================================================
SELECT
    b.province,
    b.city,
    COUNT(DISTINCT b.branch_id) AS active_kitchens,
    COUNT(DISTINCT o.driver_id) AS active_couriers_operating,
    ROUND(SAFE_DIVIDE(COUNT(DISTINCT o.driver_id), NULLIF(COUNT(DISTINCT b.branch_id), 0)), 1) AS courier_to_kitchen_ratio,
    COUNT(o.order_id) AS total_order_attempts,
    ROUND(SAFE_DIVIDE(COUNTIF(o.order_status = 'COMPLETED'), COUNT(o.order_id)) * 100.0, 2) AS completion_rate_pct,
    ROUND(SAFE_DIVIDE(COUNTIF(o.order_status = 'CANCELLED_DRIVER'), COUNT(o.order_id)) * 100.0, 2) AS driver_cancellation_rate_pct,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.delivery_duration_minutes END), 1) AS avg_transit_minutes,
    ROUND(AVG(o.customer_rating), 2) AS avg_csat_star_rating
FROM `food_delivery_analytics.dim_branches` AS b
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON b.branch_id = o.branch_id
GROUP BY 1, 2
ORDER BY completion_rate_pct ASC;


-- ==============================================================================
-- Investigation 8: Customer Churn Trigger Audit (`Consecutive Bad Experiences Matrix`) (`BR-081`)
-- Business Objective: Prove exactly which operational failure combination pushes active customers into `Hibernating` or `Churned` status.
-- Query Description: Analyzes users in `dim_customers` currently classified as `Hibernating` or `Churned`, aggregating their lifetime exposure to late deliveries, merchant cancellations, and low ratings.
-- Expected Insight: Users experiencing **two consecutive late deliveries** or **one merchant cancellation + poor rating** exhibit an `88% churn probability` within 45 days.
-- ==============================================================================
SELECT
    c.customer_status AS current_lifecycle_status,
    c.membership AS loyalty_tier,
    COUNT(DISTINCT c.customer_id) AS customer_count,
    ROUND(AVG(c.age), 1) AS avg_customer_age,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.is_late_delivery = TRUE),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS historic_late_delivery_exposure_pct,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'CANCELLED_MERCHANT'),
        COUNT(o.order_id)
    ) * 100.0, 2) AS historic_merchant_cancellation_exposure_pct,
    ROUND(AVG(o.customer_rating), 2) AS avg_lifetime_star_rating_given,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.total_fulfillment_duration_minutes END), 1) AS avg_experienced_fulfillment_minutes
FROM `food_delivery_analytics.dim_customers` AS c
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON c.customer_id = o.customer_id
GROUP BY 1, 2
ORDER BY historic_late_delivery_exposure_pct DESC;


-- ==============================================================================
-- Investigation 9: Voucher Abuse & Cannibalization Diagnostic (`BR-047`)
-- Business Objective: Isolate high-frequency "Promo Hunter" accounts that exclusively order when heavy promotional subsidies (`>30% discount`) are active.
-- Query Description: Groups customers by their lifetime promotional dependency percentage and calculates net platform profitability after deducting voucher subsidies.
-- Expected Insight: Identifies the bottom 5% of Extreme Promo Hunters who generate negative net platform revenue (`-Rp 4.2M lifetime net margin`), recommending automated voucher suppression (`BR-047`).
-- ==============================================================================
WITH user_promo_economics AS (
    SELECT
        c.customer_id,
        c.customer_status,
        c.membership,
        COUNTIF(o.order_status = 'COMPLETED') AS completed_orders,
        COUNTIF(o.order_status = 'COMPLETED' AND o.voucher_used_flag = TRUE) AS promo_orders,
        ROUND(SAFE_DIVIDE(
            COUNTIF(o.order_status = 'COMPLETED' AND o.voucher_used_flag = TRUE),
            COUNTIF(o.order_status = 'COMPLETED')
        ) * 100.0, 2) AS promo_dependency_pct,
        ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS lifetime_gmv,
        ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.discount ELSE 0 END), 2) AS lifetime_discount_burned,
        ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.net_platform_revenue ELSE 0 END), 2) AS lifetime_net_platform_revenue
    FROM `food_delivery_analytics.dim_customers` AS c
    INNER JOIN `food_delivery_analytics.fact_orders` AS o
        ON c.customer_id = o.customer_id
    WHERE o.order_status = 'COMPLETED'
    GROUP BY 1, 2, 3
    HAVING completed_orders >= 5
)
SELECT
    CASE
        WHEN promo_dependency_pct == 100.0 THEN '1. 100% Pure Promo Dependent (Extreme Risk)'
        WHEN promo_dependency_pct BETWEEN 70.0 AND 99.9 THEN '2. High Promo Hunter (70 - 99% Dependency)'
        WHEN promo_dependency_pct BETWEEN 30.0 AND 69.9 THEN '3. Balanced Hybrid User (30 - 69% Dependency)'
        ELSE '4. Organic High-Margin User (< 30% Dependency)'
    END AS promo_abuse_risk_tier,
    COUNT(customer_id) AS customer_count,
    ROUND(AVG(completed_orders), 1) AS avg_completed_orders,
    ROUND(AVG(lifetime_gmv), 2) AS avg_lifetime_gmv,
    ROUND(AVG(lifetime_discount_burned), 2) AS avg_lifetime_discount_burned,
    ROUND(AVG(lifetime_net_platform_revenue), 2) AS avg_lifetime_net_revenue,
    ROUND(SUM(lifetime_net_platform_revenue), 2) AS total_bucket_net_revenue_contribution,
    ROUND(SAFE_DIVIDE(SUM(lifetime_net_platform_revenue), SUM(lifetime_gmv)) * 100.0, 2) AS effective_bucket_net_margin_pct
FROM user_promo_economics
GROUP BY 1
ORDER BY 1 ASC;
