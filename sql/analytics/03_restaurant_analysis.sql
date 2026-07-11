-- ==============================================================================
-- Google BigQuery Standard SQL Analytics: 03_restaurant_analysis.sql
-- Project: Food Delivery Business Analytics Platform
-- Purpose: Evaluates merchant brand performance, physical kitchen SLAs, Cloud Kitchen
--          unit economics, culinary category trends, and menu SKU attachment rates.
-- Target Dataset: `food_delivery_analytics`
-- ==============================================================================


-- ==============================================================================
-- Query 1: Top 25 Performing Restaurant Brands by GMV & Commission Contribution
-- Business Objective: Identify cornerstone brand partners driving platform volume and revenue.
-- Query Description: Ranks parent corporate brands (`dim_restaurants`) by completed order volume, GMV, and total merchant commission revenue collected.
-- Expected Insight: Top Key Account partners generate consistent base volume and commission cash flow across multiple physical branches.
-- ==============================================================================
SELECT
    r.restaurant_id,
    r.restaurant_name,
    r.brand AS corporate_brand_group,
    r.city AS headquarters_city,
    COUNT(DISTINCT b.branch_id) AS active_branch_count,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_orders,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS total_brand_gmv,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.merchant_commission_amount ELSE 0 END), 2) AS total_commission_revenue,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.commission_rate_pct END) * 100.0, 2) AS effective_commission_rate_pct,
    ROUND(r.average_rating, 2) AS brand_lifetime_rating
FROM `food_delivery_analytics.dim_restaurants` AS r
LEFT JOIN `food_delivery_analytics.dim_branches` AS b
    ON r.restaurant_id = b.restaurant_id
LEFT JOIN `food_delivery_analytics.fact_orders` AS o
    ON r.restaurant_id = o.restaurant_id
GROUP BY 1, 2, 3, 4, brand_lifetime_rating
ORDER BY total_brand_gmv DESC
LIMIT 25;


-- ==============================================================================
-- Query 2: Underperforming Restaurants & Quality Risk Audit (Bottom 25 Brands)
-- Business Objective: Identify merchant partners requiring operational intervention or offboarding (`BR-055`).
-- Query Description: Filters for brands with minimum 50 orders, ranking by high merchant cancellation rate and low average customer ratings (< 4.2).
-- Expected Insight: Merchant cancellations (`CANCELLED_MERCHANT`) directly correlate with poor kitchen capacity management and item out-of-stocks.
-- ==============================================================================
SELECT
    r.restaurant_id,
    r.restaurant_name,
    r.brand AS corporate_brand,
    COUNT(o.order_id) AS total_order_attempts,
    COUNTIF(o.order_status = 'CANCELLED_MERCHANT') AS merchant_cancelled_orders,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'CANCELLED_MERCHANT'),
        COUNT(o.order_id)
    ) * 100.0, 2) AS merchant_cancellation_rate_pct,
    ROUND(AVG(o.customer_rating), 2) AS average_order_star_rating,
    ROUND(AVG(o.preparation_duration_minutes), 1) AS avg_kitchen_prep_minutes
FROM `food_delivery_analytics.dim_restaurants` AS r
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON r.restaurant_id = o.restaurant_id
GROUP BY 1, 2, 3
HAVING total_order_attempts >= 50
ORDER BY merchant_cancellation_rate_pct DESC, average_order_star_rating ASC
LIMIT 25;


-- ==============================================================================
-- Query 3: Top 25 Physical Branches / Kitchen Outlets by Throughput & Profitability
-- Business Objective: Benchmark individual kitchen efficiency and profit margin generation across urban hubs.
-- Query Description: Ranks specific physical branches (`dim_branches`) by completed order throughput, net platform revenue, and SLA adherence.
-- Expected Insight: Outlets located in dense commercial centers (`SCBD, Sudirman, Surabaya Pusat`) maximize throughput during peak weekday lunch hours.
-- ==============================================================================
SELECT
    b.branch_id,
    b.branch_name,
    b.city AS kitchen_city,
    b.target_prep_time_minutes AS target_prep_sla_minutes,
    COUNTIF(o.order_status = 'COMPLETED') AS branch_completed_orders,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS branch_gmv,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.net_platform_revenue ELSE 0 END), 2) AS branch_net_platform_revenue,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.preparation_duration_minutes END), 1) AS actual_avg_prep_minutes,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.is_late_delivery = TRUE),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS late_delivery_rate_pct
