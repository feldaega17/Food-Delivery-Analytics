-- ==============================================================================
-- Google BigQuery DML Script: load_dim_branches.sql
-- Purpose: Loads preprocessed Parquet branch/outlet records from Google Cloud Storage
--          into `food_delivery_analytics.dim_branches`.
-- ==============================================================================

TRUNCATE TABLE `food_delivery_analytics.dim_branches`;

LOAD DATA INTO `food_delivery_analytics.dim_branches`
FROM FILES (
    format = 'PARQUET',
    uris = ['gs://<YOUR-GCS-BUCKET-NAME>/processed/branches.parquet']
);
