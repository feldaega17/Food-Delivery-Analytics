-- ==============================================================================
-- Google BigQuery View: vw_daily_kpi.sql
-- Project: Food Delivery Business Analytics Platform
-- Purpose: Exposes a clean, daily executive operational summary table with core KPIs
--          across volume, gross merchandise value (GMV), net platform revenue,
--          cancellation breakdown, average order value (AOV), and customer satisfaction.
-- ==============================================================================

CREATE OR REPLACE VIEW `food_delivery_analytics.vw_daily_kpi`
OPTIONS(
    description="Daily business-ready executive KPI table tracking order volume, GMV, net platform revenue, SLA breaches, cancellation rates, and CSAT."
) AS
SELECT
    DATE(o.order_timestamp) AS kpi_date,
    o.order_year,
    o.order_quarter,
    o.order_month,
    o.order_week,
    o.order_weekday_name,
    o.is_weekend,
    c.holiday AS is_public_holiday,
    c.ramadan AS is_ramadan_window,
    
    -- Volume & Fulfillment Metrics
    COUNT(o.order_id) AS total_orders_placed,
    COUNTIF(o.order_status = 'COMPLETED') AS total_orders_completed,
    COUNTIF(o.order_status != 'COMPLETED') AS total_orders_cancelled,
    COUNTIF(o.order_status = 'CANCELLED_USER') AS cancelled_by_user_count,
    COUNTIF(o.order_status = 'CANCELLED_MERCHANT') AS cancelled_by_merchant_count,
    COUNTIF(o.order_status = 'CANCELLED_DRIVER') AS cancelled_by_driver_count,
    COUNTIF(o.order_status = 'CANCELLED_PAYMENT_FAILED') AS cancelled_by_payment_count,
    ROUND(COUNTIF(o.order_status != 'COMPLETED') / NULLIF(COUNT(o.order_id), 0) * 100.0, 2) AS cancellation_rate_pct,

    -- Financial GMV & Unit Economics
    ROUND(SUM(o.subtotal), 2) AS gross_food_subtotal,
    ROUND(SUM(o.discount), 2) AS total_promotional_discount,
    ROUND(SUM(o.delivery_fee), 2) AS total_delivery_fee_collected,
    ROUND(SUM(o.final_amount), 2) AS gross_merchandise_value_gmv,
    ROUND(SUM(o.net_platform_revenue), 2) AS total_net_platform_revenue,
    ROUND(SUM(o.merchant_commission_amount), 2) AS total_merchant_commission,
    ROUND(SUM(o.final_amount) / NULLIF(COUNTIF(o.order_status = 'COMPLETED'), 0), 2) AS average_order_value_aov,

    -- Logistics SLA & Customer Experience
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.total_fulfillment_duration_minutes END), 1) AS avg_fulfillment_duration_minutes,
    COUNTIF(o.is_late_delivery = TRUE) AS total_late_deliveries,
    ROUND(COUNTIF(o.is_late_delivery = TRUE) / NULLIF(COUNTIF(o.order_status = 'COMPLETED'), 0) * 100.0, 2) AS late_delivery_rate_pct,
    ROUND(AVG(o.customer_rating), 2) AS average_csat_star_rating
FROM `food_delivery_analytics.fact_orders` AS o
LEFT JOIN `food_delivery_analytics.dim_calendar` AS c
    ON DATE(o.order_timestamp) = DATE(c.date)
GROUP BY
    kpi_date,
    order_year,
    order_quarter,
    order_month,
    order_week,
    order_weekday_name,
    is_weekend,
    is_public_holiday,
    is_ramadan_window;
