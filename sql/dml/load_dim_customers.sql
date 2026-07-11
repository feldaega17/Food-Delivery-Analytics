-- ==============================================================================
-- Google BigQuery DML Script: load_dim_customers.sql
-- Purpose: Loads preprocessed Parquet customer records from Google Cloud Storage
--          into `food_delivery_analytics.dim_customers`.
-- ==============================================================================

-- Truncate existing table cleanly before reload
TRUNCATE TABLE `food_delivery_analytics.dim_customers`;

-- Load Parquet data directly from Google Cloud Storage bucket
LOAD DATA INTO `food_delivery_analytics.dim_customers`
FROM FILES (
    format = 'PARQUET',
    uris = ['gs://<YOUR-GCS-BUCKET-NAME>/processed/customers.parquet']
);
