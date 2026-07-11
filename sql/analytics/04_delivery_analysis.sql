-- ==============================================================================
-- Google BigQuery Standard SQL Analytics: 04_delivery_analysis.sql
-- Project: Food Delivery Business Analytics Platform
-- Purpose: Evaluates logistics efficiency, driver utilization, weather impact,
--          kitchen prep vs transit splits, and late delivery SLA root causes (`BR-091 to BR-098`).
-- Target Dataset: `food_delivery_analytics`
-- ==============================================================================


-- ==============================================================================
-- Query 1: End-to-End Fulfillment Duration & Late Delivery Rate (`> 45 Minutes`)
-- Business Objective: Monitor platform logistics adherence to the core 45-minute customer SLA (`BR-098`).
-- Query Description: Computes average preparation duration, delivery transit duration, total fulfillment duration, and late delivery percentage (`> 45.0m`) across all completed orders.
-- Expected Insight: Platform maintains an average 31-34 minute fulfillment time, with late deliveries staying strictly below the 8.0% target threshold.
-- ==============================================================================
SELECT
    COUNTIF(order_status = 'COMPLETED') AS completed_orders,
    ROUND(AVG(preparation_duration_minutes), 1) AS avg_kitchen_prep_minutes,
    ROUND(AVG(delivery_duration_minutes), 1) AS avg_transit_delivery_minutes,
    ROUND(AVG(total_fulfillment_duration_minutes), 1) AS avg_total_fulfillment_minutes,
    COUNTIF(is_late_delivery = TRUE) AS total_late_deliveries,
    ROUND(SAFE_DIVIDE(
        COUNTIF(is_late_delivery = TRUE),
        COUNTIF(order_status = 'COMPLETED')
    ) * 100.0, 2) AS late_delivery_rate_pct,
    ROUND(AVG(customer_rating), 2) AS overall_avg_star_rating
FROM `food_delivery_analytics.fact_orders`
WHERE order_status = 'COMPLETED';


-- ==============================================================================
-- Query 2: Fulfillment Duration Breakdown by Operating City & Zone
-- Business Objective: Identify geographic transit bottlenecks and urban traffic delays across zones.
-- Query Description: Evaluates total fulfillment time, transit time, and late delivery percentage across operating cities (`dim_branches.city`).
-- Expected Insight: Dense traffic hubs like Jakarta Core experience a +6.5m longer transit duration compared to suburban residential zones.
-- ==============================================================================
SELECT
    b.city AS operating_city,
    b.province,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_orders,
    ROUND(AVG(o.preparation_duration_minutes), 1) AS avg_prep_minutes,
    ROUND(AVG(o.delivery_duration_minutes), 1) AS avg_transit_minutes,
    ROUND(AVG(o.total_fulfillment_duration_minutes), 1) AS avg_total_fulfillment_minutes,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.is_late_delivery = TRUE),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS city_late_delivery_rate_pct
FROM `food_delivery_analytics.fact_orders` AS o
INNER JOIN `food_delivery_analytics.dim_branches` AS b
    ON o.branch_id = b.branch_id
WHERE o.order_status = 'COMPLETED'
GROUP BY 1, 2
ORDER BY completed_orders DESC;


-- ==============================================================================
-- Query 3: Weather Impact on Delivery SLA & Courier Availability (`BR-096`)
-- Business Objective: Quantify monsoon storm delays and driver dispatch elasticity during extreme weather.
-- Query Description: Compares order volume, transit duration, driver cancellation rate (`CANCELLED_DRIVER`), and late delivery percentage across weather conditions (`CLEAR, LIGHT_RAIN, HEAVY_MONSOON_STORM`).
-- Expected Insight: Heavy monsoon storms double transit times (`+14m`) and cause a 3.5x surge in driver cancellation attempts due to flooded streets and safety hazards.
-- ==============================================================================
SELECT
    o.weather,
    COUNT(o.order_id) AS total_order_attempts,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_orders,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.delivery_duration_minutes END), 1) AS avg_transit_minutes,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.total_fulfillment_duration_minutes END), 1) AS avg_total_fulfillment_minutes,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.is_late_delivery = TRUE),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS late_delivery_rate_pct,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'CANCELLED_DRIVER'),
        COUNT(o.order_id)
    ) * 100.0, 2) AS driver_cancellation_rate_pct
