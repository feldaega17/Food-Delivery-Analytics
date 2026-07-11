-- ==============================================================================
-- Google BigQuery Standard SQL Analytics: 01_sales_analysis.sql
-- Project: Food Delivery Business Analytics Platform (Hangry / GrabFood simulation)
-- Purpose: Answers critical executive questions regarding revenue trends, GMV growth,
--          geographical sales distribution, outlet/menu contribution, and basket sizing.
-- Target Dataset: `food_delivery_analytics`
-- ==============================================================================


-- ==============================================================================
-- Query 1: Monthly Revenue & GMV Growth Trend
-- Business Objective: Track monthly topline growth and platform monetization health.
-- Query Description: Aggregates Gross Merchandise Value (GMV), Net Platform Revenue,
--                    and completed order volume by month, calculating MoM growth rates.
-- Expected Insight: Identifies seasonal peaks (e.g., Ramadan / Payday months) and confirms
--                   whether revenue trajectory is outpacing volume growth via higher AOV.
-- ==============================================================================
WITH monthly_metrics AS (
    SELECT
        DATE_TRUNC(DATE(order_timestamp), MONTH) AS order_month,
        COUNTIF(order_status = 'COMPLETED') AS completed_orders,
        ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END), 2) AS gross_merchandise_value_gmv,
        ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN net_platform_revenue ELSE 0 END), 2) AS net_platform_revenue,
        ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN merchant_commission_amount ELSE 0 END), 2) AS merchant_commission_revenue
    FROM `food_delivery_analytics.fact_orders`
    GROUP BY 1
)
SELECT
    order_month,
    completed_orders,
    gross_merchandise_value_gmv,
    net_platform_revenue,
    merchant_commission_revenue,
    ROUND(SAFE_DIVIDE(
        gross_merchandise_value_gmv - LAG(gross_merchandise_value_gmv) OVER (ORDER BY order_month),
        LAG(gross_merchandise_value_gmv) OVER (ORDER BY order_month)
    ) * 100.0, 2) AS gmv_mom_growth_pct,
    ROUND(SAFE_DIVIDE(
        net_platform_revenue - LAG(net_platform_revenue) OVER (ORDER BY order_month),
        LAG(net_platform_revenue) OVER (ORDER BY order_month)
    ) * 100.0, 2) AS net_revenue_mom_growth_pct
FROM monthly_metrics
ORDER BY order_month ASC;


-- ==============================================================================
-- Query 2: Daily Revenue Trajectory & Day-of-Week Volatility
-- Business Objective: Monitor daily cash flow and operational demand pacing across weekdays vs weekends.
-- Query Description: Summarizes daily GMV, discounts, delivery fees, and net revenue, grouped by day name and weekend flag.
-- Expected Insight: Confirms the weekend surge phenomenon (+35-40% GMV on Sat/Sun) and payday spikes (dates 25-28).
-- ==============================================================================
SELECT
    DATE(order_timestamp) AS order_date,
    order_weekday_name,
    is_weekend,
    COUNTIF(order_status = 'COMPLETED') AS daily_completed_orders,
    ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN subtotal ELSE 0 END), 2) AS daily_food_subtotal,
    ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN discount ELSE 0 END), 2) AS daily_promotional_discount,
    ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN delivery_fee ELSE 0 END), 2) AS daily_delivery_fee,
    ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END), 2) AS daily_gmv,
    ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN net_platform_revenue ELSE 0 END), 2) AS daily_net_revenue
FROM `food_delivery_analytics.fact_orders`
GROUP BY 1, 2, 3
ORDER BY order_date DESC;


-- ==============================================================================
-- Query 3: Geographical Revenue Distribution by City & Province
-- Business Objective: Determine geographic concentration and regional revenue contribution.
-- Query Description: Joins completed orders with branch location dimensions to compute GMV, order volume, and AOV per city.
-- Expected Insight: Validates that Jakarta Core and Tier-1 urban centers contribute ~70% of total GMV (Pareto distribution).
-- ==============================================================================
SELECT
    b.province AS branch_province,
    b.city AS branch_city,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_orders,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS total_gmv,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.net_platform_revenue ELSE 0 END), 2) AS total_net_revenue,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END),
        COUNTIF(o.order_status = 'COMPLETED')
    ), 2) AS average_order_value_aov,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END),
        SUM(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END)) OVER ()
    ) * 100.0, 2) AS gmv_contribution_share_pct
FROM `food_delivery_analytics.fact_orders` AS o
INNER JOIN `food_delivery_analytics.dim_branches` AS b
    ON o.branch_id = b.branch_id
