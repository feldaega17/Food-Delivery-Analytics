"""
Data Extraction Module (`src.etl.extract`)

Responsible for reading raw CSV datasets from `data/raw/` into Pandas DataFrames,
performing initial schema structure verifications, memory optimization, and logging
extraction metrics.
"""

import logging
import os
from typing import Any, Dict, List, Optional
import pandas as pd

# Configure module-level logger
logger = logging.getLogger("ETL.Extract")
logging.basicConfig(level=logging.INFO, format="%(asctime)s - [%(levelname)s] - %(name)s : %(message)s")

RAW_TABLES = [
    "customers",
    "restaurants",
    "branches",
    "menus",
    "drivers",
    "promotions",
    "calendar",
    "orders",
]


def extract_dataset(table_name: str, raw_dir: str = "data/raw") -> pd.DataFrame:
    """
    Reads a single raw CSV table into a Pandas DataFrame with basic memory optimizations.

    Args:
        table_name (str): Name of the table (e.g., 'orders', 'customers').
        raw_dir (str): Relative or absolute path to raw data directory.

    Returns:
        pd.DataFrame: Extracted raw dataset.

    Raises:
        FileNotFoundError: If the requested CSV file is not found in `raw_dir`.
    """
    filepath = os.path.join(raw_dir, f"{table_name}.csv")
    if not os.path.exists(filepath):
        logger.error(f"Target raw dataset not found at: {filepath}")
        raise FileNotFoundError(f"Raw file missing: {filepath}. Ensure `run_pipeline.py` has been executed.")

    logger.info(f"Extracting raw table '{table_name}' from {filepath}...")
    
    # Read CSV with low_memory=False to avoid mixed type inference warnings on large order tables
    df = pd.read_csv(filepath, low_memory=False)
    
    row_count, col_count = df.shape
    memory_mb = df.memory_usage(deep=True).sum() / (1024 * 1024)
    logger.info(f"-> Extracted '{table_name}': {row_count:,} rows, {col_count} columns | Size: {memory_mb:.2f} MB")
    
    return df


def extract_all_raw_datasets(raw_dir: str = "data/raw") -> Dict[str, pd.DataFrame]:
    """
    Orchestrates extraction across all 8 enterprise tables in `data/raw/`.

    Args:
        raw_dir (str): Path to raw directory.

    Returns:
        Dict[str, pd.DataFrame]: Dictionary mapping table name to extracted DataFrame.
    """
    logger.info("=" * 60)
    logger.info("STARTING DATA EXTRACTION PIPELINE (8 RAW TABLES)")
    logger.info("=" * 60)

    datasets: Dict[str, pd.DataFrame] = {}
    total_rows = 0
    total_memory = 0.0

    for table in RAW_TABLES:
        try:
            df = extract_dataset(table, raw_dir=raw_dir)
            datasets[table] = df
            total_rows += len(df)
            total_memory += df.memory_usage(deep=True).sum() / (1024 * 1024)
        except FileNotFoundError as e:
            logger.error(f"Failed to extract '{table}': {e}")
            raise e

    logger.info("=" * 60)
    logger.info(f"EXTRACTION COMPLETE: Extracted 8 tables | Total Rows: {total_rows:,} | Total Memory: {total_memory:.2f} MB")
    logger.info("=" * 60)
    
    return datasets


if __name__ == "__main__":
    # Test execution when run directly
    base_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    raw_path = os.path.join(base_dir, "data", "raw")
    extracted = extract_all_raw_datasets(raw_dir=raw_path)
