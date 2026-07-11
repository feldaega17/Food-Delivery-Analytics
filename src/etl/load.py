"""
Data Loading Module (`src.etl.load`)

Exports cleaned and transformed enterprise datasets directly into `data/processed/`
using columnar compressed Parquet storage (`Apache Arrow / PyArrow compatible`).
Logs output paths, record counts, and storage footprints.
"""

import logging
import os
from typing import Dict
import pandas as pd

logger = logging.getLogger("ETL.Load")
logging.basicConfig(level=logging.INFO, format="%(asctime)s - [%(levelname)s] - %(name)s : %(message)s")


def load_dataset(table_name: str, df: pd.DataFrame, processed_dir: str = "data/processed") -> str:
    """
    Saves a single DataFrame to `data/processed/` in Parquet format.

    Args:
        table_name (str): Name of the table.
        df (pd.DataFrame): Transformed dataset to save.
        processed_dir (str): Output directory path.

    Returns:
        str: Absolute filepath of the saved parquet file.
    """
    os.makedirs(processed_dir, exist_ok=True)
    filepath = os.path.join(processed_dir, f"{table_name}.parquet")

    logger.info(f"Loading '{table_name}' into Parquet storage ({df.shape[0]:,} rows, {df.shape[1]} cols)...")

    # Safety conversion for any remaining object columns before pyarrow serialization
    df_out = df.copy()
    for col in df_out.select_dtypes(include="object").columns:
        df_out[col] = df_out[col].astype(str)
        # Ensure literal strings representing missing are clean None/NaN
        df_out[col] = df_out[col].replace({"None": None, "nan": None, "pd.NA": None})

    try:
        df_out.to_parquet(filepath, engine="pyarrow", index=False, compression="snappy")
    except Exception as e:
        logger.warning(f"PyArrow parquet export failed on '{table_name}': {e}. Falling back to default parquet engine or CSV...")
        try:
            df_out.to_parquet(filepath, index=False)
        except Exception as e2:
            csv_path = os.path.join(processed_dir, f"{table_name}.csv")
            df_out.to_csv(csv_path, index=False)
            logger.warning(f"Exported '{table_name}' to CSV fallback at {csv_path}")
            return csv_path

    file_size_mb = os.path.getsize(filepath) / (1024 * 1024)
    logger.info(f"-> Successfully written '{table_name}' -> {filepath} | File Size: {file_size_mb:.2f} MB")
    return filepath


def load_all_datasets(datasets: Dict[str, pd.DataFrame], processed_dir: str = "data/processed") -> Dict[str, str]:
    """
    Orchestrates loading across all 8 enterprise tables.

    Args:
        datasets (Dict[str, pd.DataFrame]): Transformed datasets dictionary.
        processed_dir (str): Target output directory.

    Returns:
        Dict[str, str]: Dictionary mapping table names to their exported filepaths.
    """
    logger.info("=" * 60)
    logger.info("STARTING DATA LOAD PIPELINE (TARGET: Parquet Storage)")
    logger.info("=" * 60)

    output_paths = {}
    total_mb = 0.0

    for table_name, df in datasets.items():
        path = load_dataset(table_name, df, processed_dir=processed_dir)
        output_paths[table_name] = path
        if os.path.exists(path):
            total_mb += os.path.getsize(path) / (1024 * 1024)

    logger.info("=" * 60)
    logger.info(f"LOAD COMPLETE: All 8 datasets exported to {processed_dir} | Total Compressed Size: {total_mb:.2f} MB")
    logger.info("=" * 60)
    return output_paths


if __name__ == "__main__":
    from src.etl.extract import extract_all_raw_datasets
    from src.etl.clean import clean_all_datasets
    from src.etl.transform import transform_all_datasets
    base_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    raw_data = extract_all_raw_datasets(raw_dir=os.path.join(base_dir, "data", "raw"))
    clean_data = clean_all_datasets(raw_data)
    trans_data = transform_all_datasets(clean_data)
    load_all_datasets(trans_data, processed_dir=os.path.join(base_dir, "data", "processed"))
