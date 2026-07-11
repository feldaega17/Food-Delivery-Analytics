-- ==============================================================================
-- Google BigQuery DML Script: load_dim_restaurants.sql
-- Purpose: Loads preprocessed Parquet restaurant brand records from Google Cloud Storage
--          into `food_delivery_analytics.dim_restaurants`.
-- ==============================================================================

TRUNCATE TABLE `food_delivery_analytics.dim_restaurants`;

LOAD DATA INTO `food_delivery_analytics.dim_restaurants`
FROM FILES (
    format = 'PARQUET',
    uris = ['gs://<YOUR-GCS-BUCKET-NAME>/processed/restaurants.parquet']
);
