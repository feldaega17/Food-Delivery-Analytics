# Raw Data Directory (`data/raw/`)

This directory is designated for storing raw, immutable, untransformed source datasets extracted from operational systems or external providers (e.g., CSV dumps, JSON event logs, or parquet files representing orders, merchants, driver logs, and customer sessions).

## Data Governance & Best Practices
- **Immutability:** Never overwrite or manually modify files stored in `data/raw/`. All data transformations must be performed programmatically via source code or BigQuery pipelines and saved to `data/processed/` or directly materialized in BigQuery tables.
- **Git Exclusion:** To keep the Git repository lightweight and secure, raw data files (`*.csv`, `*.json`, `*.parquet`) are ignored by `.gitignore`. Only this `README.md` and `.gitkeep` are tracked.
- **Security:** Ensure no PII (Personally Identifiable Information) or sensitive customer credentials are ever committed to version control.
