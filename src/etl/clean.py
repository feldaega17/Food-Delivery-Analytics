"""
Data Cleaning Module (`src.etl.clean`)

Applies production-grade cleaning rules to standardize column naming (`snake_case`),
convert native datetime schemas, strip whitespace, remove duplicates, normalize categorical
strings, and handle missing values across all 8 enterprise tables.
"""

import logging
import re
from typing import Dict
import numpy as np
import pandas as pd

logger = logging.getLogger("ETL.Clean")
logging.basicConfig(level=logging.INFO, format="%(asctime)s - [%(levelname)s] - %(name)s : %(message)s")


def to_snake_case(name: str) -> str:
    """
    Converts arbitrary column header strings into BigQuery-compliant `snake_case`.
    Examples:
        'Order ID' -> 'order_id'
        'Customer Rating' -> 'customer_rating'
        'Final Amount' -> 'final_amount'
    """
    s = re.sub(r"([a-z0-9])([A-Z])", r"\1_\2", name)
    s = re.sub(r"[^a-zA-Z0-9]+", "_", s)
    return s.lower().strip("_")


def clean_table(table_name: str, df: pd.DataFrame) -> pd.DataFrame:
    """
    Executes table-specific and universal cleaning transformations on `df`.

    Args:
        table_name (str): Name of the table.
        df (pd.DataFrame): Raw dataset.

    Returns:
        pd.DataFrame: Cleaned dataset with native data types and standardized naming.
    """
    logger.info(f"Cleaning dataset '{table_name}' (Initial shape: {df.shape})...")
    df_clean = df.copy()

    # 1. Standardize column headers to strict snake_case
    df_clean.columns = [to_snake_case(col) for col in df_clean.columns]

    # 2. Drop exact duplicate records if any exist
    init_rows = len(df_clean)
    df_clean = df_clean.drop_duplicates()
    dropped_dups = init_rows - len(df_clean)
    if dropped_dups > 0:
        logger.warning(f"-> Dropped {dropped_dups:,} duplicate rows in '{table_name}'")

    # 3. Strip whitespace across object columns
    obj_cols = df_clean.select_dtypes(include="object").columns
    for col in obj_cols:
        df_clean[col] = df_clean[col].astype(str).str.strip()
        # Replace literal string 'None' or 'nan' with true Python None / np.nan for clean parquet serialization
        df_clean[col] = df_clean[col].replace({"None": np.nan, "nan": np.nan, "": np.nan})

    # 4. Table-specific Datetime & Numeric conversions
    if table_name == "orders":
        # Datetime conversions
        dt_cols = ["order_timestamp", "preparation_time", "pickup_time", "delivery_time", "completion_time"]
        for col in dt_cols:
            if col in df_clean.columns:
                df_clean[col] = pd.to_datetime(df_clean[col], errors="coerce")

        # Ensure numeric financial columns are clean floats
        money_cols = ["subtotal", "discount", "tax", "delivery_fee", "final_amount", "customer_rating"]
        for col in money_cols:
            if col in df_clean.columns:
                df_clean[col] = pd.to_numeric(df_clean[col], errors="coerce")
                # Outlier / negative clipping safety check
                if col != "customer_rating":
                    df_clean[col] = df_clean[col].clip(lower=0.0)

        # Ensure boolean/categorical consistency
        if "holiday" in df_clean.columns:
            df_clean["holiday"] = df_clean["holiday"].astype(bool)

    elif table_name == "customers":
        if "first_order_date" in df_clean.columns:
            df_clean["first_order_date"] = pd.to_datetime(df_clean["first_order_date"], errors="coerce")
        if "age" in df_clean.columns:
            df_clean["age"] = pd.to_numeric(df_clean["age"], errors="coerce").fillna(29).astype(int)

    elif table_name == "calendar":
        if "date" in df_clean.columns:
            df_clean["date"] = pd.to_datetime(df_clean["date"], errors="coerce")
        bool_cols = ["weekend", "holiday", "ramadan", "christmas", "new_year"]
        for col in bool_cols:
            if col in df_clean.columns:
                df_clean[col] = df_clean[col].astype(bool)

    elif table_name == "promotions":
        for col in ["start_date", "end_date"]:
            if col in df_clean.columns:
                df_clean[col] = pd.to_datetime(df_clean[col], errors="coerce")
        if "is_active" in df_clean.columns:
            df_clean["is_active"] = df_clean["is_active"].astype(bool)

    elif table_name == "branches":
        if "opening_date" in df_clean.columns:
            df_clean["opening_date"] = pd.to_datetime(df_clean["opening_date"], errors="coerce")
        if "is_active" in df_clean.columns:
            df_clean["is_active"] = df_clean["is_active"].astype(bool)

    elif table_name == "menus":
        if "availability" in df_clean.columns:
            df_clean["availability"] = df_clean["availability"].astype(bool)
        for col in ["price", "cost"]:
            if col in df_clean.columns:
                df_clean[col] = pd.to_numeric(df_clean[col], errors="coerce").clip(lower=0.0)

    logger.info(f"-> Finished cleaning '{table_name}' (Final shape: {df_clean.shape})")
    return df_clean


def clean_all_datasets(datasets: Dict[str, pd.DataFrame]) -> Dict[str, pd.DataFrame]:
    """
    Orchestrates cleaning across all extracted tables.

    Args:
        datasets (Dict[str, pd.DataFrame]): Raw datasets dictionary.

    Returns:
        Dict[str, pd.DataFrame]: Cleaned datasets dictionary.
    """
    logger.info("=" * 60)
    logger.info("STARTING DATA CLEANING PIPELINE")
    logger.info("=" * 60)

    cleaned_datasets: Dict[str, pd.DataFrame] = {}
    for table_name, df in datasets.items():
        cleaned_df = clean_table(table_name, df)
        cleaned_datasets[table_name] = cleaned_df

    logger.info("=" * 60)
    logger.info("ALL 8 DATASETS CLEANED SUCCESSFULLY")
    logger.info("=" * 60)
    return cleaned_datasets


if __name__ == "__main__":
    from src.etl.extract import extract_all_raw_datasets
    base_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    raw_path = os.path.join(base_dir, "data", "raw")
    raw_data = extract_all_raw_datasets(raw_dir=raw_path)
    cleaned = clean_all_datasets(raw_data)
