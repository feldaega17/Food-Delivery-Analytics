# Google BigQuery Enterprise Data Warehouse Architecture & Deployment Guide

This document outlines the technical architecture, physical storage layout, DDL/DML provisioning scripts, partitioning/clustering strategies, and cost optimization best practices for deploying the **Food Delivery Business Analytics Platform** into Google BigQuery.

---

## 1. Enterprise Dataset Provisioning & Directory Architecture

### 1.1 Dataset Creation
The enterprise analytics platform resides within a dedicated Google BigQuery dataset named `food_delivery_analytics`. It is configured with regional storage guarantees (`asia-southeast2` - Jakarta) to comply with local data sovereignty requirements and minimize latency with regional application backends.

#### Provisioning via `bq` CLI command:
```bash
bq --location=asia-southeast2 mk \
  --dataset \
  --description="Enterprise Analytics Data Warehouse for Food Delivery Operations, Sales, Logistics, and Customer Intelligence." \
  your-gcp-project-id:food_delivery_analytics
```

#### Provisioning via DDL (`sql/ddl/01_create_dataset.sql`):
```sql
CREATE SCHEMA IF NOT EXISTS `food_delivery_analytics`
OPTIONS (
    location = 'asia-southeast2',
    description = 'Enterprise Analytics Data Warehouse for Food Delivery Operations, Sales, Logistics, and Customer Intelligence.'
);
```

### 1.2 SQL Repository Layout (`sql/`)
The SQL codebase is organized into four distinct, highly modular tiers:

```bash
sql/
├── ddl/
│   ├── 01_create_dataset.sql             # Provisions BigQuery dataset schema
│   ├── 02_create_dimension_tables.sql    # Provisions 7 dimension tables (`dim_customers`, `dim_restaurants`, etc.)
│   └── 03_create_fact_tables.sql         # Provisions core partitioned fact table `fact_orders` (46 columns)
├── dml/
│   ├── load_dim_customers.sql            # Loads customers.parquet from Google Cloud Storage
│   ├── load_dim_restaurants.sql          # Loads restaurants.parquet
│   ├── load_dim_branches.sql             # Loads branches.parquet
│   ├── load_dim_menus.sql                # Loads menus.parquet
│   ├── load_dim_drivers.sql              # Loads drivers.parquet
│   ├── load_dim_promotions.sql           # Loads promotions.parquet
│   ├── load_dim_calendar.sql             # Loads calendar.parquet
│   └── load_fact_orders.sql              # Loads orders.parquet (500,000+ records)
├── views/
│   ├── vw_sales_summary.sql              # Business-ready sales view joining orders, brands, and branches
│   ├── vw_customer_summary.sql           # Business-ready customer cohort & demographic summary
│   ├── vw_restaurant_summary.sql         # Business-ready kitchen branch & parent brand summary
│   ├── vw_delivery_summary.sql           # Business-ready fulfillment duration & courier tracking
│   └── vw_daily_kpi.sql                  # Business-ready daily executive KPI aggregated table
└── procedures/
    ├── sp_refresh_views.sql              # Validates view compilation and metadata integrity
    ├── sp_validate_row_counts.sql        # Asserts volume boundaries across all 8 tables
    ├── sp_check_duplicate_keys.sql       # Audits primary key uniqueness across dimension and fact tables
    └── sp_monitor_load_status.sql        # Writes batch ingestion metadata to `etl_load_log`
```

---

## 2. Ingestion & Loading Process (`data/processed/*.parquet -> BigQuery`)

### 2.1 Step 1: Stage Parquet Files in Google Cloud Storage (GCS)
Before executing DML load scripts, upload the compressed Parquet files from `data/processed/` to a secure GCS bucket using `gsutil` or the Google Cloud Console:

```bash
gsutil -m cp data/processed/*.parquet gs://<YOUR-GCS-BUCKET-NAME>/processed/
```

### 2.2 Step 2: Execute DML Load Scripts via BigQuery `LOAD DATA`
BigQuery natively ingests Parquet columnar files without requiring explicit data type conversions during the load phase, leveraging Apache Arrow schema preservation.

Example DML (`sql/dml/load_fact_orders.sql`):
```sql
TRUNCATE TABLE `food_delivery_analytics.fact_orders`;

LOAD DATA INTO `food_delivery_analytics.fact_orders`
FROM FILES (
    format = 'PARQUET',
    uris = ['gs://<YOUR-GCS-BUCKET-NAME>/processed/orders.parquet']
);
```

---

## 3. Storage Optimization: Partitioning Strategy

