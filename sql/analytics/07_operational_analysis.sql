-- ==============================================================================
-- Google BigQuery Standard SQL Analytics: 07_operational_analysis.sql
-- Project: Food Delivery Business Analytics Platform
-- Purpose: Investigates operational bottlenecks, cancellation breakdown by status,
--          kitchen overload breaches, driver utilization, and SLA failures (`BR-051 to BR-055`).
-- Target Dataset: `food_delivery_analytics`
-- ==============================================================================


-- ==============================================================================
-- Query 1: Master Cancellation Breakdown by Responsible Entity (`BR-051 to BR-055`)
-- Business Objective: Pinpoint which operational entity is primarily driving failed order transactions.
-- Query Description: Summarizes total order attempts, completion volume, and exact cancellation counts/rates broken down across `CANCELLED_USER, CANCELLED_MERCHANT, CANCELLED_DRIVER, CANCELLED_PAYMENT_FAILED`.
-- Expected Insight: User cancellations (`~4.8%`) and Merchant cancellations (`~2.5%`) account for the majority of uncompleted orders, highlighting kitchen out-of-stocks and long prep delays.
-- ==============================================================================
SELECT
    COUNT(order_id) AS total_order_attempts,
    COUNTIF(order_status = 'COMPLETED') AS completed_orders,
    COUNTIF(order_status != 'COMPLETED') AS total_cancelled_orders,
    ROUND(SAFE_DIVIDE(COUNTIF(order_status != 'COMPLETED'), COUNT(order_id)) * 100.0, 2) AS overall_cancellation_rate_pct,
    COUNTIF(order_status = 'CANCELLED_USER') AS user_cancelled_count,
    ROUND(SAFE_DIVIDE(COUNTIF(order_status = 'CANCELLED_USER'), COUNT(order_id)) * 100.0, 2) AS user_cancellation_rate_pct,
    COUNTIF(order_status = 'CANCELLED_MERCHANT') AS merchant_cancelled_count,
    ROUND(SAFE_DIVIDE(COUNTIF(order_status = 'CANCELLED_MERCHANT'), COUNT(order_id)) * 100.0, 2) AS merchant_cancellation_rate_pct,
    COUNTIF(order_status = 'CANCELLED_DRIVER') AS driver_cancelled_count,
    ROUND(SAFE_DIVIDE(COUNTIF(order_status = 'CANCELLED_DRIVER'), COUNT(order_id)) * 100.0, 2) AS driver_cancellation_rate_pct,
    COUNTIF(order_status = 'CANCELLED_PAYMENT_FAILED') AS payment_failed_count,
    ROUND(SAFE_DIVIDE(COUNTIF(order_status = 'CANCELLED_PAYMENT_FAILED'), COUNT(order_id)) * 100.0, 2) AS payment_failure_rate_pct
FROM `food_delivery_analytics.fact_orders`;


-- ==============================================================================
-- Query 2: Operational Bottlenecks by Hour of Day & Weather Overlay (`BR-094`)
-- Business Objective: Map the diurnal friction curve where kitchen capacity and driver supply break down simultaneously.
-- Query Description: Aggregates order attempts, average prep duration, average transit duration, and cancellation rate by hour of day (`order_hour`) and weather state (`weather`).
-- Expected Insight: Dinner rush (`18:00-20:00`) during heavy monsoon storms represents the highest risk operational bottleneck, with cancellation rates exceeding `~14%`.
-- ==============================================================================
SELECT
    order_hour,
    weather,
    COUNT(order_id) AS total_order_attempts,
    COUNTIF(order_status != 'COMPLETED') AS cancelled_orders,
    ROUND(SAFE_DIVIDE(COUNTIF(order_status != 'COMPLETED'), COUNT(order_id)) * 100.0, 2) AS cancellation_rate_pct,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN preparation_duration_minutes END), 1) AS avg_prep_minutes,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN delivery_duration_minutes END), 1) AS avg_transit_minutes,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN total_fulfillment_duration_minutes END), 1) AS avg_total_fulfillment_minutes
FROM `food_delivery_analytics.fact_orders`
GROUP BY 1, 2
ORDER BY cancellation_rate_pct DESC;


