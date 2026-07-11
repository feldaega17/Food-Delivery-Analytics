-- ==============================================================================
-- Google BigQuery DML Script: load_dim_calendar.sql
-- Purpose: Loads preprocessed Parquet calendar date dimension records from GCS
--          into `food_delivery_analytics.dim_calendar`.
-- ==============================================================================

TRUNCATE TABLE `food_delivery_analytics.dim_calendar`;

LOAD DATA INTO `food_delivery_analytics.dim_calendar`
FROM FILES (
    format = 'PARQUET',
    uris = ['gs://<YOUR-GCS-BUCKET-NAME>/processed/calendar.parquet']
);
