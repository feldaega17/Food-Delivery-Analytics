"""
Promotions & Vouchers Dimension Generator (`src.generators.generate_promotions`)

Generates 50 realistic marketing campaigns, discount codes, cashback vouchers,
and free-delivery subsidies across diverse funding sources (Platform vs. Merchant).
Saves the dataset directly to `data/raw/promotions.csv`.
"""

import os
import random
from datetime import date, timedelta
import pandas as pd

# Set deterministic seed for reproducible portfolio dataset generation
random.seed(42)

PROMO_CAMPAIGNS = [
    "Welcome New User 50%",
    "Payday Flash Sale 40%",
    "Weekend Family Feasting",
    "Midnight Late Night Hunger",
    "Free Delivery Lunch Rush",
    "Ramadan Iftar Special Voucher",
    "Chinese New Year Prosperity Deal",
    "Independence Day Merdeka 17%",
    "Sultan Cashback Premium Treat",
    "Office Group Lunch Bundle Discount",
    "Rainy Days Hot Soup Delivery Free",
    "Coffee Break Afternoon Energizer",
    "Healthy Green Salad 20% Off",
    "Sushi Tei Partner Exclusive Promo",
    "Burger King Buy 1 Get 1 Subsidy",
]

PROMO_TYPES = ["Voucher", "Discount", "Cashback", "Free Delivery"]
FUNDING_SOURCES = ["Platform", "Merchant", "Co-funded"]


def generate_promotions_data(num_promotions: int = 50) -> pd.DataFrame:
    """
    Generates synthetic promotion and voucher campaign records.

    Args:
        num_promotions (int): Number of promotional records to create.

    Returns:
        pd.DataFrame: Structured promotions dimension dataset.
    """
    records = []
    base_date = date(2025, 1, 1)

    for i in range(1, num_promotions + 1):
        promo_id = f"PROMO-{2025000 + i}"
        campaign_base = random.choice(PROMO_CAMPAIGNS)
        promo_type = random.choices(
            PROMO_TYPES, weights=[0.35, 0.30, 0.15, 0.20], k=1
        )[0]

        # Determine realistic discount structure based on type
        if promo_type == "Voucher":
            discount_val = random.choice([20.0, 30.0, 40.0, 50.0])  # Percentage off
            max_discount = random.choice([25000.0, 40000.0, 50000.0])
            min_order = random.choice([50000.0, 75000.0, 100000.0])
        elif promo_type == "Discount":
            discount_val = random.choice([15.0, 25.0, 35.0])  # Percentage off
            max_discount = random.choice([20000.0, 35000.0])
            min_order = random.choice([40000.0, 60000.0])
        elif promo_type == "Cashback":
            discount_val = random.choice([10.0, 15.0, 20.0])  # Percentage cashback
            max_discount = random.choice([15000.0, 30000.0])
            min_order = random.choice([60000.0, 80000.0])
        else:  # Free Delivery
            discount_val = 100.0  # 100% off delivery fee
            max_discount = random.choice([12000.0, 18000.0, 25000.0])
            min_order = random.choice([35000.0, 50000.0])

        funding = random.choices(
            FUNDING_SOURCES, weights=[0.45, 0.25, 0.30], k=1
        )[0]

        # Start and end dates within calendar year 2025
        start_offset = random.randint(0, 300)
        duration_days = random.choice([7, 14, 30, 60])
        start_dt = base_date + timedelta(days=start_offset)
        end_dt = start_dt + timedelta(days=duration_days)
        is_active = random.choice([True, False]) if end_dt < date(2025, 12, 31) else True

        records.append({
            "promotion_id": promo_id,
            "campaign_name": f"{campaign_base} #{i}",
            "promotion_type": promo_type,
            "discount_value": discount_val,
            "max_discount_amount": max_discount,
            "min_order_amount": min_order,
            "funding_source": funding,
            "start_date": start_dt.isoformat(),
            "end_date": end_dt.isoformat(),
            "is_active": is_active,
        })

    df_promos = pd.DataFrame(records)
    return df_promos


def main():
    """
    Main execution routine for generating and saving promotions dimension CSV.
    """
    print("Initializing Promotions dimension generation...")
    df_promotions = generate_promotions_data(num_promotions=50)

    output_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "data", "raw"))
    os.makedirs(output_dir, exist_ok=True)
    output_path = os.path.join(output_dir, "promotions.csv")

    df_promotions.to_csv(output_path, index=False)
    print(f"Successfully generated {len(df_promotions)} promotion records -> {output_path}")


if __name__ == "__main__":
    main()
