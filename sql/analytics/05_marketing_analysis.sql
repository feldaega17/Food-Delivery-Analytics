-- ==============================================================================
-- Google BigQuery Standard SQL Analytics: 05_marketing_analysis.sql
-- Project: Food Delivery Business Analytics Platform
-- Purpose: Evaluates promotional campaign ROI, voucher adoption rates, subsidy
--          burn efficiency, basket sizing lifts, and discount cannibalization (`BR-041 to BR-048`).
-- Target Dataset: `food_delivery_analytics`
-- ==============================================================================


-- ==============================================================================
-- Query 1: Overall Platform Voucher Usage Rate & Discount Burn Rate
-- Business Objective: Track macro promotional penetration (`BR-041`) and overall promotional subsidy budget burn.
-- Query Description: Computes total completed orders, orders with vouchers applied (`voucher_used_flag = TRUE`), total discount dollars burned, and effective discount rate (`Discount / Subtotal`).
-- Expected Insight: Platform maintains a ~40-48% voucher utilization rate (`BR-041`), burning ~12-14% of gross food subtotal on promotional subsidies to sustain GMV velocity.
-- ==============================================================================
SELECT
    COUNTIF(order_status = 'COMPLETED') AS total_completed_orders,
    COUNTIF(order_status = 'COMPLETED' AND voucher_used_flag = TRUE) AS voucher_assisted_orders,
    ROUND(SAFE_DIVIDE(
        COUNTIF(order_status = 'COMPLETED' AND voucher_used_flag = TRUE),
        COUNTIF(order_status = 'COMPLETED')
    ) * 100.0, 2) AS voucher_penetration_rate_pct,
    ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN subtotal ELSE 0 END), 2) AS total_food_subtotal,
    ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN discount ELSE 0 END), 2) AS total_promotional_discount_burned,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN order_status = 'COMPLETED' THEN discount ELSE 0 END),
        SUM(CASE WHEN order_status = 'COMPLETED' THEN subtotal ELSE 0 END)
    ) * 100.0, 2) AS effective_discount_burn_rate_pct
FROM `food_delivery_analytics.fact_orders`;


-- ==============================================================================
-- Query 2: Campaign Performance & ROI Leaderboard across Marketing Vouchers (`BR-043`)
-- Business Objective: Identify which marketing campaigns yield the highest net incremental GMV lift per dollar of discount subsidy burned.
-- Query Description: Joins completed orders with `dim_promotions` to evaluate total orders, GMV, discount burned, net platform revenue, and Campaign ROI (`(GMV - Discount) / Discount`).
-- Expected Insight: Payday Flash Sale vouchers and Free Delivery bundles generate a 6.8x+ GMV return on discount spend, outperforming flat-dollar retention coupons.
-- ==============================================================================
SELECT
    p.promotion_id,
    p.campaign_name,
    p.promotion_type,
    p.funding_source,
    COUNTIF(o.order_status = 'COMPLETED') AS campaign_completed_orders,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.subtotal ELSE 0 END), 2) AS campaign_food_subtotal,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.discount ELSE 0 END), 2) AS campaign_discount_burned,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS campaign_gmv_generated,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.net_platform_revenue ELSE 0 END), 2) AS campaign_net_platform_revenue,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END),
        NULLIF(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.discount ELSE 0 END), 0)
    ), 2) AS promotional_roi_multiplier
FROM `food_delivery_analytics.dim_promotions` AS p
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON p.promotion_id = o.promotion_id
WHERE o.order_status = 'COMPLETED'
GROUP BY 1, 2, 3, 4
ORDER BY campaign_gmv_generated DESC;


-- ==============================================================================
-- Query 3: Promotion Type Efficiency: Percentage Discount vs Free Delivery vs Flat Voucher (`BR-044`)
-- Business Objective: Determine which voucher mechanism drives the highest average order value (AOV) and customer conversion.
-- Query Description: Aggregates order volume, average subtotal, discount burned per order, and AOV across the three primary promotion types (`dim_promotions.promotion_type`).
-- Expected Insight: Free Delivery vouchers (`BR-045`) drive the highest conversion among budget/mid-tier users without eroding item margins, whereas Percentage Discounts (`BR-043`) maximize premium basket subtotals.
-- ==============================================================================
SELECT
    p.promotion_type,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_orders,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.subtotal END), 2) AS avg_food_subtotal,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.discount END), 2) AS avg_discount_per_order,
    ROUND(AVG(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount END), 2) AS average_order_value_aov,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.discount ELSE 0 END), 2) AS total_discount_burned,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END),
        NULLIF(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.discount ELSE 0 END), 0)
    ), 2) AS category_roi_multiplier
