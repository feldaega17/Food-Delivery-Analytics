-- ==============================================================================
-- Google BigQuery DML Script: load_dim_promotions.sql
-- Purpose: Loads preprocessed Parquet marketing campaign/voucher records from GCS
--          into `food_delivery_analytics.dim_promotions`.
-- ==============================================================================

TRUNCATE TABLE `food_delivery_analytics.dim_promotions`;

LOAD DATA INTO `food_delivery_analytics.dim_promotions`
FROM FILES (
    format = 'PARQUET',
    uris = ['gs://<YOUR-GCS-BUCKET-NAME>/processed/promotions.parquet']
);