FROM `food_delivery_analytics.dim_branches` AS b
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON b.branch_id = o.branch_id
GROUP BY 1, 2, 3, 4
ORDER BY branch_net_platform_revenue DESC
LIMIT 25;


-- ==============================================================================
-- Query 4: Worst Performing Kitchen Outlets (SLA Breaches & High Preparation Delays)
-- Business Objective: Isolate physical kitchen bottlenecks that degrade customer satisfaction and cause late deliveries (`BR-091`).
-- Query Description: Identifies branches where actual preparation duration consistently exceeds target kitchen SLA (`preparation_duration_minutes > target_prep_time_minutes + 5m`).
-- Expected Insight: Outlets exceeding their prep SLA by >8 minutes experience a 40% jump in driver cancellation attempts due to long courier wait times.
-- ==============================================================================
SELECT
    b.branch_id,
    b.branch_name,
    b.city,
    b.target_prep_time_minutes AS target_prep_sla_minutes,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_orders,
    ROUND(AVG(o.preparation_duration_minutes), 1) AS actual_avg_prep_minutes,
    ROUND(AVG(o.preparation_duration_minutes - b.target_prep_time_minutes), 1) AS avg_prep_time_delay_minutes,
    COUNTIF(o.preparation_duration_minutes > (b.target_prep_time_minutes + 5.0)) AS severe_prep_sla_breach_count,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.preparation_duration_minutes > (b.target_prep_time_minutes + 5.0)),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS severe_prep_breach_rate_pct,
    ROUND(AVG(o.customer_rating), 2) AS resulting_avg_star_rating
FROM `food_delivery_analytics.dim_branches` AS b
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON b.branch_id = o.branch_id
WHERE o.order_status = 'COMPLETED'
GROUP BY 1, 2, 3, 4
HAVING completed_orders >= 100
ORDER BY severe_prep_breach_rate_pct DESC
LIMIT 25;


-- ==============================================================================
-- Query 5: Cloud Kitchen vs Standard Hybrid Dine-in Outlet Unit Economics (`BR-015`)
-- Business Objective: Validate the strategic thesis of expanding pure-play Cloud Kitchen delivery hubs.
-- Query Description: Compares Cloud Kitchens against Hybrid outlets across average prep duration, late delivery percentage, take rate, and unit margin.
-- Expected Insight: Cloud Kitchens achieve a 3.5m faster average prep time and higher order density per square meter despite a lower 15% promotional take rate.
-- ==============================================================================
SELECT
    CASE
        WHEN b.seating_capacity == 0 OR b.branch_name LIKE '%Cloud Kitchen%' THEN '1. Cloud Kitchen (Pure Delivery)'
        ELSE '2. Standard Hybrid Outlet (Dine-in + Delivery)'
    END AS kitchen_format,
    COUNT(DISTINCT b.branch_id) AS total_outlets,
    COUNTIF(o.order_status = 'COMPLETED') AS total_completed_orders,
    ROUND(AVG(o.preparation_duration_minutes), 1) AS avg_kitchen_prep_minutes,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.is_late_delivery = TRUE),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS late_delivery_rate_pct,
    ROUND(AVG(o.commission_rate_pct) * 100.0, 2) AS avg_take_rate_pct,
    ROUND(SUM(o.final_amount), 2) AS total_gmv,
    ROUND(SUM(o.net_platform_revenue), 2) AS total_net_platform_revenue,
    ROUND(SAFE_DIVIDE(SUM(o.net_platform_revenue), SUM(o.final_amount)) * 100.0, 2) AS overall_gross_profit_margin_pct
