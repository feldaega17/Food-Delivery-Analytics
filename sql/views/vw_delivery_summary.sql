-- ==============================================================================
-- Google BigQuery View: vw_delivery_summary.sql
-- Project: Food Delivery Business Analytics Platform
-- Purpose: Exposes a clean, business-ready delivery & fulfillment tracking view
--          joining order logistics durations with courier profile attributes.
-- ==============================================================================

CREATE OR REPLACE VIEW `food_delivery_analytics.vw_delivery_summary`
OPTIONS(
    description="Business-ready fulfillment logistics view exposing kitchen prep durations, transit delays, courier attributes, and SLA breach indicators."
) AS
SELECT
    o.order_id,
    o.order_timestamp,
    DATE(o.order_timestamp) AS order_date,
    o.order_hour,
    o.meal_time_window,
    o.weather,
    o.branch_id,
    b.city AS pickup_city,
    b.target_prep_time_minutes AS target_prep_sla_minutes,
    o.driver_id,
    d.full_name AS courier_name,
    d.vehicle AS courier_vehicle,
    d.experience_months AS courier_tenure_months,
    d.rating AS courier_star_rating,
    o.preparation_time,
    o.pickup_time,
    o.delivery_time,
    o.preparation_duration_minutes,
    o.delivery_duration_minutes,
    o.total_fulfillment_duration_minutes,
    o.is_late_delivery,
    o.order_status,
    o.customer_rating
FROM `food_delivery_analytics.fact_orders` AS o
LEFT JOIN `food_delivery_analytics.dim_drivers` AS d
    ON o.driver_id = d.driver_id
LEFT JOIN `food_delivery_analytics.dim_branches` AS b
    ON o.branch_id = b.branch_id;
