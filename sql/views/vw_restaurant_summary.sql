-- ==============================================================================
-- Google BigQuery View: vw_restaurant_summary.sql
-- Project: Food Delivery Business Analytics Platform
-- Purpose: Exposes a clean, business-ready restaurant brand & kitchen branch hierarchy
--          joining physical outlet parameters with parent corporate brand metrics.
-- ==============================================================================

CREATE OR REPLACE VIEW `food_delivery_analytics.vw_restaurant_summary`
OPTIONS(
    description="Business-ready restaurant summary joining physical branch kitchens with parent corporate brand metadata, target SLAs, and operating hours."
) AS
SELECT
    r.restaurant_id,
    r.restaurant_name,
    r.brand AS corporate_brand,
    r.opening_year AS brand_partnership_year,
    r.average_rating AS brand_average_rating,
    b.branch_id,
    b.branch_name,
    b.city AS kitchen_city,
    b.province AS kitchen_province,
    b.latitude,
    b.longitude,
    b.opening_date AS branch_opening_date,
    b.seating_capacity,
    CASE
        WHEN b.seating_capacity == 0 OR b.branch_name LIKE '%Cloud Kitchen%' THEN 'Cloud Kitchen (Pure Delivery)'
        ELSE 'Hybrid Dine-in & Delivery'
    END AS kitchen_format,
    b.target_prep_time_minutes,
    b.operating_hours,
    b.is_active AS is_branch_active
FROM `food_delivery_analytics.dim_branches` AS b
INNER JOIN `food_delivery_analytics.dim_restaurants` AS r
    ON b.restaurant_id = r.restaurant_id;
