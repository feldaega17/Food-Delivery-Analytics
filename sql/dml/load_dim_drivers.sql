-- ==============================================================================
-- Google BigQuery DML Script: load_dim_drivers.sql
-- Purpose: Loads preprocessed Parquet delivery driver records from Google Cloud Storage
--          into `food_delivery_analytics.dim_drivers`.
-- ==============================================================================

TRUNCATE TABLE `food_delivery_analytics.dim_drivers`;

LOAD DATA INTO `food_delivery_analytics.dim_drivers`
FROM FILES (
    format = 'PARQUET',
    uris = ['gs://<YOUR-GCS-BUCKET-NAME>/processed/drivers.parquet']
);
