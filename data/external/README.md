# External Data Directory (`data/external/`)

This directory is designated for third-party datasets, enrichment data, lookup tables, or API dumps (e.g., public weather data, regional demographics, holiday calendars, or inflation indices) that complement the core food delivery transactional tables.

## Purpose & Usage
- **Contextual Enrichment:** Used during exploratory data analysis (`notebooks/`) or joined in BigQuery pipelines (`sql/analytics/`) to explain anomalies (e.g., order volume spikes during severe weather or public holidays).
- **Git Exclusion:** Per repository governance, large external data files (`*.csv`, `*.parquet`, `*.json`) are excluded from Git commits via `.gitignore`. Only this `README.md` and `.gitkeep` are tracked.
