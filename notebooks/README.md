# Notebooks Directory (`notebooks/`)

This directory contains Jupyter notebooks (`.ipynb`) used for exploratory data analysis (EDA), data validation, prototyping analytics pipelines, and interactive business insights generation.

## Purpose & Organization
- **Exploratory Data Analysis (EDA):** Initial data exploration, profiling distributions of order values, delivery times, and customer churn metrics.
- **Prototyping:** Testing complex BigQuery SQL queries and Python data transformation logic (`pandas` / `pyarrow`) before refactoring them into production modules inside [`src/`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/src).
- **Statistical & Business Deep Dives:** Cohort analysis, RFM segmentation, merchant performance deep-dives, and driver SLA compliance modeling.

## Best Practices
- **Naming Convention:** Use clear, sequential, and descriptive filenames:
  - e.g., `01_eda_order_transactions.ipynb`
  - e.g., `02_customer_cohort_retention_analysis.ipynb`
  - e.g., `03_delivery_sla_and_logistics_performance.ipynb`
- **Clean Execution States:** Always restart the notebook kernel and run all cells sequentially (`Kernel -> Restart & Run All`) to verify reproducibility before committing.
- **Checkpoint Cleanliness:** `.ipynb_checkpoints/` directories are automatically ignored by Git.
