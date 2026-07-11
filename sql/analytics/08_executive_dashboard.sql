-- ==============================================================================
-- Google BigQuery Standard SQL Analytics: 08_executive_dashboard.sql
-- Project: Food Delivery Business Analytics Platform (Hangry / GrabFood simulation)
-- Purpose: Master executive dashboard query package designed for direct ingestion
--          into Google Looker Studio. Consolidates all macro platform KPIs: Topline
--          GMV, Net Revenue, Volume, AOV, CSAT, Completion Rate, and SLA Adherence.
-- Target Dataset: `food_delivery_analytics`
-- ==============================================================================


-- ==============================================================================
-- Executive Query 1: Master Platform Summary Header Card (Lifetime KPI Overview)
-- Business Objective: Provide C-suite executives with single-glance macro metrics summarizing total platform scale and unit economic efficiency.
-- Query Description: Aggregates lifetime order attempts, completed transactions, active unique customers/restaurants/branches, GMV, Net Platform Revenue, AOV, CSAT, Completion Rate, Cancellation Rate, and Late Delivery Rate.
-- Expected Insight: Platform has generated multi-billion Rupiah GMV across 500,000 transactions while maintaining a `>92%` completion rate and `>4.55 star` lifetime CSAT.
-- ==============================================================================
WITH master_volume_and_financials AS (
    SELECT
        COUNT(order_id) AS total_order_attempts,
        COUNTIF(order_status = 'COMPLETED') AS total_completed_orders,
        COUNTIF(order_status != 'COMPLETED') AS total_cancelled_orders,
        COUNT(DISTINCT customer_id) AS total_active_customers,
        COUNT(DISTINCT restaurant_id) AS total_active_brands,
        COUNT(DISTINCT branch_id) AS total_active_branches,
        ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN subtotal ELSE 0 END), 2) AS lifetime_food_subtotal,
        ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN discount ELSE 0 END), 2) AS lifetime_promotional_discount,
        ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN delivery_fee ELSE 0 END), 2) AS lifetime_delivery_fees_collected,
        ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END), 2) AS lifetime_gmv,
        ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN merchant_commission_amount ELSE 0 END), 2) AS lifetime_merchant_commission,
        ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN net_platform_revenue ELSE 0 END), 2) AS lifetime_net_platform_revenue,
        ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN final_amount END), 2) AS average_order_value_aov,
        ROUND(AVG(customer_rating), 2) AS average_csat_star_rating,
        ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN total_fulfillment_duration_minutes END), 1) AS avg_fulfillment_duration_minutes,
        COUNTIF(is_late_delivery = TRUE) AS total_late_deliveries
    FROM `food_delivery_analytics.fact_orders`
)
SELECT
    total_order_attempts,
    total_completed_orders,
    total_cancelled_orders,
    total_active_customers,
    total_active_brands,
    total_active_branches,
    lifetime_gmv,
    lifetime_net_platform_revenue,
    average_order_value_aov,
    average_csat_star_rating,
    avg_fulfillment_duration_minutes,
    ROUND(SAFE_DIVIDE(total_completed_orders, total_order_attempts) * 100.0, 2) AS platform_completion_rate_pct,
    ROUND(SAFE_DIVIDE(total_cancelled_orders, total_order_attempts) * 100.0, 2) AS platform_cancellation_rate_pct,
    ROUND(SAFE_DIVIDE(total_late_deliveries, total_completed_orders) * 100.0, 2) AS platform_late_delivery_rate_pct,
    ROUND(SAFE_DIVIDE(lifetime_net_platform_revenue, lifetime_gmv) * 100.0, 2) AS overall_platform_net_margin_pct
FROM master_volume_and_financials;