-- ==============================================================================
-- Query 3: Restaurant Kitchen Capacity Overload & Order Rejection Analysis (`BR-052`)
-- Business Objective: Audit physical kitchen branches where dine-in vs delivery load causes severe merchant order cancellations (`BR-052`).
-- Query Description: Joins orders with `dim_branches` to calculate merchant cancellation rates alongside average kitchen preparation delay beyond target SLAs.
-- Expected Insight: Hybrid Dine-in & Delivery outlets with seating capacity > 50 experience a 2.3x higher merchant cancellation rate during peak dinner hours than pure Cloud Kitchens.
-- ==============================================================================
SELECT
    b.branch_id,
    b.branch_name,
    b.city,
    b.seating_capacity,
    CASE
        WHEN b.seating_capacity == 0 OR b.branch_name LIKE '%Cloud Kitchen%' THEN 'Cloud Kitchen Hub'
        ELSE 'Hybrid Dine-In Kitchen'
    END AS kitchen_operating_format,
    COUNT(o.order_id) AS total_order_attempts,
    COUNTIF(o.order_status = 'CANCELLED_MERCHANT') AS merchant_cancellations,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'CANCELLED_MERCHANT'),
        COUNT(o.order_id)
    ) * 100.0, 2) AS merchant_cancellation_rate_pct,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN (o.preparation_duration_minutes - b.target_prep_time_minutes) END), 1) AS avg_prep_sla_delay_minutes
FROM `food_delivery_analytics.dim_branches` AS b
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON b.branch_id = o.branch_id
GROUP BY 1, 2, 3, 4, 5
HAVING total_order_attempts >= 100
ORDER BY merchant_cancellation_rate_pct DESC
LIMIT 30;


-- ==============================================================================
-- Query 4: Driver Utilization & Courier Fleet Dispatch Efficiency across Cities (`BR-035`)
-- Business Objective: Measure fleet workload distribution across urban operating zones.
-- Query Description: Computes active driver counts, average daily trips per courier, average transit time, and driver cancellation rate per operating city (`dim_drivers.city`).
-- Expected Insight: High-density cores (`Jakarta Core, Surabaya Core`) achieve peak courier utilization (`~12.4 trips/day per active driver`) with low idle time.
-- ==============================================================================
SELECT
    d.city AS assigned_operating_zone,
    COUNT(DISTINCT d.driver_id) AS total_courier_fleet,
    COUNTIF(d.status = 'Active') AS active_couriers,
    COUNTIF(o.order_status = 'COMPLETED') AS total_completed_trips,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'COMPLETED'),
        COUNT(DISTINCT d.driver_id)
    ), 1) AS lifetime_avg_trips_per_driver,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.delivery_duration_minutes END), 1) AS avg_transit_duration_minutes,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'CANCELLED_DRIVER'),
        COUNT(o.order_id)
    ) * 100.0, 2) AS zone_driver_cancellation_rate_pct
FROM `food_delivery_analytics.dim_drivers` AS d
LEFT JOIN `food_delivery_analytics.fact_orders` AS o
    ON d.driver_id = o.driver_id
GROUP BY 1
ORDER BY total_completed_trips DESC;


-- ==============================================================================
-- Query 5: Kitchen SLA Target Adherence vs Actual Throughput Variance (`BR-091`)
-- Business Objective: Audit whether physical branches accurately estimate their target preparation SLAs (`target_prep_time_minutes`).
-- Query Description: Ranks all 350 branches by the percentage of completed orders that met their exact kitchen SLA (`preparation_duration_minutes <= target_prep_time_minutes`).
-- Expected Insight: Cloud Kitchens meet their target kitchen SLAs 88%+ of the time, while high-volume hybrid outlets struggle with lunchtime kitchen congestion (`~64% adherence`).
-- ==============================================================================
SELECT
    b.branch_id,
    b.branch_name,
    b.city,
    b.target_prep_time_minutes AS target_prep_sla_minutes,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_orders,
    ROUND(AVG(o.preparation_duration_minutes), 1) AS actual_avg_prep_minutes,
    COUNTIF(o.order_status = 'COMPLETED' AND o.preparation_duration_minutes <= b.target_prep_time_minutes) AS orders_meeting_kitchen_sla,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'COMPLETED' AND o.preparation_duration_minutes <= b.target_prep_time_minutes),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS kitchen_sla_adherence_rate_pct
