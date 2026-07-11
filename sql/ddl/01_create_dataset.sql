-- ==============================================================================
-- Google BigQuery DDL Script: 01_create_dataset.sql
-- Project: Food Delivery Business Analytics Platform (similar to Hangry / GrabFood)
-- Purpose: Provisions the enterprise analytics dataset in Google BigQuery.
-- ==============================================================================

-- Create the primary enterprise data warehouse dataset
CREATE SCHEMA IF NOT EXISTS `food_delivery_analytics`
OPTIONS (
    location = 'asia-southeast2',  -- Jakarta region (adjust if using multi-region US/EU)
    description = 'Enterprise Analytics Data Warehouse for Food Delivery Operations, Sales, Logistics, and Customer Intelligence.'
);
