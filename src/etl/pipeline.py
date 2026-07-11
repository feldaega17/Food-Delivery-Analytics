"""
Master ETL Orchestration Pipeline (`src.etl.pipeline`)

Executes the complete, end-to-end Enterprise ETL workflow sequentially:
    Extract (`data/raw/`)
      ↓
    Validate (`reports/data_validation_report.html`)
      ↓
    Clean (`snake_case & schema standardizations`)
      ↓
    Transform (`Feature engineering & logistics KPIs`)
      ↓
    Load (`data/processed/*.parquet`)
"""

import logging
import os
import time
from typing import Dict

from src.etl.clean import clean_all_datasets
from src.etl.extract import extract_all_raw_datasets
from src.etl.load import load_all_datasets
from src.etl.transform import transform_all_datasets
from src.etl.validate import validate_all_datasets

# Configure pipeline logger
logger = logging.getLogger("ETL.Pipeline")
logging.basicConfig(level=logging.INFO, format="%(asctime)s - [%(levelname)s] - %(name)s : %(message)s")


def run_pipeline(
    raw_dir: str = "data/raw",
    processed_dir: str = "data/processed",
    report_path: str = "reports/data_validation_report.html",
) -> Dict[str, str]:
    """
    Executes the 5-stage ETL pipeline across all 8 enterprise tables.

    Args:
        raw_dir (str): Input raw CSV directory.
        processed_dir (str): Output Parquet directory.
        report_path (str): HTML data quality validation report path.

    Returns:
        Dict[str, str]: Map of table names to final exported Parquet filepaths.
    """
    start_total = time.time()
    logger.info("=" * 75)
    logger.info("STARTING ENTERPRISE FOOD DELIVERY ETL PIPELINE")
    logger.info("=" * 75)

    # 1. EXTRACT
    t0 = time.time()
    raw_datasets = extract_all_raw_datasets(raw_dir=raw_dir)
    extract_time = time.time() - t0
    logger.info(f"[STAGE 1 COMPLETE] Extract took {extract_time:.2f}s\n")

    # 2. VALIDATE
    t0 = time.time()
    validate_all_datasets(raw_datasets, report_path=report_path)
    validate_time = time.time() - t0
    logger.info(f"[STAGE 2 COMPLETE] Validate took {validate_time:.2f}s | Report: {report_path}\n")

    # 3. CLEAN
    t0 = time.time()
    cleaned_datasets = clean_all_datasets(raw_datasets)
    clean_time = time.time() - t0
    logger.info(f"[STAGE 3 COMPLETE] Clean took {clean_time:.2f}s\n")

    # 4. TRANSFORM
    t0 = time.time()
    transformed_datasets = transform_all_datasets(cleaned_datasets)
    transform_time = time.time() - t0
    logger.info(f"[STAGE 4 COMPLETE] Transform took {transform_time:.2f}s\n")

    # 5. LOAD
    t0 = time.time()
    output_paths = load_all_datasets(transformed_datasets, processed_dir=processed_dir)
    load_time = time.time() - t0
    logger.info(f"[STAGE 5 COMPLETE] Load took {load_time:.2f}s\n")

    total_time = time.time() - start_total
    logger.info("=" * 75)
    logger.info(f"ETL PIPELINE EXECUTED SUCCESSFULLY IN {total_time:.2f} SECONDS")
    logger.info(f"Outputs available in: {processed_dir}")
    logger.info(f"Quality Report available at: {report_path}")
    logger.info("=" * 75)

    return output_paths


def main():
    """
    CLI execution entry point.
    """
    base_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    raw_path = os.path.join(base_dir, "data", "raw")
    proc_path = os.path.join(base_dir, "data", "processed")
    rep_path = os.path.join(base_dir, "reports", "data_validation_report.html")

    run_pipeline(raw_dir=raw_path, processed_dir=proc_path, report_path=rep_path)


if __name__ == "__main__":
    main()