FROM `food_delivery_analytics.dim_branches` AS b
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON b.branch_id = o.branch_id
GROUP BY 1, 2, 3, 4
HAVING completed_orders >= 50
ORDER BY kitchen_sla_adherence_rate_pct ASC
LIMIT 30;


-- ==============================================================================
-- Query 6: Out-of-Stock Menu SKUs & Merchant Cancellation Trigger Analysis (`BR-041 / BR-052`)
-- Business Objective: Quantify the operational friction caused by out-of-stock menu items (`dim_menus.availability = FALSE`).
-- Query Description: Joins orders with `dim_menus` to evaluate how ordering currently unavailable or high-prep items impacts merchant cancellations.
-- Expected Insight: Menu items requiring > 25m preparation time (`e.g., roasted whole ducks or custom platters`) trigger 3x more merchant cancellations due to peak kitchen overload.
-- ==============================================================================
SELECT
    m.category AS culinary_category,
    m.availability AS is_catalog_available,
    CASE
        WHEN m.preparation_time > 20 THEN '1. High Prep Complexity (> 20m)'
        WHEN m.preparation_time BETWEEN 12 AND 20 THEN '2. Standard Prep Complexity (12 - 20m)'
        ELSE '3. Fast Prep / Assembly (< 12m)'
    END AS sku_prep_complexity_tier,
    COUNT(o.order_id) AS total_order_attempts,
    COUNTIF(o.order_status = 'CANCELLED_MERCHANT') AS merchant_cancellations,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'CANCELLED_MERCHANT'),
        COUNT(o.order_id)
    ) * 100.0, 2) AS merchant_cancellation_rate_pct,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.preparation_duration_minutes END), 1) AS actual_avg_prep_minutes
FROM `food_delivery_analytics.dim_menus` AS m
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON m.menu_id = o.menu_id
GROUP BY 1, 2, 3
ORDER BY merchant_cancellation_rate_pct DESC;


-- ==============================================================================
-- Query 7: User-Initiated Cancellation Root Cause Correlation (`CANCELLED_USER`)
-- Business Objective: Determine why customers abandon orders shortly after placing them at the POS (`BR-051`).
-- Query Description: Evaluates user cancellations across meal time windows, basket sizes (`order_value_category`), and payment gateway methods (`payment_method`).
-- Expected Insight: Cash on Delivery (`COD`) and budget baskets (`< Rp 45k`) exhibit the highest user cancellation rates due to low financial commitment and buyer remorse (`BR-051`).
-- ==============================================================================
SELECT
    order_value_category AS basket_tier,
    payment_method,
    meal_time_window,
    COUNT(order_id) AS total_order_attempts,
    COUNTIF(order_status = 'CANCELLED_USER') AS user_cancellations,
    ROUND(SAFE_DIVIDE(
        COUNTIF(order_status = 'CANCELLED_USER'),
        COUNT(order_id)
    ) * 100.0, 2) AS user_cancellation_rate_pct
FROM `food_delivery_analytics.fact_orders`
GROUP BY 1, 2, 3
HAVING total_order_attempts >= 500
ORDER BY user_cancellation_rate_pct DESC
LIMIT 25;