FROM `food_delivery_analytics.dim_branches` AS b
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON b.branch_id = o.branch_id
WHERE o.order_status = 'COMPLETED'
GROUP BY 1
ORDER BY 1 ASC;


-- ==============================================================================
-- Query 6: Culinary Category Performance & Consumer Preference Trends
-- Business Objective: Optimize food category positioning and merchant acquisition targets.
-- Query Description: Aggregates order volume, GMV, listed price point, and average rating by culinary category (`Chicken, Rice Bowl, Coffee, Dessert, Beverage, Snack`).
-- Expected Insight: Chicken & Rice Bowl categories dominate lunch and dinner volumes, while Coffee & Beverages lead mid-afternoon transaction frequency.
-- ==============================================================================
SELECT
    m.category AS culinary_category,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_orders,
    ROUND(AVG(m.price), 2) AS avg_catalog_item_price,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.subtotal ELSE 0 END), 2) AS category_food_subtotal,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.subtotal ELSE 0 END),
        SUM(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.subtotal ELSE 0 END)) OVER ()
    ) * 100.0, 2) AS subtotal_contribution_pct,
    ROUND(AVG(o.customer_rating), 2) AS avg_customer_rating,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.is_late_delivery = TRUE),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS late_delivery_rate_pct
FROM `food_delivery_analytics.dim_menus` AS m
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON m.menu_id = o.menu_id
GROUP BY 1
ORDER BY category_food_subtotal DESC;


-- ==============================================================================
-- Query 7: Merchant Commission Tier Breakdown (Key Account vs Independent vs Cloud Kitchen) (`BR-027`)
-- Business Objective: Audit platform revenue capture across the 3 core commission tiers (`15%, 20%, 25%`).
-- Query Description: Summarizes GMV, commission revenue collected, and gross profit margin strictly across commission tiers.
-- Expected Insight: Independent merchants (`25% commission`) yield the highest unit margin per dollar of GMV, while Key Accounts (`20%`) provide massive baseload volume.
-- ==============================================================================
SELECT
    CASE
        WHEN commission_rate_pct == 0.15 THEN 'Tier 3: Cloud Kitchen Partner (15% Take Rate)'
        WHEN commission_rate_pct == 0.20 THEN 'Tier 1: Key Account Brand (20% Take Rate)'
        ELSE 'Tier 2: Independent Merchant (25% Take Rate)'
    END AS commission_tier_group,
    COUNTIF(order_status = 'COMPLETED') AS completed_orders,
    ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN subtotal ELSE 0 END), 2) AS total_food_subtotal,
    ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN merchant_commission_amount ELSE 0 END), 2) AS total_merchant_commission_collected,
    ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN net_platform_revenue ELSE 0 END), 2) AS total_net_platform_revenue,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN order_status = 'COMPLETED' THEN net_platform_revenue ELSE 0 END),
        SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END)
    ) * 100.0, 2) AS platform_gross_margin_pct
FROM `food_delivery_analytics.fact_orders`
GROUP BY 1
ORDER BY total_merchant_commission_collected DESC;


-- ==============================================================================
-- Query 8: Menu SKU Profitability & COGS Contribution Audit
-- Business Objective: Determine precise kitchen unit margins (`Price - COGS`) across top SKUs to guide merchant menu re-engineering.
-- Query Description: Computes gross subtotal vs estimated kitchen preparation cost (`dim_menus.cost`) to reveal the most and least profitable SKUs.
-- Expected Insight: Beverages and Coffee items exhibit an 80%+ kitchen gross margin, cross-subsidizing lower-margin heavy protein entrees (`BR-041`).
-- ==============================================================================
SELECT
    m.menu_id,
    m.item_name,
    m.category,
    r.brand AS corporate_brand,
    COUNTIF(o.order_status = 'COMPLETED') AS times_ordered,
    ROUND(m.price, 2) AS unit_price,
    ROUND(m.cost, 2) AS unit_cogs_estimate,
    ROUND(m.price - m.cost, 2) AS unit_gross_profit,
    ROUND(SAFE_DIVIDE(m.price - m.cost, m.price) * 100.0, 2) AS sku_gross_margin_pct,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN (m.price - m.cost) ELSE 0 END), 2) AS total_estimated_kitchen_profit_generated
