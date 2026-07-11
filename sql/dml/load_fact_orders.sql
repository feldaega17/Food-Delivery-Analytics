-- ==============================================================================
-- Google BigQuery DML Script: load_fact_orders.sql
-- Purpose: Loads preprocessed Parquet transaction records (`500,000+ orders`)
--          into the partitioned & clustered fact table `fact_orders`.
-- ==============================================================================

TRUNCATE TABLE `food_delivery_analytics.fact_orders`;

LOAD DATA INTO `food_delivery_analytics.fact_orders`
FROM FILES (
    format = 'PARQUET',
    uris = ['gs://<YOUR-GCS-BUCKET-NAME>/processed/orders.parquet']
);
