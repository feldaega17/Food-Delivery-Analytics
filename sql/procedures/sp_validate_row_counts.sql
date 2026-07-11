-- ==============================================================================
-- Google BigQuery Stored Procedure: sp_validate_row_counts.sql
-- Project: Food Delivery Business Analytics Platform
-- Purpose: Validates that every warehouse table meets minimum data volume thresholds
--          after ETL ingestion. Raises exceptions if tables are truncated/empty.
-- ==============================================================================

CREATE OR REPLACE PROCEDURE `food_delivery_analytics.sp_validate_row_counts`()
BEGIN
    DECLARE cust_rows INT64;
    DECLARE rest_rows INT64;
    DECLARE branch_rows INT64;
    DECLARE menu_rows INT64;
    DECLARE driver_rows INT64;
    DECLARE promo_rows INT64;
    DECLARE cal_rows INT64;
    DECLARE order_rows INT64;

    -- Retrieve exact row counts from partition / metadata stats
    SET cust_rows = (SELECT COUNT(1) FROM `food_delivery_analytics.dim_customers`);
    SET rest_rows = (SELECT COUNT(1) FROM `food_delivery_analytics.dim_restaurants`);
    SET branch_rows = (SELECT COUNT(1) FROM `food_delivery_analytics.dim_branches`);
    SET menu_rows = (SELECT COUNT(1) FROM `food_delivery_analytics.dim_menus`);
    SET driver_rows = (SELECT COUNT(1) FROM `food_delivery_analytics.dim_drivers`);
    SET promo_rows = (SELECT COUNT(1) FROM `food_delivery_analytics.dim_promotions`);
    SET cal_rows = (SELECT COUNT(1) FROM `food_delivery_analytics.dim_calendar`);
    SET order_rows = (SELECT COUNT(1) FROM `food_delivery_analytics.fact_orders`);

    -- Assert exact minimum boundaries
    IF cust_rows < 1000 THEN
        RAISE USING MESSAGE = CONCAT('Validation Failed: dim_customers has critical low volume: ', CAST(cust_rows AS STRING));
    END IF;

    IF rest_rows < 10 THEN
        RAISE USING MESSAGE = CONCAT('Validation Failed: dim_restaurants has critical low volume: ', CAST(rest_rows AS STRING));
    END IF;

    IF branch_rows < 10 THEN
        RAISE USING MESSAGE = CONCAT('Validation Failed: dim_branches has critical low volume: ', CAST(branch_rows AS STRING));
    END IF;

    IF menu_rows < 50 THEN
        RAISE USING MESSAGE = CONCAT('Validation Failed: dim_menus has critical low volume: ', CAST(menu_rows AS STRING));
    END IF;

    IF driver_rows < 100 THEN
        RAISE USING MESSAGE = CONCAT('Validation Failed: dim_drivers has critical low volume: ', CAST(driver_rows AS STRING));
    END IF;

    IF promo_rows < 5 THEN
        RAISE USING MESSAGE = CONCAT('Validation Failed: dim_promotions has critical low volume: ', CAST(promo_rows AS STRING));
    END IF;

    IF cal_rows < 365 THEN
        RAISE USING MESSAGE = CONCAT('Validation Failed: dim_calendar covers less than 1 full year: ', CAST(cal_rows AS STRING));
    END IF;

    IF order_rows < 450000 THEN
        RAISE USING MESSAGE = CONCAT('Validation Failed: fact_orders is missing target volume (< 450,000 rows): ', CAST(order_rows AS STRING));
    END IF;

    SELECT 
        'PASS' AS validation_status,
        cust_rows AS customers_count,
        rest_rows AS restaurants_count,
        branch_rows AS branches_count,
        menu_rows AS menus_count,
        driver_rows AS drivers_count,
        promo_rows AS promotions_count,
        cal_rows AS calendar_count,
        order_rows AS fact_orders_count;
END;