-- ==============================================================================
-- Executive Query 2: Daily & Monthly Executive Trend Mart (Looker Studio Main Time Series)
-- Business Objective: Power the primary chronological time-series charts on the executive Looker Studio dashboard.
-- Query Description: Summarizes daily operational and financial KPIs across volume, GMV, net revenue, discount burn, completion percentage, and average CSAT.
-- Expected Insight: Reveals day-over-day cash flow pacing, weekend demand surges, and immediate visual recovery trajectories following extreme monsoon weather spikes.
-- ==============================================================================
SELECT
    DATE(o.order_timestamp) AS dashboard_date,
    o.order_year,
    o.order_quarter,
    o.order_month,
    o.order_week,
    o.order_weekday_name,
    o.is_weekend,
    c.holiday AS is_public_holiday,
    c.ramadan AS is_ramadan_window,
    
    -- Volume & Fulfillment Funnel
    COUNT(o.order_id) AS total_orders_placed,
    COUNTIF(o.order_status = 'COMPLETED') AS total_orders_completed,
    COUNTIF(o.order_status != 'COMPLETED') AS total_orders_cancelled,
    COUNT(DISTINCT o.customer_id) AS daily_active_customers_dac,
    ROUND(SAFE_DIVIDE(COUNTIF(o.order_status = 'COMPLETED'), COUNT(o.order_id)) * 100.0, 2) AS daily_completion_rate_pct,
    ROUND(SAFE_DIVIDE(COUNTIF(o.order_status != 'COMPLETED'), COUNT(o.order_id)) * 100.0, 2) AS daily_cancellation_rate_pct,

    -- Topline Monetization & Financial Unit Economics
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.subtotal ELSE 0 END), 2) AS daily_food_subtotal,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.discount ELSE 0 END), 2) AS daily_promotional_discount,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.delivery_fee ELSE 0 END), 2) AS daily_delivery_fee,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS daily_gross_merchandise_value_gmv,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.merchant_commission_amount ELSE 0 END), 2) AS daily_merchant_commission,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.net_platform_revenue ELSE 0 END), 2) AS daily_net_platform_revenue,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount END), 2) AS daily_average_order_value_aov,

    -- Logistics SLAs & Customer Satisfaction
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.preparation_duration_minutes END), 1) AS daily_avg_prep_minutes,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.delivery_duration_minutes END), 1) AS daily_avg_transit_minutes,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.total_fulfillment_duration_minutes END), 1) AS daily_avg_fulfillment_minutes,
    COUNTIF(o.is_late_delivery = TRUE) AS daily_late_deliveries,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.is_late_delivery = TRUE),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS daily_late_delivery_rate_pct,
    ROUND(AVG(o.customer_rating), 2) AS daily_avg_csat_star_rating
FROM `food_delivery_analytics.fact_orders` AS o
LEFT JOIN `food_delivery_analytics.dim_calendar` AS c
    ON DATE(o.order_timestamp) = DATE(c.date)
GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9
ORDER BY dashboard_date DESC;


-- ==============================================================================
-- Executive Query 3: Regional & Urban Zone Scorecard (Geographic Drill-Down Mart)
-- Business Objective: Power the geographic map visual and regional performance drill-down table in Looker Studio.
-- Query Description: Summarizes order volume, GMV, Net Revenue, AOV, completion percentage, and average fulfillment duration across provinces and cities.
-- Expected Insight: Allows executives to instantly compare core metropolitan zones (`Jakarta Core, Surabaya Core`) against emerging suburban expansion hubs.
-- ==============================================================================
SELECT
    b.province AS operating_province,
    b.city AS operating_city,
    COUNT(DISTINCT b.branch_id) AS active_kitchen_branches,
    COUNT(o.order_id) AS total_order_attempts,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_orders,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS total_zone_gmv,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.net_platform_revenue ELSE 0 END), 2) AS total_zone_net_revenue,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END),
        COUNTIF(o.order_status = 'COMPLETED')
    ), 2) AS zone_average_order_value_aov,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'COMPLETED'),
        COUNT(o.order_id)
    ) * 100.0, 2) AS zone_completion_rate_pct,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.is_late_delivery = TRUE),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS zone_late_delivery_rate_pct,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.total_fulfillment_duration_minutes END), 1) AS zone_avg_fulfillment_minutes,
    ROUND(AVG(o.customer_rating), 2) AS zone_avg_csat_star_rating
FROM `food_delivery_analytics.fact_orders` AS o
INNER JOIN `food_delivery_analytics.dim_branches` AS b
    ON o.branch_id = b.branch_id
GROUP BY 1, 2
ORDER BY total_zone_gmv DESC;


-- ==============================================================================
-- Executive Query 4: Customer Cohort Retention & Loyalty Tier Scorecard
-- Business Objective: Power the Customer Intelligence section of the executive dashboard (`VIP vs Regular vs Occasional`).
-- Query Description: Evaluates customer base share, ordering frequency, AOV, total GMV contribution, and voucher reliance by loyalty segment.
-- Expected Insight: VIP Subscribers represent `~22%` of active users but contribute `~45%+` of total platform GMV and net cash flows.
-- ==============================================================================
SELECT
    c.membership AS loyalty_membership_tier,
    c.customer_status AS lifecycle_status,
    COUNT(DISTINCT c.customer_id) AS unique_user_count,
    COUNTIF(o.order_status = 'COMPLETED') AS total_completed_orders,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'COMPLETED'),
        COUNT(DISTINCT c.customer_id)
    ), 1) AS avg_orders_per_customer,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS total_tier_gmv,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount END), 2) AS tier_aov,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'COMPLETED' AND o.voucher_used_flag = TRUE),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS voucher_penetration_rate_pct,
    ROUND(AVG(o.customer_rating), 2) AS average_csat_star_rating
FROM `food_delivery_analytics.dim_customers` AS c
LEFT JOIN `food_delivery_analytics.fact_orders` AS o
    ON c.customer_id = o.customer_id
GROUP BY 1, 2
ORDER BY total_tier_gmv DESC;
