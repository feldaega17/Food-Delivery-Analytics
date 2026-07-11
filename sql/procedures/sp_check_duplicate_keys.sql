-- ==============================================================================
-- Google BigQuery Stored Procedure: sp_check_duplicate_keys.sql
-- Project: Food Delivery Business Analytics Platform
-- Purpose: Scans primary keys across all 8 enterprise tables for duplicate records.
--          Raises an immediate exception if duplicate keys or data corruption exist.
-- ==============================================================================

CREATE OR REPLACE PROCEDURE `food_delivery_analytics.sp_check_duplicate_keys`()
BEGIN
    DECLARE cust_dups INT64;
    DECLARE rest_dups INT64;
    DECLARE branch_dups INT64;
    DECLARE menu_dups INT64;
    DECLARE driver_dups INT64;
    DECLARE promo_dups INT64;
    DECLARE cal_dups INT64;
    DECLARE order_dups INT64;

    -- Compute exact duplicate primary key counts
    SET cust_dups = (SELECT COUNT(1) FROM (SELECT customer_id FROM `food_delivery_analytics.dim_customers` GROUP BY customer_id HAVING COUNT(1) > 1));
    SET rest_dups = (SELECT COUNT(1) FROM (SELECT restaurant_id FROM `food_delivery_analytics.dim_restaurants` GROUP BY restaurant_id HAVING COUNT(1) > 1));
    SET branch_dups = (SELECT COUNT(1) FROM (SELECT branch_id FROM `food_delivery_analytics.dim_branches` GROUP BY branch_id HAVING COUNT(1) > 1));
    SET menu_dups = (SELECT COUNT(1) FROM (SELECT menu_id FROM `food_delivery_analytics.dim_menus` GROUP BY menu_id HAVING COUNT(1) > 1));
    SET driver_dups = (SELECT COUNT(1) FROM (SELECT driver_id FROM `food_delivery_analytics.dim_drivers` GROUP BY driver_id HAVING COUNT(1) > 1));
    SET promo_dups = (SELECT COUNT(1) FROM (SELECT promotion_id FROM `food_delivery_analytics.dim_promotions` GROUP BY promotion_id HAVING COUNT(1) > 1));
    SET cal_dups = (SELECT COUNT(1) FROM (SELECT date_key FROM `food_delivery_analytics.dim_calendar` GROUP BY date_key HAVING COUNT(1) > 1));
    SET order_dups = (SELECT COUNT(1) FROM (SELECT order_id FROM `food_delivery_analytics.fact_orders` GROUP BY order_id HAVING COUNT(1) > 1));

    -- Assert strict zero tolerance for primary key duplication
    IF cust_dups > 0 THEN
        RAISE USING MESSAGE = CONCAT('Integrity Violation: dim_customers has duplicate keys: ', CAST(cust_dups AS STRING));
    END IF;

    IF rest_dups > 0 THEN
        RAISE USING MESSAGE = CONCAT('Integrity Violation: dim_restaurants has duplicate keys: ', CAST(rest_dups AS STRING));
    END IF;

    IF branch_dups > 0 THEN
        RAISE USING MESSAGE = CONCAT('Integrity Violation: dim_branches has duplicate keys: ', CAST(branch_dups AS STRING));
    END IF;

    IF menu_dups > 0 THEN
        RAISE USING MESSAGE = CONCAT('Integrity Violation: dim_menus has duplicate keys: ', CAST(menu_dups AS STRING));
    END IF;

    IF driver_dups > 0 THEN
        RAISE USING MESSAGE = CONCAT('Integrity Violation: dim_drivers has duplicate keys: ', CAST(driver_dups AS STRING));
    END IF;

    IF promo_dups > 0 THEN
        RAISE USING MESSAGE = CONCAT('Integrity Violation: dim_promotions has duplicate keys: ', CAST(promo_dups AS STRING));
    END IF;

    IF cal_dups > 0 THEN
        RAISE USING MESSAGE = CONCAT('Integrity Violation: dim_calendar has duplicate keys: ', CAST(cal_dups AS STRING));
    END IF;

    IF order_dups > 0 THEN
        RAISE USING MESSAGE = CONCAT('Integrity Violation: fact_orders has duplicate order_id headers: ', CAST(order_dups AS STRING));
    END IF;

    SELECT 
        'PASS - 100% UNIQUE PRIMARY KEYS' AS check_result,
        0 AS total_duplicate_violations_found;
END;
