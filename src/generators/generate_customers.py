"""
Customers Dimension Generator (`src.generators.generate_customers`)

Generates approximately 50,000 synthetic customer profile records across five
major metropolitan cities. Includes demographic attributes, acquisition channels,
membership tiers, preferred payment instruments, and behavioral status.
Saves the dataset directly to `data/raw/customers.csv`.
"""

import os
import random
from datetime import date, timedelta
import numpy as np
import pandas as pd

random.seed(42)
np.random.seed(42)

CITIES_PROVINCES = [
    {"city": "Jakarta Core", "province": "DKI Jakarta", "weight": 0.45},
    {"city": "Surabaya", "province": "East Java", "weight": 0.20},
    {"city": "Bandung", "province": "West Java", "weight": 0.15},
    {"city": "Medan", "province": "North Sumatra", "weight": 0.12},
    {"city": "Denpasar", "province": "Bali", "weight": 0.08},
]

GENDERS = ["Female", "Male", "Non-Binary / Prefer not to say"]
GENDER_WEIGHTS = [0.51, 0.47, 0.02]

MEMBERSHIPS = ["FREE_USER", "VIP_SUBSCRIBER"]
MEMBERSHIP_WEIGHTS = [0.82, 0.18]

CHANNELS = ["Social Ads (Instagram/TikTok)", "Paid Search (Google/Apple)", "Organic / Word of Mouth", "Referral Program", "Corporate Promo"]
CHANNEL_WEIGHTS = [0.38, 0.24, 0.20, 0.12, 0.06]

PAYMENTS = ["GoPay/OVO E-Wallet", "Credit Card", "Cash on Delivery COD", "Bank Transfer"]
PAYMENT_WEIGHTS = [0.55, 0.25, 0.12, 0.08]

STATUSES = ["Active", "Hibernating", "Churned"]
STATUS_WEIGHTS = [0.54, 0.28, 0.18]


def generate_customers_data(num_customers: int = 50000) -> pd.DataFrame:
    """
    Generates synthetic customer profile records.

    Args:
        num_customers (int): Total count of customer profiles to generate.

    Returns:
        pd.DataFrame: Structured customers dimension dataset.
    """
    # Pre-generate vectorized random distributions for speed
    ages_raw = np.random.normal(loc=29.4, scale=7.8, size=num_customers)
    ages = np.clip(np.round(ages_raw), 18, 68).astype(int)

    cities = [item["city"] for item in CITIES_PROVINCES]
    provinces = [item["province"] for item in CITIES_PROVINCES]
    city_weights = [item["weight"] for item in CITIES_PROVINCES]

    city_indices = np.random.choice(range(len(cities)), size=num_customers, p=city_weights)
    genders = np.random.choice(GENDERS, size=num_customers, p=GENDER_WEIGHTS)
    memberships = np.random.choice(MEMBERSHIPS, size=num_customers, p=MEMBERSHIP_WEIGHTS)
    channels = np.random.choice(CHANNELS, size=num_customers, p=CHANNEL_WEIGHTS)
    payments = np.random.choice(PAYMENTS, size=num_customers, p=PAYMENT_WEIGHTS)
    statuses = np.random.choice(STATUSES, size=num_customers, p=STATUS_WEIGHTS)

    # First order / registration date distribution across 2024-01-01 to 2025-11-30 (~700 days)
    base_date = date(2024, 1, 1)
    day_offsets = np.random.randint(0, 700, size=num_customers)

    records = []
    for i in range(num_customers):
        cust_id = f"CUST-{1000000 + i}"
        first_dt = (base_date + timedelta(days=int(day_offsets[i]))).isoformat()
        idx = city_indices[i]

        records.append({
            "customer_id": cust_id,
            "first_order_date": first_dt,
            "gender": genders[i],
            "age": ages[i],
            "city": cities[idx],
            "province": provinces[idx],
            "membership": memberships[i],
            "registration_channel": channels[i],
            "preferred_payment": payments[i],
            "customer_status": statuses[i],
        })

    df_customers = pd.DataFrame(records)
    return df_customers


def main():
    """
    Main execution routine for generating and saving customers CSV.
    """
    print("Initializing Customers dimension generation (~50,000 profiles)...")
    df_customers = generate_customers_data(num_customers=50000)

    output_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "data", "raw"))
    os.makedirs(output_dir, exist_ok=True)
    output_path = os.path.join(output_dir, "customers.csv")

    df_customers.to_csv(output_path, index=False)
    print(f"Successfully generated {len(df_customers)} customer records -> {output_path}")


if __name__ == "__main__":
    main()
