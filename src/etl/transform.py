"""
Feature Engineering & Transformation Module (`src.etl.transform`)

Constructs high-value, analytics-ready features and dimensions across the cleaned
datasets. Enriches `orders` with temporal aggregations, meal time categorization,
AOV budget tiers, exact logistics duration math, profit margins, and late delivery flags.
"""

import logging
from typing import Dict
import numpy as np
import pandas as pd

logger = logging.getLogger("ETL.Transform")
logging.basicConfig(level=logging.INFO, format="%(asctime)s - [%(levelname)s] - %(name)s : %(message)s")


def assign_meal_time_window(hour: pd.Series) -> pd.Series:
    """
    Categorizes order hour into exact operational meal time windows (`BR-046`).
    """
    conditions = [
        (hour >= 7) & (hour < 11),
        (hour >= 11) & (hour <= 13),
        (hour > 13) & (hour < 17),
        (hour >= 17) & (hour <= 20),
        (hour > 20) | (hour < 7),
    ]
    choices = ["Breakfast", "Lunch", "Afternoon", "Dinner", "Night"]
    return pd.Series(np.select(conditions, choices, default="Night"), index=hour.index)


def assign_order_value_category(subtotal: pd.Series) -> pd.Series:
    """
    Classifies basket subtotal into exact consumer spending tiers (`BR-012, BR-088`).
    """
    conditions = [
        subtotal < 45000.0,
        (subtotal >= 45000.0) & (subtotal <= 90000.0),
        subtotal > 90000.0,
    ]
    choices = ["Budget (< Rp 45k)", "Mid-Tier (Rp 45k-90k)", "Premium (> Rp 90k)"]
    return pd.Series(np.select(conditions, choices, default="Mid-Tier (Rp 45k-90k)"), index=subtotal.index)


