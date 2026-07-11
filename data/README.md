# Data Management (`data/`)

This directory serves as the local data staging and storage layer for the **Food Delivery Business Analytics** portfolio project.

## Subdirectories Overview
1. **[`data/raw/`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/data/raw/README.md):** Holds immutable source data files (e.g., raw transactional logs, order histories, merchant catalogs).
2. **[`data/processed/`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/data/processed/README.md):** Holds cleaned, transformed, and aggregated data ready for downstream modeling, statistical analysis, and dashboard ingestion.

## Note on Version Control
Per data engineering best practices and security compliance, all large data files and potential PII (`*.csv`, `*.parquet`, `*.json`) are excluded from Git commits. Ensure your `.env` and service account credentials are configured correctly to query the ground-truth data directly from **Google BigQuery**.