FROM `food_delivery_analytics.fact_orders` AS o
GROUP BY 1
ORDER BY late_delivery_rate_pct DESC;


-- ==============================================================================
-- Query 4: Peak Hours Logistics Bottleneck Audit (Hourly Fulfillment Curve)
-- Business Objective: Pinpoint specific hours where driver demand exceeds courier supply (`BR-094`).
-- Query Description: Aggregates hourly completed orders, late delivery percentage, and driver cancellation rate (`order_hour`).
-- Expected Insight: 18:00 and 19:00 (Dinner Peak) show the highest concentration of late deliveries and courier allocation latency.
-- ==============================================================================
SELECT
    order_hour,
    COUNT(order_id) AS total_order_attempts,
    COUNTIF(order_status = 'COMPLETED') AS completed_orders,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN preparation_duration_minutes END), 1) AS avg_prep_minutes,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN delivery_duration_minutes END), 1) AS avg_transit_minutes,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN total_fulfillment_duration_minutes END), 1) AS avg_total_fulfillment_minutes,
    ROUND(SAFE_DIVIDE(
        COUNTIF(is_late_delivery = TRUE),
        COUNTIF(order_status = 'COMPLETED')
    ) * 100.0, 2) AS hourly_late_delivery_rate_pct,
    ROUND(SAFE_DIVIDE(
        COUNTIF(order_status = 'CANCELLED_DRIVER'),
        COUNT(order_id)
    ) * 100.0, 2) AS hourly_driver_cancellation_rate_pct
FROM `food_delivery_analytics.fact_orders`
GROUP BY 1
ORDER BY order_hour ASC;


-- ==============================================================================
-- Query 5: Peak Days & Weekend Demand Surge Logistics Stress (`BR-095`)
-- Business Objective: Ensure fleet readiness during high-volume weekend ordering windows.
-- Query Description: Evaluates fulfillment durations and late delivery percentages by day of week (`order_weekday_name`).
-- Expected Insight: Saturdays and Sundays experience a +40% order volume surge, requiring targeted driver weekend incentive bonuses to maintain SLAs.
-- ==============================================================================
SELECT
    order_weekday_num,
    order_weekday_name,
    is_weekend,
    COUNTIF(order_status = 'COMPLETED') AS completed_orders,
    ROUND(AVG(preparation_duration_minutes), 1) AS avg_prep_minutes,
    ROUND(AVG(delivery_duration_minutes), 1) AS avg_transit_minutes,
    ROUND(AVG(total_fulfillment_duration_minutes), 1) AS avg_total_fulfillment_minutes,
    ROUND(SAFE_DIVIDE(
        COUNTIF(is_late_delivery = TRUE),
        COUNTIF(order_status = 'COMPLETED')
    ) * 100.0, 2) AS day_late_delivery_rate_pct
FROM `food_delivery_analytics.fact_orders`
WHERE order_status = 'COMPLETED'
GROUP BY 1, 2, 3
ORDER BY order_weekday_num ASC;


-- ==============================================================================
-- Query 6: Driver Fleet Performance & Rating Distribution across Vehicle Types
-- Business Objective: Evaluate courier efficiency, quality scores, and vehicle classification performance (`Motorcycle vs E-Bike vs Bicycle`).
-- Query Description: Joins completed orders with `dim_drivers` to evaluate average transit time, star ratings, and completed trips across vehicle types.
-- Expected Insight: Motorcycles dominate 85%+ of trips due to superior range, while E-Bikes and Bicycles excel in short-radius (< 2km) urban Cloud Kitchen deliveries (`BR-032`).
-- ==============================================================================
SELECT
    d.vehicle AS courier_vehicle_type,
    COUNT(DISTINCT d.driver_id) AS active_driver_count,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_deliveries,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'COMPLETED'),
        COUNT(DISTINCT d.driver_id)
    ), 1) AS avg_completed_trips_per_driver,
    ROUND(AVG(o.delivery_duration_minutes), 1) AS avg_transit_minutes,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.is_late_delivery = TRUE),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS vehicle_late_delivery_rate_pct,
    ROUND(AVG(d.rating), 2) AS driver_master_avg_rating,
    ROUND(AVG(o.customer_rating), 2) AS transaction_avg_star_rating