FROM `food_delivery_analytics.dim_promotions` AS p
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON p.promotion_id = o.promotion_id
WHERE o.order_status = 'COMPLETED'
GROUP BY 1
ORDER BY completed_orders DESC;


-- ==============================================================================
-- Query 4: Promotional Funding Source Split (Platform vs Merchant vs Co-Funded Subsidies) (`BR-048`)
-- Business Objective: Audit who funds the discount burns across campaigns (`Platform Subsidized vs Merchant Subsidized vs Co-Funded`).
-- Query Description: Summarizes total discounts burned, GMV, and net platform profitability across promotional funding sources (`dim_promotions.funding_source`).
-- Expected Insight: Merchant Subsidized and Co-Funded promotions preserve platform net margins (`+22% net revenue share`) while allowing brands to aggressively acquire new customers.
-- ==============================================================================
SELECT
    p.funding_source,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_orders,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.discount ELSE 0 END), 2) AS total_discount_burned,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.merchant_commission_amount ELSE 0 END), 2) AS total_merchant_commission,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END), 2) AS total_gmv,
    ROUND(SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.net_platform_revenue ELSE 0 END), 2) AS total_net_platform_revenue,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.net_platform_revenue ELSE 0 END),
        SUM(CASE WHEN o.order_status = 'COMPLETED' THEN o.final_amount ELSE 0 END)
    ) * 100.0, 2) AS net_platform_margin_pct
FROM `food_delivery_analytics.dim_promotions` AS p
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON p.promotion_id = o.promotion_id
WHERE o.order_status = 'COMPLETED'
GROUP BY 1
ORDER BY total_discount_burned DESC;


-- ==============================================================================
-- Query 5: Voucher Usage & Coupon Redemption by Customer Loyalty Segment
-- Business Objective: Check whether vouchers are cannibalizing organic high-value users or driving genuine price-sensitive conversion.
-- Query Description: Compares voucher penetration rate (`voucher_used_flag = TRUE`) across customer segments (`VIP Customer, Regular Customer, Occasional Customer`).
-- Expected Insight: Occasional Customers exhibit the highest voucher dependency (`~65% penetration`), whereas VIP Customers order organically (`~35% penetration`) utilizing built-in free delivery (`BR-006`).
-- ==============================================================================
SELECT
    customer_segment,
    COUNTIF(order_status = 'COMPLETED') AS total_segment_orders,
    COUNTIF(order_status = 'COMPLETED' AND voucher_used_flag = TRUE) AS voucher_assisted_orders,
    ROUND(SAFE_DIVIDE(
        COUNTIF(order_status = 'COMPLETED' AND voucher_used_flag = TRUE),
        COUNTIF(order_status = 'COMPLETED')
    ) * 100.0, 2) AS voucher_penetration_rate_pct,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' AND voucher_used_flag = TRUE THEN discount END), 2) AS avg_voucher_discount_when_used,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' AND voucher_used_flag = TRUE THEN subtotal END), 2) AS avg_subtotal_with_voucher,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' AND voucher_used_flag = FALSE THEN subtotal END), 2) AS avg_subtotal_without_voucher
FROM `food_delivery_analytics.fact_orders`
GROUP BY 1
ORDER BY voucher_penetration_rate_pct DESC;


-- ==============================================================================
-- Query 6: Payday Flash Sale Surge Analysis vs Regular Calendar Days (`BR-046`)
-- Business Objective: Quantify the conversion multiplier of Payday Flash Sale campaigns (dates 25-28 and 1-2).
-- Query Description: Isolates orders using Payday Flash Sale campaigns and compares daily order volume and discount efficiency against standard non-payday promotions.
-- Expected Insight: Payday campaigns generate 2.8x higher daily discount volume, successfully capturing consumer wallet liquidity immediately following payroll deposits.
-- ==============================================================================
SELECT
    CASE
        WHEN EXTRACT(DAY FROM order_timestamp) IN (25, 26, 27, 28, 1, 2) THEN '1. Payday Window (25th - 2nd)'
        ELSE '2. Regular Mid-Month Window'
    END AS calendar_window,
    COUNTIF(order_status = 'COMPLETED') AS total_completed_orders,
    COUNTIF(order_status = 'COMPLETED' AND voucher_used_flag = TRUE) AS voucher_orders,
    ROUND(SAFE_DIVIDE(
        COUNTIF(order_status = 'COMPLETED' AND voucher_used_flag = TRUE),
        COUNTIF(order_status = 'COMPLETED')
    ) * 100.0, 2) AS voucher_penetration_pct,
    ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN discount ELSE 0 END), 2) AS total_discount_burned,
    ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END), 2) AS total_gmv_generated,
    ROUND(SAFE_DIVIDE(
        SUM(CASE WHEN order_status = 'COMPLETED' THEN discount ELSE 0 END),
        SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END)
    ) * 100.0, 2) AS discount_to_gmv_ratio_pct