GROUP BY 1, 2
ORDER BY total_gmv DESC;


-- ==============================================================================
-- Query 4: Revenue & Profitability by Physical Branch / Outlet
-- Business Objective: Identify top-performing and underperforming branch kitchens.
-- Query Description: Ranks all branches by GMV, net platform revenue, and gross profit margin percentage.
-- Expected Insight: Highlights Cloud Kitchen outlets generating high unit margins due to lower overhead and faster SLA throughput.
-- ==============================================================================
SELECT
    b.branch_id,
    b.branch_name,
    r.brand AS corporate_brand,
    b.city AS branch_city,
    COUNTIF(o.order_status = 'COMPLETED') AS branch_completed_orders,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS branch_gmv,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.net_platform_revenue ELSE 0 END), 2) AS branch_net_revenue,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.net_platform_revenue ELSE 0 END),
        SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END)
    ) * 100.0, 2) AS branch_gross_profit_margin_pct
FROM `food_delivery_analytics.fact_orders` AS o
INNER JOIN `food_delivery_analytics.dim_branches` AS b
    ON o.branch_id = b.branch_id
INNER JOIN `food_delivery_analytics.dim_restaurants` AS r
    ON b.restaurant_id = r.restaurant_id
GROUP BY 1, 2, 3, 4
ORDER BY branch_gmv DESC
LIMIT 50;


-- ==============================================================================
-- Query 5: Revenue Contribution by Parent Restaurant Brand
-- Business Objective: Evaluate Key Account vs Independent brand revenue contribution.
-- Query Description: Aggregates total GMV, commission take rate, and order volume across corporate brand parents.
-- Expected Insight: Confirms that Top 15 Key Account corporate brands drive the vast majority of platform GMV and stable commission cash flows.
-- ==============================================================================
SELECT
    r.restaurant_id,
    r.restaurant_name,
    r.brand AS corporate_brand,
    COUNTIF(o.order_status = 'COMPLETED') AS brand_completed_orders,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS brand_gmv,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.merchant_commission_amount ELSE 0 END), 2) AS total_commission_revenue,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.commission_rate_pct END) * 100.0, 2) AS effective_take_rate_pct,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END),
        SUM(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END)) OVER ()
    ) * 100.0, 2) AS brand_gmv_share_pct
FROM `food_delivery_analytics.fact_orders` AS o
INNER JOIN `food_delivery_analytics.dim_restaurants` AS r
    ON o.restaurant_id = r.restaurant_id
GROUP BY 1, 2, 3
ORDER BY brand_gmv DESC;


-- ==============================================================================
-- Query 6: Top-Selling Menu SKUs & Revenue Drivers
-- Business Objective: Identify hero menu items that lead consumer basket conversion.
-- Query Description: Joins completed orders with menu catalog to calculate unit volume, gross revenue, and COGS margin per SKU.
-- Expected Insight: Signature Chicken Katsu Rice Bowls and lunchtime combo packages generate over 45% of total menu item revenue.
-- ==============================================================================
SELECT
    m.menu_id,
    m.item_name,
    m.category AS culinary_category,
    r.restaurant_name AS parent_brand,
    COUNTIF(o.order_status = 'COMPLETED') AS times_ordered_as_lead_sku,
    ROUND(AVG(m.price), 2) AS listed_unit_price,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.subtotal ELSE 0 END), 2) AS total_food_subtotal_generated,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN o.order_status = 'COMPLETED' THEN (o.subtotal - m.cost) ELSE 0 END),
        SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.subtotal ELSE 0 END)
    ) * 100.0, 2) AS estimated_cogs_gross_margin_pct
FROM `food_delivery_analytics.fact_orders` AS o
INNER JOIN `food_delivery_analytics.dim_menus` AS m
    ON o.menu_id = m.menu_id
INNER JOIN `food_delivery_analytics.dim_restaurants` AS r
    ON m.restaurant_id = r.restaurant_id
GROUP BY 1, 2, 3, 4
ORDER BY total_food_subtotal_generated DESC
LIMIT 50;


-- ==============================================================================
-- Query 7: Average Order Value (AOV) & Basket Size by Customer Segment
-- Business Objective: Quantify spending elasticity across customer loyalty tiers.
-- Query Description: Computes AOV, average food subtotal, and average discount per order broken down by customer segment and membership status.
-- Expected Insight: VIP Subscribers exhibit 40%+ higher AOV than Free Users, driven by larger basket sizes and free delivery incentives.
-- ==============================================================================
SELECT
    customer_segment,
    membership AS loyalty_tier,
    COUNTIF(order_status = 'COMPLETED') AS completed_orders,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN subtotal END), 2) AS avg_food_subtotal,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN discount END), 2) AS avg_discount_applied,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN delivery_fee END), 2) AS avg_delivery_fee_paid,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN final_amount END), 2) AS average_order_value_aov,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END),
        SUM(SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END)) OVER ()
    ) * 100.0, 2) AS gmv_share_by_segment_pct