-- ==============================================================================
-- Query 8: Driver Rejection / Cancellation Audit (`CANCELLED_DRIVER`) vs Trip Distance & Weather
-- Business Objective: Audit why drivers reject pickup assignments or cancel active deliveries (`BR-053`).
-- Query Description: Evaluates driver cancellations across weather conditions (`weather`) and kitchen preparation delay severity.
-- Expected Insight: Driver cancellations spike to over `~8.2%` when kitchen preparation exceeds 25 minutes during rainy weather, as couriers refuse to wait uncompensated at restaurants.
-- ==============================================================================
SELECT
    o.weather,
    CASE
        WHEN o.preparation_duration_minutes > 25.0 THEN '1. Severe Kitchen Prep Delay (> 25m)'
        WHEN o.preparation_duration_minutes BETWEEN 16.0 AND 25.0 THEN '2. Moderate Prep Delay (16 - 25m)'
        ELSE '3. Fast / On-Time Kitchen Prep (<= 15m)'
    END AS kitchen_wait_time_tier,
    COUNT(o.order_id) AS total_order_attempts,
    COUNTIF(o.order_status = 'CANCELLED_DRIVER') AS driver_cancellations,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'CANCELLED_DRIVER'),
        COUNT(o.order_id)
    ) * 100.0, 2) AS driver_cancellation_rate_pct,
    ROUND(AVG(o.delivery_duration_minutes), 1) AS resulting_transit_minutes
FROM `food_delivery_analytics.fact_orders` AS o
WHERE o.order_status IN ('COMPLETED', 'CANCELLED_DRIVER')
GROUP BY 1, 2
ORDER BY driver_cancellation_rate_pct DESC;


-- ==============================================================================
-- Query 9: Ramadan Operational Shift & Fasting Window Bottlenecks (`BR-071 / BR-072`)
-- Business Objective: Quantify the massive shifts in operational demand during Ramadan (Sahur 03:00-04:30 and Iftar 17:00-19:30).
-- Query Description: Joins orders with `dim_calendar` to isolate Ramadan vs Non-Ramadan days, analyzing hourly order volume and late delivery percentages.
-- Expected Insight: Ramadan Iftar (`17:00-19:00`) drives the single highest hourly volume surge of the entire year (+65%), requiring early kitchen pre-cooking SLAs (`BR-071`).
-- ==============================================================================
SELECT
    c.ramadan AS is_ramadan_window,
    o.order_hour,
    COUNT(o.order_id) AS total_hourly_order_attempts,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_orders,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.total_fulfillment_duration_minutes END), 1) AS avg_fulfillment_minutes,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.is_late_delivery = TRUE),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS hourly_late_delivery_rate_pct
FROM `food_delivery_analytics.fact_orders` AS o
INNER JOIN `food_delivery_analytics.dim_calendar` AS c
    ON DATE(o.order_timestamp) = DATE(c.date)
GROUP BY 1, 2
ORDER BY is_ramadan_window DESC, total_hourly_order_attempts DESC;


-- ==============================================================================
-- Query 10: Platform Operational Reliability Scorecard by Month
-- Business Objective: Provide executives with a monthly macro operational health index tracking cancellations, SLA breaches, and quality ratings.
-- Query Description: Aggregates total attempts, completion percentage (`BR-051`), overall cancellation rate, late delivery rate (`BR-098`), and average CSAT across all 24 months.
-- Expected Insight: Demonstrates steady operational improvement: completion rates expand from `~89.5%` to over `~93.8%`, while late deliveries compress below `~7.5%`.
-- ==============================================================================
SELECT
    DATE_TRUNC(DATE(order_timestamp), MONTH) AS order_month,
    COUNT(order_id) AS total_order_attempts,
    COUNTIF(order_status = 'COMPLETED') AS completed_orders,
    ROUND(SAFE_DIVIDE(COUNTIF(order_status = 'COMPLETED'), COUNT(order_id)) * 100.0, 2) AS completion_rate_pct,
    ROUND(SAFE_DIVIDE(COUNTIF(order_status != 'COMPLETED'), COUNT(order_id)) * 100.0, 2) AS cancellation_rate_pct,
    ROUND(SAFE_DIVIDE(COUNTIF(is_late_delivery = TRUE), COUNTIF(order_status = 'COMPLETED')) * 100.0, 2) AS late_delivery_rate_pct,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN preparation_duration_minutes END), 1) AS avg_prep_minutes,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN delivery_duration_minutes END), 1) AS avg_transit_minutes,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN total_fulfillment_duration_minutes END), 1) AS avg_fulfillment_minutes,
    ROUND(AVG(customer_rating), 2) AS monthly_avg_csat_star_rating
FROM `food_delivery_analytics.fact_orders`
GROUP BY 1
ORDER BY order_month ASC;
