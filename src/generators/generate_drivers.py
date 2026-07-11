"""
Drivers Dimension Generator (`src.generators.generate_drivers`)

Generates 5,000 courier driver profiles operating across five operating cities.
Includes driver experience, vehicle type, star ratings, and online status.
Saves the dataset directly to `data/raw/drivers.csv`.
"""

import os
import random
import numpy as np
import pandas as pd
from faker import Faker

fake = Faker("id_ID")
Faker.seed(42)
random.seed(42)
np.random.seed(42)

CITIES = ["Jakarta Core", "Surabaya", "Bandung", "Medan", "Denpasar"]
CITY_WEIGHTS = [0.45, 0.20, 0.15, 0.12, 0.08]

VEHICLES = ["Motorcycle", "Car", "Bicycle / E-Bike"]
VEHICLE_WEIGHTS = [0.92, 0.06, 0.02]

STATUSES = ["Active", "Offline"]
STATUS_WEIGHTS = [0.82, 0.18]


def generate_drivers_data(num_drivers: int = 5000) -> pd.DataFrame:
    """
    Generates synthetic courier driver profile records.

    Args:
        num_drivers (int): Total count of driver profiles to generate.

    Returns:
        pd.DataFrame: Structured drivers dimension dataset.
    """
    cities = np.random.choice(CITIES, size=num_drivers, p=CITY_WEIGHTS)
    vehicles = np.random.choice(VEHICLES, size=num_drivers, p=VEHICLE_WEIGHTS)
    statuses = np.random.choice(STATUSES, size=num_drivers, p=STATUS_WEIGHTS)
    experience_months = np.random.randint(1, 61, size=num_drivers)

    # Ratings: Beta / skewed distribution where most drivers are 4.6 to 5.0
    ratings_raw = np.random.beta(a=12, b=1.5, size=num_drivers) * 4.0 + 1.0
    ratings = np.clip(np.round(ratings_raw, 2), 3.0, 5.0)

    records = []
    for i in range(num_drivers):
        driver_id = f"DRV-{900000 + i}"
        full_name = fake.name_male() if random.random() < 0.95 else fake.name_female()

        records.append({
            "driver_id": driver_id,
            "full_name": full_name,
            "experience_months": int(experience_months[i]),
            "experience_years": round(experience_months[i] / 12.0, 1),
            "vehicle": vehicles[i],
            "city": cities[i],
            "rating": ratings[i],
            "status": statuses[i],
        })

    df_drivers = pd.DataFrame(records)
    return df_drivers


def main():
    """
    Main execution routine for generating and saving drivers CSV.
    """
    print("Initializing Drivers dimension generation (5,000 couriers)...")
    df_drivers = generate_drivers_data(num_drivers=5000)

    output_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "data", "raw"))
    os.makedirs(output_dir, exist_ok=True)
    output_path = os.path.join(output_dir, "drivers.csv")

    df_drivers.to_csv(output_path, index=False)
    print(f"Successfully generated {len(df_drivers)} driver records -> {output_path}")


if __name__ == "__main__":
    main()