def transform_orders(df_orders: pd.DataFrame, df_customers: pd.DataFrame, df_branches: pd.DataFrame) -> pd.DataFrame:
    """
    Executes deep analytical transformations on the `orders` fact table.

    Args:
        df_orders (pd.DataFrame): Cleaned orders DataFrame.
        df_customers (pd.DataFrame): Cleaned customers DataFrame for segment enrichment.
        df_branches (pd.DataFrame): Cleaned branches DataFrame for commission rate lookups.

    Returns:
        pd.DataFrame: Transformed analytics-ready order fact table.
    """
    logger.info("Transforming 'orders' table with temporal, logistics, and financial feature engineering...")
    df = df_orders.copy()

    # 1. Temporal Feature Engineering from `order_timestamp`
    dt = df["order_timestamp"]
    df["order_year"] = dt.dt.year.astype("Int64")
    df["order_quarter"] = dt.dt.quarter.astype("Int64")
    df["order_month"] = dt.dt.month.astype("Int64")
    df["order_week"] = dt.dt.isocalendar().week.astype("Int64")
    df["order_weekday_num"] = (dt.dt.weekday + 1).astype("Int64")  # 1=Monday
    df["order_weekday_name"] = dt.dt.strftime("%A")
    df["is_weekend"] = df["order_weekday_num"].isin([6, 7])
    df["order_hour"] = dt.dt.hour.astype("Int64")
    df["meal_time_window"] = assign_meal_time_window(df["order_hour"].fillna(12))

    # 2. Basket & AOV Classifications
    df["order_value_category"] = assign_order_value_category(df["subtotal"])
    df["voucher_used_flag"] = df["promotion_id"].notnull() & (df["discount"] > 0)

    # 3. Customer Segment Enrichment
    if "customer_id" in df.columns and "customer_id" in df_customers.columns:
        cust_cols = ["customer_id"] + [c for c in ["membership", "customer_status"] if c not in df.columns and c in df_customers.columns]
        cust_sub = df_customers[cust_cols].drop_duplicates("customer_id")
        df = df.merge(cust_sub, on="customer_id", how="left")
        # Map or derive customer segment
        df["customer_segment"] = np.where(
            df.get("membership", "FREE_USER") == "VIP_SUBSCRIBER",
            "VIP Customer",
            np.where(df.get("customer_status", "Active") == "Hibernating", "Occasional Customer", "Regular Customer")
        )

    # 4. Logistics Fulfillment Duration Math (in minutes)
    df["preparation_duration_minutes"] = ((df["preparation_time"] - df["order_timestamp"]).dt.total_seconds() / 60.0).round(1)
    df["delivery_duration_minutes"] = ((df["delivery_time"] - df["pickup_time"]).dt.total_seconds() / 60.0).round(1)
    df["total_fulfillment_duration_minutes"] = ((df["completion_time"] - df["order_timestamp"]).dt.total_seconds() / 60.0).round(1)

    # Late delivery flag defined at > 45.0 minutes (`BR-098`)
    df["is_late_delivery"] = (df["total_fulfillment_duration_minutes"] > 45.0) & (df["order_status"] == "COMPLETED")

    # 5. Advanced Financial & Unit Margin Engineering (`BR-027` Commission Tier Lookups)
    # Commission Rate: Key Account (20%), Independent (25%), Cloud Kitchen (15%)
    if "branch_id" in df.columns and "branch_id" in df_branches.columns:
        branch_cols = ["branch_id"] + [c for c in ["restaurant_id", "branch_name"] if c not in df.columns and c in df_branches.columns]
        branch_sub = df_branches[branch_cols].drop_duplicates("branch_id")
        df = df.merge(branch_sub, on="branch_id", how="left")
        
        # Determine commission rate strictly by store type or brand number
        b_name = df["branch_name"] if "branch_name" in df.columns else pd.Series("Standard Store", index=df.index)
        r_id = df["restaurant_id"] if "restaurant_id" in df.columns else pd.Series("REST-1020", index=df.index)
        
        df["commission_rate_pct"] = np.where(
            b_name.astype(str).str.contains("Cloud Kitchen", case=False, na=False),
            0.15,
            np.where(
                r_id.astype(str).str.extract(r"(\d+)")[0].astype(float) <= 1015,
                0.20,
                0.25
            )
        )
    else:
        df["commission_rate_pct"] = 0.22

    # Net Platform Revenue = Subtotal * Commission + Delivery Fee - Platform Discounts
    df["merchant_commission_amount"] = (df["subtotal"] * df["commission_rate_pct"]).round(-2)
    df["net_platform_revenue"] = (df["merchant_commission_amount"] + df["delivery_fee"] - df["discount"]).round(-2)
    df["gross_profit_margin_pct"] = np.where(
        df["final_amount"] > 0,
        ((df["net_platform_revenue"] / df["final_amount"]) * 100.0).round(2),
        0.0
    )

    logger.info(f"-> Completed feature engineering on 'orders' (Transformed shape: {df.shape})")
    return df


def transform_all_datasets(datasets: Dict[str, pd.DataFrame]) -> Dict[str, pd.DataFrame]:
    """
    Orchestrates transformations across the enterprise data warehouse.

    Args:
        datasets (Dict[str, pd.DataFrame]): Cleaned datasets dictionary.

    Returns:
        Dict[str, pd.DataFrame]: Transformed datasets dictionary.
    """
    logger.info("=" * 60)
    logger.info("STARTING DATA TRANSFORMATION PIPELINE")
    logger.info("=" * 60)

    transformed_datasets = {}
    for table_name, df in datasets.items():
        if table_name == "orders":
            df_cust = datasets.get("customers", pd.DataFrame())
            df_branch = datasets.get("branches", pd.DataFrame())
            transformed_df = transform_orders(df, df_cust, df_branch)
        else:
            transformed_df = df.copy()
        transformed_datasets[table_name] = transformed_df

    logger.info("=" * 60)
    logger.info("ALL DATASETS TRANSFORMED SUCCESSFULLY")
    logger.info("=" * 60)
    return transformed_datasets


if __name__ == "__main__":
    from src.etl.extract import extract_all_raw_datasets
    from src.etl.clean import clean_all_datasets
    import os
    base_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    raw_data = extract_all_raw_datasets(raw_dir=os.path.join(base_dir, "data", "raw"))
    cleaned_data = clean_all_datasets(raw_data)
    transformed_data = transform_all_datasets(cleaned_data)
