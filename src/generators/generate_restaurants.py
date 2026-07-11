"""
Restaurants Dimension Generator (`src.generators.generate_restaurants`)

Generates 120 parent corporate restaurant brands and local independent food chains
operating across five major metropolitan zones in Indonesia.
Saves the dataset directly to `data/raw/restaurants.csv`.
"""

import os
import random
import pandas as pd
from faker import Faker

# Initialize Faker and deterministic seed
fake = Faker("id_ID")
Faker.seed(42)
random.seed(42)

CITIES_PROVINCES = [
    {"city": "Jakarta Core", "province": "DKI Jakarta", "weight": 0.45},
    {"city": "Surabaya", "province": "East Java", "weight": 0.20},
    {"city": "Bandung", "province": "West Java", "weight": 0.15},
    {"city": "Medan", "province": "North Sumatra", "weight": 0.12},
    {"city": "Denpasar", "province": "Bali", "weight": 0.08},
]

TOP_BRAND_TEMPLATES = [
    ("McDonald's Corporate", "McDonald's"),
    ("KFC Indonesia", "KFC"),
    ("Burger King Group", "Burger King"),
    ("Sushi Tei Indonesia", "Sushi Tei"),
    ("Kopi Kenangan Group", "Kopi Kenangan"),
    ("Chatime Indonesia", "Chatime"),
    ("Sate Khas Senayan Corp", "Sate Khas Senayan"),
    ("Bakmi GM Group", "Bakmi GM"),
    ("Solaria Group", "Solaria"),
    ("HokBen Corporate", "HokBen"),
    ("Dominos Pizza Group", "Dominos Pizza"),
    ("Pizza Hut Indonesia", "Pizza Hut"),
    ("Janji Jiwa Group", "Janji Jiwa"),
    ("Yoshinoya Indonesia", "Yoshinoya"),
    ("Marugame Udon Group", "Marugame Udon"),
]

LOCAL_CUISINE_SUFFIXES = [
    "Nasi Goreng Gila", "Ayam Geprek Bensu", "Martabak Pecenongan",
    "Bebek Sinjay", "Soto Betawi H. Ma'ruf", "Rawon Setan",
    "Bakso Boedjangan", "Mie Gacoan", "Seblak Jeletot", "Kopi Tuku",
]


def generate_restaurants_data(num_restaurants: int = 120) -> pd.DataFrame:
    """
    Generates synthetic corporate restaurant records.

    Args:
        num_restaurants (int): Total count of restaurant brands to generate.

    Returns:
        pd.DataFrame: Structured restaurants dimension dataset.
    """
    records = []

    # Unpack weighted cities
    cities = [item["city"] for item in CITIES_PROVINCES]
    provinces = [item["province"] for item in CITIES_PROVINCES]
    weights = [item["weight"] for item in CITIES_PROVINCES]

    for i in range(1, num_restaurants + 1):
        rest_id = f"REST-{1000 + i}"

        # First 15 are major national key account brands
        if i <= len(TOP_BRAND_TEMPLATES):
            rest_name, brand = TOP_BRAND_TEMPLATES[i - 1]
            opening_yr = random.randint(2010, 2018)
            avg_rating = round(random.uniform(4.5, 4.9), 2)
        else:
            # Remaining are regional favorites and local chains
            suffix = random.choice(LOCAL_CUISINE_SUFFIXES)
            city_idx = random.choices(range(len(cities)), weights=weights, k=1)[0]
            rest_name = f"{suffix} - {fake.company()}"
            brand = suffix
            opening_yr = random.randint(2017, 2024)
            avg_rating = round(random.uniform(3.8, 4.7), 2)

        # Select location (Key accounts HQ in Jakarta, regional chains distributed)
        if i <= len(TOP_BRAND_TEMPLATES):
            sel_city = "Jakarta Core"
            sel_province = "DKI Jakarta"
        else:
            city_idx = random.choices(range(len(cities)), weights=weights, k=1)[0]
            sel_city = cities[city_idx]
            sel_province = provinces[city_idx]

        records.append({
            "restaurant_id": rest_id,
            "restaurant_name": rest_name,
            "brand": brand,
            "city": sel_city,
            "province": sel_province,
            "opening_year": opening_yr,
            "average_rating": avg_rating,
        })

    df_restaurants = pd.DataFrame(records)
    return df_restaurants


def main():
    """
    Main execution routine for generating and saving restaurants CSV.
    """
    print("Initializing Restaurants dimension generation...")
    df_restaurants = generate_restaurants_data(num_restaurants=120)

    output_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "data", "raw"))
    os.makedirs(output_dir, exist_ok=True)
    output_path = os.path.join(output_dir, "restaurants.csv")

    df_restaurants.to_csv(output_path, index=False)
    print(f"Successfully generated {len(df_restaurants)} restaurant records -> {output_path}")


if __name__ == "__main__":
    main()