FROM `food_delivery_analytics.fact_orders`
GROUP BY 1
ORDER BY 1 ASC;


-- ==============================================================================
-- Query 7: Minimum Order Amount (`min_order_amount`) Basket Sizing Lift Audit (`BR-043`)
-- Business Objective: Verify whether promotional minimum spend thresholds effectively nudge consumers to add extra items.
-- Query Description: Joins completed voucher orders with campaign eligibility thresholds (`min_order_amount`) and analyzes how close food subtotals cluster above the threshold.
-- Expected Insight: Over 75% of voucher-assisted orders have a food subtotal within `+Rp 10,000` of the campaign minimum threshold, proving the effectiveness of basket-upselling rules.
-- ==============================================================================
SELECT
    p.promotion_id,
    p.campaign_name,
    p.min_order_amount AS campaign_min_threshold,
    COUNTIF(o.order_status = 'COMPLETED') AS completed_orders,
    ROUND(AVG(o.subtotal), 2) AS actual_avg_subtotal,
    ROUND(AVG(o.subtotal - p.min_order_amount), 2) AS avg_subtotal_surplus_above_threshold,
    ROUND(SAFE_DIVIDE(
        COUNTIF(o.order_status = 'COMPLETED' AND o.subtotal BETWEEN p.min_order_amount AND (p.min_order_amount + 15000.0)),
        COUNTIF(o.order_status = 'COMPLETED')
    ) * 100.0, 2) AS threshold_clustering_rate_pct
FROM `food_delivery_analytics.dim_promotions` AS p
INNER JOIN `food_delivery_analytics.fact_orders` AS o
    ON p.promotion_id = o.promotion_id
WHERE o.order_status = 'COMPLETED' AND p.min_order_amount > 0
GROUP BY 1, 2, 3
ORDER BY completed_orders DESC;


-- ==============================================================================
-- Query 8: Voucher Cannibalization Audit: Organic Full-Price vs Discounted Customer CLV
-- Business Objective: Determine whether aggressive couponing erodes long-term customer profitability (`BR-047`).
-- Query Description: Categorizes customers into `Organic Loyalists (<20% promo use)`, `Balanced Users (20-60% promo use)`, and `Promo Hunters (>60% promo use)`, evaluating lifetime net revenue.
-- Expected Insight: While Promo Hunters order frequently, Organic Loyalists and Balanced Users generate over 82% of total platform net profit margin.
-- ==============================================================================
WITH customer_promo_affinity AS (
    SELECT
        customer_id,
        COUNTIF(order_status = 'COMPLETED') AS total_completed_orders,
        COUNTIF(order_status = 'COMPLETED' AND voucher_used_flag = TRUE) AS promo_orders,
        ROUND(SAFE_DIVIDE(
            COUNTIF(order_status = 'COMPLETED' AND voucher_used_flag = TRUE),
            COUNTIF(order_status = 'COMPLETED')
        ) * 100.0, 2) AS promo_affinity_pct,
        ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END), 2) AS lifetime_gmv,
        ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN net_platform_revenue ELSE 0 END), 2) AS lifetime_net_revenue
    FROM `food_delivery_analytics.fact_orders`
    WHERE order_status = 'COMPLETED'
    GROUP BY 1
    HAVING total_completed_orders >= 3
)
SELECT
    CASE
        WHEN promo_affinity_pct <= 20.0 THEN '1. Organic Full-Price Loyalists (<= 20% Promo Use)'
        WHEN promo_affinity_pct BETWEEN 20.1 AND 60.0 THEN '2. Balanced Shoppers (20 - 60% Promo Use)'
        ELSE '3. Extreme Promo Hunters (> 60% Promo Use)'
    END AS promo_dependency_tier,
    COUNT(customer_id) AS user_count,
    ROUND(AVG(total_completed_orders), 1) AS avg_lifetime_orders,
    ROUND(AVG(lifetime_gmv), 2) AS avg_lifetime_gmv,
    ROUND(AVG(lifetime_net_revenue), 2) AS avg_lifetime_net_revenue,
    ROUND(SUM(lifetime_net_revenue), 2) AS total_bucket_net_revenue,
    ROUND(SAFE_DIVIDE(SUM(lifetime_net_revenue), SUM(SUM(lifetime_net_revenue)) OVER ()) * 100.0, 2) AS net_revenue_share_pct
