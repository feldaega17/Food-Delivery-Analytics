# Source Code Package (`src/`)

This directory contains modular, production-ready Python source code supporting the **Food Delivery Business Analytics Platform**.

## Package Architecture
1. **[`src/preprocessing/`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/src/preprocessing/):** Modules for data ingestion, schema validation, data cleaning, and deduplication (`pandas` / `pyarrow`).
2. **[`src/feature_engineering/`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/src/feature_engineering/):** Modules for domain-specific feature derivation (e.g., driver SLA compliance metrics, user RFM scores, restaurant churn indicators).
3. **[`src/utils/`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/src/utils/):** Shared utilities for database connections (BigQuery SDK), environment variable parsing, and centralized logging.

## Development Standards
- All Python functions must include Google-style or NumPy-style docstrings and type hints.
- Code must adhere to PEP 8 style guidelines and pass `black` and `flake8` checks before commit.
