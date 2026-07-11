-- ==============================================================================
-- Google BigQuery DML Script: load_dim_menus.sql
-- Purpose: Loads preprocessed Parquet menu item/SKU records from Google Cloud Storage
--          into `food_delivery_analytics.dim_menus`.
-- ==============================================================================

TRUNCATE TABLE `food_delivery_analytics.dim_menus`;

LOAD DATA INTO `food_delivery_analytics.dim_menus`
FROM FILES (
    format = 'PARQUET',
    uris = ['gs://<YOUR-GCS-BUCKET-NAME>/processed/menus.parquet']
);