### 3.1 Why Partitioning?
In Google BigQuery, queries are billed based on the total bytes scanned (`$6.25 per TB scanned` on on-demand pricing). Without partitioning, scanning a 500,000-row (or multi-billion-row) fact table across a 2-year window consumes massive slot resources and incurs high financial costs even when the user only wants to analyze yesterday's performance.

### 3.2 Partition Design on `fact_orders`
We enforce **Daily Time-Unit Partitioning** on `fact_orders` using the `order_timestamp` column:

```sql
PARTITION BY DATE(order_timestamp)
```

#### Physical Impact of Partitioning:
- **Automatic Pruning:** When an analyst executes a query with a `WHERE order_timestamp >= '2025-04-01' AND order_timestamp < '2025-04-08'` clause, BigQuery physically skips scanning all partitions outside that 7-day window.
- **Cost Reduction:** Pruning from a 2-year dataset down to 7 days reduces bytes scanned and query billing by approximately **98.0%**.
- **Partition Granularity:** Daily partitioning creates ~730 partition buckets across our 2-year dataset (`2024-2025`), well within BigQuery's 4,000 partition quota per table without risking metadata overhead.

---

## 4. Performance Optimization: Clustering Strategy

### 4.1 Why Clustering?
While partitioning organizes data into daily physical directory folders, **Clustering** sorts and blocks data *within* each daily partition based on one to four high-cardinality filtering columns.

### 4.2 Clustering Design across the Data Warehouse

| Table Name | Clustering Columns | Analytical Rationale |
| :--- | :--- | :--- |
| **`fact_orders`** | `restaurant_id, branch_id, customer_id, order_status` | Analysts frequently filter fact data by a specific restaurant chain (`restaurant_id = 'REST-1004'`), investigate outlet performance (`branch_id = 'BR-20012'`), trace individual user journeys (`customer_id`), or isolate completed vs cancelled orders (`order_status = 'COMPLETED'`). |
| **`dim_customers`** | `city, membership, customer_status` | Optimizes marketing cohort segmentation queries filtering by geography (`city = 'Jakarta Core'`) and loyalty tier (`membership = 'VIP_SUBSCRIBER'`). |
| **`dim_branches`** | `restaurant_id, city, is_active` | Fast joins with parent brands and geographical filter pruning. |
| **`dim_menus`** | `restaurant_id, category, availability` | Speeds up item-level sales attachment queries grouped by food category. |
| **`dim_drivers`** | `city, vehicle, status` | Optimizes courier allocation analysis and regional fulfillment tracking. |

---

## 5. Enterprise Cost Optimization Best Practices

1. **Mandatory Partition Filters (`require_partition_filter = true`):**
   When deploying to production, enable `require_partition_filter = true` on `fact_orders`. This prevents analysts or BI tools (like Looker Studio) from accidentally executing unbounded full-table scans without a `WHERE DATE(order_timestamp) ...` predicate:
   ```sql
   ALTER TABLE `food_delivery_analytics.fact_orders`
   SET OPTIONS (require_partition_filter = true);
   ```

2. **Strict Column Selection (`Avoid SELECT *`):**
   BigQuery uses columnar storage (Capacitor format). Selecting all 46 columns in `fact_orders` scans 100% of the table's data footprint. Selecting only `order_id, order_timestamp, final_amount, net_platform_revenue` scans less than **10%** of the bytes, cutting query costs by >90%.

3. **Use Materialized Views for High-Frequency Dashboards:**
   While `vw_sales_summary` and `vw_daily_kpi` are standard views ("logical pointers"), downstream executive dashboards accessed by hundreds of users daily should be converted into **Materialized Views** (`CREATE MATERIALIZED VIEW ... AS SELECT ...`). BigQuery automatically caches aggregated results and incrementally updates only changed partitions, reducing slot consumption to near zero.

---

## 6. Verification & Automated Quality Monitoring

Once all tables and views are deployed, execute the validation stored procedures sequentially to verify warehouse integrity:

```sql
-- 1. Validate view compilation and metadata integrity
CALL `food_delivery_analytics.sp_refresh_views`();

-- 2. Assert minimum row volume thresholds across all 8 tables
CALL `food_delivery_analytics.sp_validate_row_counts`();

-- 3. Assert zero duplicate primary keys across the entire warehouse
CALL `food_delivery_analytics.sp_check_duplicate_keys`();
```

If all three procedures return `PASS`, the enterprise data warehouse is certified and ready for executive Looker Studio dashboard ingestion.
