-- ==============================================================================
-- Google BigQuery View: vw_sales_summary.sql
-- Project: Food Delivery Business Analytics Platform
-- Purpose: Exposes a clean, business-ready sales summary joining order headers
--          with branch, restaurant brand, menu item, and promotional metadata.
--          (Ready for downstream executive dashboards without analytical aggregation).
-- ==============================================================================

CREATE OR REPLACE VIEW `food_delivery_analytics.vw_sales_summary`
OPTIONS(
    description="Business-ready sales summary view joining order transactions with parent restaurant brand, physical branch details, lead menu SKU, and applied promotion campaigns."
) AS
SELECT
    o.order_id,
    o.order_timestamp,
    DATE(o.order_timestamp) AS order_date,
    o.order_year,
    o.order_quarter,
    o.order_month,
    o.order_week,
    o.order_weekday_name,
    o.is_weekend,
    o.order_hour,
    o.meal_time_window,
    o.customer_id,
    o.customer_segment,
    o.membership AS customer_membership,
    r.restaurant_id,
    r.restaurant_name,
    r.brand AS restaurant_brand,
    b.branch_id,
    b.branch_name,
    b.city AS branch_city,
    b.province AS branch_province,
    m.menu_id,
    m.item_name,
    m.category AS menu_category,
    o.promotion_id,
    p.campaign_name,
    p.promotion_type,
    o.subtotal,
    o.discount,
    o.tax,
    o.delivery_fee,
    o.final_amount,
    o.payment_method,
    o.order_status,
    o.customer_rating,
    o.voucher_used_flag,
    o.commission_rate_pct,
    o.merchant_commission_amount,
    o.net_platform_revenue,
    o.gross_profit_margin_pct
FROM `food_delivery_analytics.fact_orders` AS o
LEFT JOIN `food_delivery_analytics.dim_restaurants` AS r
    ON o.restaurant_id = r.restaurant_id
LEFT JOIN `food_delivery_analytics.dim_branches` AS b
    ON o.branch_id = b.branch_id
LEFT JOIN `food_delivery_analytics.dim_menus` AS m
    ON o.menu_id = m.menu_id
LEFT JOIN `food_delivery_analytics.dim_promotions` AS p
    ON o.promotion_id = p.promotion_id;
