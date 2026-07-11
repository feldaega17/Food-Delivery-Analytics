# SQL Scripts & BigQuery Repository (`sql/`)

This directory houses all SQL scripts, DDL (Data Definition Language) definitions, analytical queries, and data mart transformations executed against **Google BigQuery**.

## Directory Structure & Purpose
1. **[`sql/ddl/`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/sql/ddl/):** Contains schema definitions, table creation scripts (`CREATE TABLE`, `CREATE OR REPLACE VIEW`), partitioning/clustering configurations, and staging table DDLs.
2. **[`sql/queries/`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/sql/queries/):** Contains analytical SQL queries answering critical food delivery business questions (e.g., cohort retention, driver SLA fulfillment, customer segmentation, order basket analysis).
3. **[`sql/scripts/`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/sql/scripts/):** Contains automated SQL workflows, ETL/ELT procedures, data quality checks, and analytical transformation scripts orchestrated by Python pipelines.

## BigQuery SQL Best Practices
- **Standard SQL:** All queries strictly adhere to Google BigQuery Standard SQL dialect.
- **Cost & Performance Optimization:**
  - Always utilize `WHERE` clauses on partitioned columns (e.g., `order_date` or `created_at`).
  - Avoid `SELECT *` in production tables and analytical views; explicitly select required columns to minimize bytes processed and query costs.
- **Parametrization:** When integrated with Python scripts (`src/bigquery/`), queries should support dynamic date ranges and parameters (`@start_date`, `@end_date`).
