-- ==============================================================================
-- Google BigQuery Stored Procedure: sp_refresh_views.sql
-- Project: Food Delivery Business Analytics Platform
-- Purpose: Re-compiles / refreshes all business-ready analytical views to ensure
--          metadata consistency following DDL schema upgrades.
-- ==============================================================================

CREATE OR REPLACE PROCEDURE `food_delivery_analytics.sp_refresh_views`()
BEGIN
    DECLARE v_error_message STRING;

    BEGIN
        SELECT 'Executing view validation & refresh procedure...' AS status_message;

        -- Note: In BigQuery Standard SQL, standard views automatically reflect underlying table
        -- updates. This procedure serves as a compilation & metadata validation assertion
        -- ensuring zero broken dependencies or dropped columns across all 5 core views.

        -- 1. Validate Sales Summary View
        ASSERT (SELECT COUNT(*) FROM `food_delivery_analytics.vw_sales_summary` WHERE 1=0) >= 0
        AS 'View check failed: vw_sales_summary is invalid or broken.';

        -- 2. Validate Customer Summary View
        ASSERT (SELECT COUNT(*) FROM `food_delivery_analytics.vw_customer_summary` WHERE 1=0) >= 0
        AS 'View check failed: vw_customer_summary is invalid or broken.';

        -- 3. Validate Restaurant Summary View
        ASSERT (SELECT COUNT(*) FROM `food_delivery_analytics.vw_restaurant_summary` WHERE 1=0) >= 0
        AS 'View check failed: vw_restaurant_summary is invalid or broken.';

        -- 4. Validate Delivery Summary View
        ASSERT (SELECT COUNT(*) FROM `food_delivery_analytics.vw_delivery_summary` WHERE 1=0) >= 0
        AS 'View check failed: vw_delivery_summary is invalid or broken.';

        -- 5. Validate Daily KPI View
        ASSERT (SELECT COUNT(*) FROM `food_delivery_analytics.vw_daily_kpi` WHERE 1=0) >= 0
        AS 'View check failed: vw_daily_kpi is invalid or broken.';

        SELECT 'SUCCESS: All 5 analytical views refreshed & verified intact without errors.' AS status_message;

    EXCEPTION WHEN ERROR THEN
        SET v_error_message = @@error.message;
        RAISE USING MESSAGE = CONCAT('FAILED to refresh analytical views: ', v_error_message);
    END;
END;
