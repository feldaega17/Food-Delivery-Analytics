"""
Branches Dimension Generator (`src.generators.generate_branches`)

Generates 350 physical restaurant branches and cloud kitchen hubs linked directly
to the 120 parent corporate restaurant brands. Includes GPS coordinates, capacity,
preparation time targets, and operating hours.
Saves the dataset directly to `data/raw/branches.csv`.
"""

import os
import random
from datetime import date, timedelta
import pandas as pd
from faker import Faker

fake = Faker("id_ID")
Faker.seed(42)
random.seed(42)

# Bounding boxes for realistic GPS coordinate generation by city
CITY_BOUNDING_BOXES = {
    "Jakarta Core": {"lat": (-6.26, -6.18), "lon": (106.78, 106.86), "province": "DKI Jakarta"},
    "Surabaya": {"lat": (-7.32, -7.24), "lon": (112.72, 112.78), "province": "East Java"},
    "Bandung": {"lat": (-6.94, -6.88), "lon": (107.58, 107.64), "province": "West Java"},
    "Medan": {"lat": (3.56, 3.62), "lon": (98.65, 98.71), "province": "North Sumatra"},
    "Denpasar": {"lat": (-8.68, -8.62), "lon": (115.20, 115.26), "province": "Bali"},
}

DISTRICT_NAMES = {
    "Jakarta Core": ["Senayan", "Sudirman", "Menteng", "Kemang", "Kelapa Gading", "PIK", "Kuningan"],
    "Surabaya": ["Gubeng", "Tegalsari", "Wonokromo", "Mulyorejo", "Sukolilo"],
    "Bandung": ["Dago", "Riau", "Cihampelas", "Setiabudi", "Buahbatu"],
    "Medan": {"Petisah": "Petisah", "Polonia": "Polonia", "Helvetia": "Helvetia", "Sunggal": "Sunggal"},
    "Denpasar": ["Sanur", "Teuku Umar", "Renon", "Sesetan", "Panjer"],
}

OPERATING_HOURS_OPTIONS = [
    ("STANDARD_ALL_DAY", "10:00 - 22:00"),
    ("LATE_NIGHT_24H", "00:00 - 23:59"),
    ("LUNCH_ONLY", "10:00 - 15:00"),
    ("DINNER_ONLY", "16:00 - 23:00"),
]


def generate_branches_data(num_branches: int = 350) -> pd.DataFrame:
    """
    Generates synthetic physical restaurant branch records.

    Args:
        num_branches (int): Total count of branch locations to generate.

    Returns:
        pd.DataFrame: Structured branches dimension dataset.
    """
    # Load parent restaurants to ensure exact referential integrity if available
    raw_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "data", "raw"))
    rest_path = os.path.join(raw_dir, "restaurants.csv")

    if os.path.exists(rest_path):
        df_rest = pd.read_csv(rest_path)
        parent_restaurants = df_rest.to_dict("records")
    else:
        # Fallback parent generation if run standalone before restaurants
        parent_restaurants = [
            {"restaurant_id": f"REST-{1000 + i}", "brand": f"Brand #{i}", "city": "Jakarta Core"}
            for i in range(1, 121)
        ]

    records = []
    base_date = date(2020, 1, 1)
    cities_list = list(CITY_BOUNDING_BOXES.keys())

    # Ensure every parent restaurant gets at least 1 branch first
    branch_count = 0
    for parent in parent_restaurants:
        branch_count += 1
        records.append(_create_single_branch(branch_count, parent))

    # Allocate remaining branches across parent restaurants (Key accounts get more)
    while branch_count < num_branches:
        branch_count += 1
        # 40% chance to assign to top 15 key account brands if available
        if random.random() < 0.40 and len(parent_restaurants) >= 15:
            parent = random.choice(parent_restaurants[:15])
        else:
            parent = random.choice(parent_restaurants)

        records.append(_create_single_branch(branch_count, parent))

    df_branches = pd.DataFrame(records)
    return df_branches


def _create_single_branch(branch_idx: int, parent_rest: dict) -> dict:
    """
    Helper function to construct a single branch dictionary record.
    """
    branch_id = f"BR-{20000 + branch_idx}"
    rest_id = parent_rest["restaurant_id"]
    brand = parent_rest.get("brand", "Branch")

    # City assignment: Key accounts expand to all cities, local brands stay near HQ
    if int(rest_id.split("-")[1]) <= 1015:  # Top key accounts
        sel_city = random.choice(list(CITY_BOUNDING_BOXES.keys()))
    else:
        sel_city = parent_rest.get("city", random.choice(list(CITY_BOUNDING_BOXES.keys())))

    bbox = CITY_BOUNDING_BOXES[sel_city]
    lat = round(random.uniform(bbox["lat"][0], bbox["lat"][1]), 6)
    lon = round(random.uniform(bbox["lon"][0], bbox["lon"][1]), 6)

    # District name
    districts = DISTRICT_NAMES.get(sel_city, ["Central"])
    if isinstance(districts, dict):
        districts = list(districts.keys())
    district = random.choice(districts)
    branch_name = f"{brand} - {district}"

    # Store type & capacity
    is_cloud_kitchen = random.random() < 0.25
    if is_cloud_kitchen:
        seating = 0
        branch_name = f"{brand} [Cloud Kitchen {district}]"
    else:
        seating = random.randint(24, 120)

    prep_time = random.choice([10, 15, 20, 25])
    op_type, op_str = random.choices(
        OPERATING_HOURS_OPTIONS, weights=[0.68, 0.18, 0.08, 0.06], k=1
    )[0]

    open_dt = date(2020, 1, 1) + timedelta(days=random.randint(0, 1600))
    is_active = random.choice([True, False]) if random.random() < 0.05 else True

    return {
        "branch_id": branch_id,
        "restaurant_id": rest_id,
        "branch_name": branch_name,
        "city": sel_city,
        "province": bbox["province"],
        "latitude": lat,
        "longitude": lon,
        "opening_date": open_dt.isoformat(),
        "seating_capacity": seating,
        "target_prep_time_minutes": prep_time,
        "operating_hours": op_str,
        "is_active": is_active,
    }


def main():
    """
    Main execution routine for generating and saving branches CSV.
    """
    print("Initializing Branches dimension generation...")
    df_branches = generate_branches_data(num_branches=350)

    output_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "data", "raw"))
    os.makedirs(output_dir, exist_ok=True)
    output_path = os.path.join(output_dir, "branches.csv")

    df_branches.to_csv(output_path, index=False)
    print(f"Successfully generated {len(df_branches)} branch records -> {output_path}")


if __name__ == "__main__":
    main()