FROM `food_delivery_analytics.dim_menus` AS m
INNER JOIN `food_delivery_analytics.dim_restaurants` AS r
    ON m.restaurant_id = r.restaurant_id
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON m.menu_id = o.menu_id
WHERE o.order_status = 'COMPLETED'
GROUP BY 1, 2, 3, 4, 6, 7, 8, 9
HAVING times_ordered >= 50
ORDER BY total_estimated_kitchen_profit_generated DESC
LIMIT 40;


-- ==============================================================================
-- Query 9: Kitchen Preparation Time SLA Adherence by Meal Time Window
-- Business Objective: Identify whether kitchen preparation slowdowns during peak lunch/dinner windows cause SLA breaches.
-- Query Description: Evaluates actual kitchen prep minutes (`preparation_duration_minutes`) versus target SLA (`target_prep_time_minutes`) across meal dayparts.
-- Expected Insight: Peak Lunch and Dinner windows experience a +3.8m kitchen preparation lag compared to Afternoon/Breakfast windows.
-- ==============================================================================
SELECT
    o.meal_time_window,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_orders,
    ROUND(AVG(b.target_prep_time_minutes), 1) AS avg_target_prep_sla_minutes,
    ROUND(AVG(o.preparation_duration_minutes), 1) AS avg_actual_prep_minutes,
    ROUND(AVG(o.preparation_duration_minutes - b.target_prep_time_minutes), 1) AS avg_prep_time_variance_minutes,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.preparation_duration_minutes > (b.target_prep_time_minutes + 5.0)),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS kitchen_overload_breach_rate_pct
FROM `food_delivery_analytics.fact_orders` AS o
INNER JOIN `food_delivery_analytics.dim_branches` AS b
    ON o.branch_id = b.branch_id
WHERE o.order_status = 'COMPLETED'
GROUP BY 1
ORDER BY avg_prep_time_variance_minutes DESC;


-- ==============================================================================
-- Query 10: Restaurant Rating Distribution & Customer CSAT Correlation
-- Business Objective: Establish the mathematical link between kitchen quality ratings and repeat customer order volume (`BR-101`).
-- Query Description: Groups restaurants into star rating tiers (`4.8-5.0 Elite`, `4.5-4.7 Good`, `4.0-4.4 Average`, `<4.0 At-Risk`) and compares average daily volume and user repeat rate.
-- Expected Insight: Elite restaurants (`4.8-5.0`) enjoy 2.4x higher daily order volume and significantly lower user cancellation attempts.
-- ==============================================================================
SELECT
    CASE
        WHEN r.average_rating >= 4.8 THEN '1. Elite Rated (4.8 - 5.0 Stars)'
        WHEN r.average_rating BETWEEN 4.5 AND 4.79 THEN '2. Highly Rated (4.5 - 4.7 Stars)'
        WHEN r.average_rating BETWEEN 4.0 AND 4.49 THEN '3. Standard Rated (4.0 - 4.4 Stars)'
        ELSE '4. Underperforming / At-Risk (< 4.0 Stars)'
    END AS brand_rating_tier,
    COUNT(DISTINCT r.restaurant_id) AS restaurant_brand_count,
    COUNTIF(o.order_status = 'COMPLETED') AS total_completed_orders,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'COMPLETED'),
        COUNT(DISTINCT r.restaurant_id)
    ), 0) AS avg_completed_orders_per_brand,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'CANCELLED_USER'),
        COUNT(o.order_id)
    ) * 100.0, 2) AS user_cancellation_rate_pct,
    ROUND(AVG(o.customer_rating), 2) AS actual_transaction_star_rating
FROM `food_delivery_analytics.dim_restaurants` AS r
LEFT JOIN `food_delivery_analytics.fact_orders` AS o
    ON r.restaurant_id = o.restaurant_id
GROUP BY 1
ORDER BY 1 ASC;