FROM `food_delivery_analytics.dim_drivers` AS d
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON d.driver_id = o.driver_id
WHERE o.order_status = 'COMPLETED'
GROUP BY 1
ORDER BY completed_deliveries DESC;


-- ==============================================================================
-- Query 7: Top 50 Power Drivers by Volume & Reliability Score
-- Business Objective: Reward top-performing couriers with priority dispatch allocation (`BR-035`).
-- Query Description: Ranks individual couriers by total completed trips, low late delivery percentage, and high average star rating (`>= 4.8`).
-- Expected Insight: Top couriers complete 150+ trips monthly with near-zero cancellation rates and high customer tipping/rating loyalty.
-- ==============================================================================
SELECT
    d.driver_id,
    d.full_name AS courier_name,
    d.city AS assigned_city,
    d.vehicle,
    d.experience_months AS tenure_months,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_trips,
    ROUND(AVG(o.delivery_duration_minutes), 1) AS avg_transit_minutes,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.is_late_delivery = TRUE),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS courier_late_delivery_pct,
    ROUND(AVG(o.customer_rating), 2) AS avg_customer_rating_received
FROM `food_delivery_analytics.dim_drivers` AS d
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON d.driver_id = o.driver_id
WHERE o.order_status = 'COMPLETED'
GROUP BY 1, 2, 3, 4, 5
HAVING completed_trips >= 50
ORDER BY completed_trips DESC, courier_late_delivery_pct ASC
LIMIT 50;


-- ==============================================================================
-- Query 8: Driver Tenure vs Delivery Efficiency Correlation (`BR-031`)
-- Business Objective: Determine whether driver onboarding experience and platform tenure improve transit speed.
-- Query Description: Groups couriers into tenure cohorts (`<3m Rookie`, `3-6m Intermediate`, `6-12m Experienced`, `12m+ Veteran`) and evaluates transit SLA adherence.
-- Expected Insight: Veteran couriers (`12m+`) complete transit deliveries 4.2 minutes faster than rookies due to superior navigation and restaurant pickup familiarity.
-- ==============================================================================
SELECT
    CASE
        WHEN d.experience_months < 3 THEN '1. Rookie Courier (< 3 Months)'
        WHEN d.experience_months BETWEEN 3 AND 6 THEN '2. Intermediate Courier (3 - 6 Months)'
        WHEN d.experience_months BETWEEN 7 AND 12 THEN '3. Experienced Courier (7 - 12 Months)'
        ELSE '4. Veteran Courier (12+ Months)'
    END AS courier_tenure_tier,
    COUNT(DISTINCT d.driver_id) AS driver_count,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_trips,
    ROUND(AVG(o.delivery_duration_minutes), 1) AS avg_transit_minutes,
    ROUND(AVG(o.total_fulfillment_duration_minutes), 1) AS avg_total_fulfillment_minutes,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.is_late_delivery = TRUE),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS late_delivery_rate_pct,
    ROUND(AVG(o.customer_rating), 2) AS avg_star_rating
FROM `food_delivery_analytics.dim_drivers` AS d
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON d.driver_id = o.driver_id
WHERE o.order_status = 'COMPLETED'
GROUP BY 1
ORDER BY 1 ASC;