FROM `food_delivery_analytics.fact_orders`
GROUP BY 1, 2
ORDER BY average_order_value_aov DESC;


-- ==============================================================================
-- Query 8: Revenue Distribution by Meal Time Window & Daypart
-- Business Objective: Align kitchen staffing and driver allocation with diurnal revenue peaks.
-- Query Description: Evaluates order volume, GMV, and AOV across the 5 daily operational windows (Breakfast, Lunch, Afternoon, Dinner, Night).
-- Expected Insight: Lunch (11:00-13:30) and Dinner (17:30-20:30) account for ~65% of daily GMV, with Dinner driving the highest AOV due to family sharing bundles.
-- ==============================================================================
SELECT
    meal_time_window,
    COUNTIF(order_status = 'COMPLETED') AS completed_orders,
    ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END), 2) AS time_window_gmv,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN final_amount END), 2) AS time_window_aov,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END),
        SUM(SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END)) OVER ()
    ) * 100.0, 2) AS time_window_gmv_share_pct
FROM `food_delivery_analytics.fact_orders`
GROUP BY 1
ORDER BY time_window_gmv DESC;


-- ==============================================================================
-- Query 9: Top Revenue Days & Payday Flash Sale Impact
-- Business Objective: Measure the revenue lift of payday windows (dates 25-28 and 1-2).
-- Query Description: Flags orders occurring during payday vs non-payday windows and compares daily average order volume, GMV, and voucher penetration.
-- Expected Insight: Payday windows generate a +25-35% daily GMV lift compared to mid-month lull periods, driven by higher voucher affinity.
-- ==============================================================================
WITH payday_classification AS (
    SELECT
        DATE(order_timestamp) AS order_date,
        CASE
            WHEN EXTRACT(DAY FROM order_timestamp) IN (25, 26, 27, 28, 1, 2) THEN 'Payday Window (25th-2nd)'
            ELSE 'Mid-Month Regular Window'
        END AS window_type,
        COUNTIF(order_status = 'COMPLETED') AS daily_completed_orders,
        ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END), 2) AS daily_gmv,
        ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN discount ELSE 0 END), 2) AS daily_discount
    FROM `food_delivery_analytics.fact_orders`
    GROUP BY 1, 2
)
SELECT
    window_type,
    COUNT(DISTINCT order_date) AS total_days_in_window,
    ROUND(AVG(daily_completed_orders), 0) AS avg_daily_completed_orders,
    ROUND(AVG(daily_gmv), 2) AS avg_daily_gmv,
    ROUND(AVG(daily_discount), 2) AS avg_daily_discount,
    ROUND(SAFE_DIVIDE(AVG(daily_discount), AVG(daily_gmv)) * 100.0, 2) AS effective_discount_rate_pct
FROM payday_classification
GROUP BY 1
ORDER BY avg_daily_gmv DESC;


-- ==============================================================================
-- Query 10: Revenue Contribution by Payment Gateway Method
-- Business Objective: Optimize payment gateway processing fee structures and consumer wallet subsidies.
-- Query Description: Evaluates GMV, transaction volume, and cancellation rates across E-Wallets (GoPay/OVO), Credit Cards, COD, and Bank Transfers.
-- Expected Insight: E-Wallets (GoPay/OVO) dominate over 70% of transactions with the lowest payment failure rate, while Cash on Delivery (COD) carries a higher user cancellation risk.
-- ==============================================================================
SELECT
    payment_method,
    COUNT(order_id) AS total_checkout_attempts,
    COUNTIF(order_status = 'COMPLETED') AS completed_transactions,
    ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END), 2) AS payment_method_gmv,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END),
        SUM(SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END)) OVER ()
    ) * 100.0, 2) AS gmv_share_pct,
    ROUND(SAFE_DIVIDE(
        COUNTIF(order_status = 'CANCELLED_PAYMENT_FAILED'),
        COUNT(order_id)
    ) * 100.0, 2) AS payment_failure_rate_pct
FROM `food_delivery_analytics.fact_orders`
GROUP BY 1
ORDER BY payment_method_gmv DESC;
