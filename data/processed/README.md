# Processed Data Directory (`data/processed/`)

This directory is designated for storing cleaned, aggregated, structured, and feature-engineered datasets generated from raw sources (`data/raw/`) or exported from Google BigQuery queries.

## Purpose & Usage
- **Intermediate Storage:** Stores intermediate CSV or Parquet outputs used for local Python exploratory data analysis (EDA), statistical testing, or visualization in Jupyter notebooks.
- **Reproducibility:** All data files saved here must be reproducible using the transformation scripts located in `src/` or SQL scripts located in `sql/`.
- **Git Exclusion:** Processed datasets (`*.csv`, `*.parquet`) are excluded from Git tracking via `.gitignore` to prevent repository bloat and ensure fast cloning. Only this `README.md` and `.gitkeep` are tracked.
