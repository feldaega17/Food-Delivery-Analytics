-- ==============================================================================
-- Google BigQuery Stored Procedure: sp_monitor_load_status.sql
-- Project: Food Delivery Business Analytics Platform
-- Purpose: Logs ingestion batch metadata into an audit log table `etl_load_log`
--          and provides operational monitoring across recent load cycles.
-- ==============================================================================

-- Provision the audit log table if it does not already exist
CREATE TABLE IF NOT EXISTS `food_delivery_analytics.etl_load_log` (
    log_id STRING NOT NULL OPTIONS(description="Unique UUID string for this ingestion batch log"),
    batch_timestamp TIMESTAMP NOT NULL OPTIONS(description="Exact UTC execution timestamp"),
    stage_name STRING OPTIONS(description="Pipeline stage (`e.g., DML_LOAD_FACT_ORDERS`)"),
    records_processed INT64 OPTIONS(description="Total records ingested or modified"),
    status STRING OPTIONS(description="Status string (`SUCCESS vs ERROR`)"),
    message STRING OPTIONS(description="Additional diagnostic message or error stack trace")
)
PARTITION BY DATE(batch_timestamp)
CLUSTER BY stage_name, status
OPTIONS(
    description="Operational Audit Log: Records historical DML ingestion batches, row counts, and error alerts."
);


CREATE OR REPLACE PROCEDURE `food_delivery_analytics.sp_monitor_load_status`(
    IN p_stage_name STRING,
    IN p_records_processed INT64,
    IN p_status STRING,
    IN p_message STRING
)
BEGIN
    DECLARE v_log_id STRING;
    SET v_log_id = GENERATE_UUID();

    -- Insert audit log record
    INSERT INTO `food_delivery_analytics.etl_load_log` (
        log_id,
        batch_timestamp,
        stage_name,
        records_processed,
        status,
        message
    )
    VALUES (
        v_log_id,
        CURRENT_TIMESTAMP(),
        p_stage_name,
        p_records_processed,
        p_status,
        p_message
    );

    -- Return recent load summary to caller
    SELECT 
        log_id,
        batch_timestamp,
        stage_name,
        records_processed,
        status,
        message
    FROM `food_delivery_analytics.etl_load_log`
    WHERE DATE(batch_timestamp) >= DATE_SUB(CURRENT_DATE(), INTERVAL 7 DAY)
    ORDER BY batch_timestamp DESC
    LIMIT 20;
END;