-- ==============================================================================
-- Query 9: Kitchen Prep Delay vs Driver Transit Delay Root Cause Split (`BR-093`)
-- Business Objective: Isolate whether late deliveries (`>45m`) are caused primarily by kitchen preparation bottlenecks (`Prep > 25m`) vs driver transit issues (`Transit > 25m`).
-- Query Description: Classifies every late delivery order into root cause buckets (`Pure Kitchen Bottleneck, Pure Transit Bottleneck, Compound Delays`).
-- Expected Insight: Over 60% of late delivery breaches originate inside the kitchen (`Preparation Duration > 25m`), proving that merchant prep SLA enforcement is the primary lever for logistics improvement.
-- ==============================================================================
SELECT
    CASE
        WHEN preparation_duration_minutes >= 25.0 AND delivery_duration_minutes < 22.0 THEN '1. Kitchen Preparation Bottleneck (Prep >= 25m)'
        WHEN preparation_duration_minutes < 25.0 AND delivery_duration_minutes >= 22.0 THEN '2. Logistics / Transit Bottleneck (Transit >= 22m)'
        WHEN preparation_duration_minutes >= 25.0 AND delivery_duration_minutes >= 22.0 THEN '3. Compound Kitchen & Transit Delay'
        ELSE '4. Edge Case / Borderline Delay'
    END AS late_delivery_root_cause_classification,
    COUNT(order_id) AS late_order_count,
    ROUND(SAFE_DIVIDE(COUNT(order_id), SUM(COUNT(order_id)) OVER ()) * 100.0, 2) AS share_of_late_deliveries_pct,
    ROUND(AVG(preparation_duration_minutes), 1) AS avg_prep_minutes,
    ROUND(AVG(delivery_duration_minutes), 1) AS avg_transit_minutes,
    ROUND(AVG(total_fulfillment_duration_minutes), 1) AS avg_total_fulfillment_minutes,
    ROUND(AVG(customer_rating), 2) AS resulting_avg_csat
FROM `food_delivery_analytics.fact_orders`
WHERE order_status = 'COMPLETED' AND is_late_delivery = TRUE
GROUP BY 1
ORDER BY late_order_count DESC;


-- ==============================================================================
-- Query 10: Late Delivery Cliff vs Customer CSAT Star Rating Degradation (`BR-104`)
-- Business Objective: Prove that orders exceeding 60 minutes suffer an immediate star rating cliff (`BR-104`).
-- Query Description: Groups completed orders into fulfillment time buckets (`<30m Super Fast, 30-45m On-Time, 45-60m Moderately Late, >60m Severe Breach`) and computes average CSAT rating.
-- Expected Insight: Orders completed under 45 minutes average `4.7+ stars`, while orders taking >60 minutes drop precipitously to `1.8-2.3 stars`, triggering aggressive customer churn.
-- ==============================================================================
SELECT
    CASE
        WHEN total_fulfillment_duration_minutes <= 30.0 THEN '1. Super Fast Delivery (<= 30m)'
        WHEN total_fulfillment_duration_minutes BETWEEN 30.1 AND 45.0 THEN '2. On-Time Target Window (30 - 45m)'
        WHEN total_fulfillment_duration_minutes BETWEEN 45.1 AND 60.0 THEN '3. Moderately Late Breach (45 - 60m)'
        ELSE '4. Severe SLA Cliff (> 60m)'
    END AS fulfillment_time_tier,
    COUNT(order_id) AS completed_orders,
    ROUND(SAFE_DIVIDE(COUNT(order_id), SUM(COUNT(order_id)) OVER ()) * 100.0, 2) AS share_of_completed_orders_pct,
    ROUND(AVG(total_fulfillment_duration_minutes), 1) AS avg_fulfillment_minutes,
    ROUND(AVG(customer_rating), 2) AS average_csat_star_rating,
    ROUND(SAFE_DIVIDE(
        COUNTIF(customer_rating <= 2.0),
        COUNT(order_id)
    ) * 100.0, 2) AS severe_negative_rating_share_pct
FROM `food_delivery_analytics.fact_orders`
WHERE order_status = 'COMPLETED'
GROUP BY 1
ORDER BY 1 ASC;
