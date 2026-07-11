-- ==============================================================================
-- Google BigQuery View: vw_customer_summary.sql
-- Project: Food Delivery Business Analytics Platform
-- Purpose: Exposes a clean, business-ready customer dimension view enriched with
--          demographics, lifecycle status, acquisition channel, and location.
-- ==============================================================================

CREATE OR REPLACE VIEW `food_delivery_analytics.vw_customer_summary`
OPTIONS(
    description="Business-ready customer master view exposing demographics, acquisition channels, payment preferences, and lifecycle status."
) AS
SELECT
    c.customer_id,
    c.first_order_date,
    DATE(c.first_order_date) AS cohort_date,
    EXTRACT(YEAR FROM c.first_order_date) AS cohort_year,
    EXTRACT(MONTH FROM c.first_order_date) AS cohort_month,
    c.gender,
    c.age,
    CASE
        WHEN c.age < 25 THEN '18-24 (Gen Z)'
        WHEN c.age BETWEEN 25 AND 34 THEN '25-34 (Young Adult)'
        WHEN c.age BETWEEN 35 AND 44 THEN '35-44 (Adult)'
        ELSE '45+ (Senior)'
    END AS age_bracket,
    c.city AS home_city,
    c.province AS home_province,
    c.membership,
    c.registration_channel,
    c.preferred_payment,
    c.customer_status
FROM `food_delivery_analytics.dim_customers` AS c;