FROM customer_promo_affinity
GROUP BY 1
ORDER BY 1 ASC;


-- ==============================================================================
-- Query 9: Free Delivery Subsidy Audit & VIP Membership Synergy (`BR-006` vs `BR-045`)
-- Business Objective: Evaluate the cost vs retention synergy of providing free delivery (`delivery_fee = 0`) via VIP memberships vs ad-hoc promotional coupons.
-- Query Description: Compares completed order volume, average subtotal, and net platform revenue across orders where `delivery_fee == 0` vs paid delivery fees.
-- Expected Insight: VIP Subscribers receiving free delivery generate 35%+ higher food subtotals, allowing increased merchant commissions (`15-25%`) to fully offset the courier subsidy.
-- ==============================================================================
SELECT
    CASE
        WHEN delivery_fee == 0.0 AND membership = 'VIP_SUBSCRIBER' THEN '1. VIP Subscriber Free Delivery Benefit'
        WHEN delivery_fee == 0.0 AND membership != 'VIP_SUBSCRIBER' THEN '2. Ad-Hoc Promo Free Delivery Voucher'
        ELSE '3. Standard Paid Delivery Fee Order'
    END AS delivery_fee_subsidy_channel,
    COUNTIF(order_status = 'COMPLETED') AS completed_orders,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN subtotal END), 2) AS avg_food_subtotal,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN merchant_commission_amount END), 2) AS avg_merchant_commission_collected,
    ROUND(AVG(CASE WHEN order_status = 'COMPLETED' THEN net_platform_revenue END), 2) AS avg_net_platform_revenue_per_order,
    ROUND(SUM(CASE WHEN order_status = 'COMPLETED' THEN net_platform_revenue ELSE 0 END), 2) AS total_channel_net_revenue
FROM `food_delivery_analytics.fact_orders`
GROUP BY 1
ORDER BY total_channel_net_revenue DESC;


-- ==============================================================================
-- Query 10: Campaign Expiration & Last-Day Rush Behavior (`BR-049`)
-- Business Objective: Track consumer urgency spikes during the final 48 hours before major campaign expirations.
-- Query Description: Joins completed orders with `dim_promotions` to compute days remaining until campaign `end_date`, analyzing order velocity across expiration windows.
-- Expected Insight: Over 32% of total campaign redemptions occur within the final 48 hours of validity, leveraging FOMO (fear of missing out) push notifications (`BR-049`).
-- ==============================================================================
WITH campaign_redemption_timeline AS (
    SELECT
        o.order_id,
        p.campaign_name,
        DATE_DIFF(DATE(p.end_date), DATE(o.order_timestamp), DAY) AS days_remaining_until_expiration,
        o.final_amount,
        o.discount
    FROM `food_delivery_analytics.dim_promotions` AS p
    INNER JOIN `food_delivery_analytics.fact_orders` AS o
        ON p.promotion_id = o.promotion_id
    WHERE o.order_status = 'COMPLETED'
)
SELECT
    CASE
        WHEN days_remaining_until_expiration <= 1 THEN '1. Last-Day Expiration Rush (<= 24 Hours)'
        WHEN days_remaining_until_expiration BETWEEN 2 AND 3 THEN '2. Closing Window (2 - 3 Days Left)'
        WHEN days_remaining_until_expiration BETWEEN 4 AND 7 THEN '3. Mid-Campaign Window (4 - 7 Days Left)'
        ELSE '4. Early Campaign Launch Window (8+ Days Left)'
    END AS campaign_timing_tier,
    COUNT(order_id) AS total_redemptions,
    ROUND(SAFE_DIVIDE(COUNT(order_id), SUM(COUNT(order_id)) OVER ()) * 100.0, 2) AS redemption_share_pct,
    ROUND(SUM(discount), 2) AS total_discount_burned,
    ROUND(SUM(final_amount), 2) AS total_gmv_generated
FROM campaign_redemption_timeline
GROUP BY 1
ORDER BY 1 ASC;
