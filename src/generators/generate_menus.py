"""
Menus Dimension Generator (`src.generators.generate_menus`)

Generates 800 menu items distributed across 8 primary culinary categories:
Chicken, Rice Bowl, Burger, Coffee, Tea, Dessert, Snack, and Healthy.
Includes pricing, cost of goods sold (COGS), target prep time, and stock availability.
Saves the dataset directly to `data/raw/menus.csv`.
"""

import os
import random
import pandas as pd

random.seed(42)

MENU_CATEGORIES = [
    "Chicken", "Rice Bowl", "Burger", "Coffee",
    "Tea", "Dessert", "Snack", "Healthy"
]

ITEM_NAME_TEMPLATES = {
    "Chicken": [
        "Crispy Fried Chicken (2 Pcs)", "Spicy Geprek Chicken Special",
        "Roasted Honey Soy Chicken", "Chicken Wings BBQ Sauce (6 Pcs)",
        "Korean Garlic Butter Fried Chicken", "Chicken Katsu Curry Meal"
    ],
    "Rice Bowl": [
        "Beef Bulgogi Rice Bowl", "Chicken Teriyaki Rice Bowl",
        "Salted Egg Chicken Rice Bowl", "Salmon Aburi Mentai Rice Bowl",
        "Spicy Tuna Mayo Rice Bowl", "Mushroom & Egg Gyudon Bowl"
    ],
    "Burger": [
        "Triple Double Cheeseburger", "Crispy Chicken Fillet Burger",
        "Smokey Beef Bacon BBQ Burger", "Spicy Jalapeno Beef Burger",
        "Classic American Burger", "Mushroom Swiss Melt Burger"
    ],
    "Coffee": [
        "Iced Aren Latte (Kopi Kenangan Special)", "Americano Iced / Hot",
        "Caramel Macchiato Iced", "Hazelnut Cappuccino Hot",
        "Cold Brew Oat Milk Latte", "Espresso Double Shot"
    ],
    "Tea": [
        "Roasted Milk Tea with Pearls", "Iced Lychee Sweet Tea",
        "Matcha Green Tea Latte", "Peach Oolong Iced Tea",
        "Lemon Grass Honey Tea", "Earl Grey Milk Tea"
    ],
    "Dessert": [
        "Belgian Dark Chocolate Lava Cake", "Matcha Tiramisu Slice",
        "Mango Sticky Rice Special", "Creme Brulee Egg Tart (2 Pcs)",
        "Strawberry Cheesecake Slice", "Churro Bites with Chocolate Dip"
    ],
    "Snack": [
        "Crispy French Fries Large", "Mozzarella Cheese Sticks (4 Pcs)",
        "Spicy Crispy Tofu & Mushroom", "Chicken Gyoza Crispy (5 Pcs)",
        "Onion Rings Crispy Batter", "Nachos with Melted Cheese & Salsa"
    ],
    "Healthy": [
        "Caesar Grilled Chicken Salad", "Quinoa Avocado Protein Bowl",
        "Smoked Salmon Poke Bowl", "Greek Salad with Feta & Olive",
        "Green Smoothie Detox Bowl", "Granola Berry Yoghurt Bowl"
    ]
}

CATEGORY_PRICE_RANGES = {
    "Chicken": (35000, 75000),
    "Rice Bowl": (38000, 85000),
    "Burger": (40000, 95000),
    "Coffee": (18000, 45000),
    "Tea": (15000, 38000),
    "Dessert": (25000, 60000),
    "Snack": (18000, 42000),
    "Healthy": (55000, 110000),
}


def generate_menus_data(num_menus: int = 800) -> pd.DataFrame:
    """
    Generates synthetic menu item records.

    Args:
        num_menus (int): Total count of menu SKU items to generate.

    Returns:
        pd.DataFrame: Structured menus dimension dataset.
    """
    raw_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "data", "raw"))
    rest_path = os.path.join(raw_dir, "restaurants.csv")

    if os.path.exists(rest_path):
        df_rest = pd.read_csv(rest_path)
        parent_rest_ids = df_rest["restaurant_id"].tolist()
    else:
        parent_rest_ids = [f"REST-{1000 + i}" for i in range(1, 121)]

    records = []

    for i in range(1, num_menus + 1):
        menu_id = f"MENU-{50000 + i}"
        rest_id = parent_rest_ids[(i - 1) % len(parent_rest_ids)]
        cat = MENU_CATEGORIES[(i - 1) % len(MENU_CATEGORIES)]

        # Select item name and customize slightly
        base_name = random.choice(ITEM_NAME_TEMPLATES[cat])
        variant = random.choice(["Regular", "Large", "Special", "Spicy", "Original"])
        item_name = f"{base_name} ({variant})"

        # Pricing math
        low_p, high_p = CATEGORY_PRICE_RANGES[cat]
        price = round(random.uniform(low_p, high_p) / 1000) * 1000.0  # Round to nearest 1000 IDR
        cogs_pct = random.uniform(0.40, 0.60)
        cost = round((price * cogs_pct) / 500) * 500.0

        # Prep time and stock availability
        if cat in ["Coffee", "Tea", "Snack"]:
            prep_time = random.choice([5, 8, 10])
        elif cat in ["Chicken", "Rice Bowl", "Burger"]:
            prep_time = random.choice([12, 15, 18, 20])
        else:
            prep_time = random.choice([10, 15])

        availability = random.choice([True, False]) if random.random() < 0.05 else True

        records.append({
            "menu_id": menu_id,
            "restaurant_id": rest_id,
            "item_name": item_name,
            "category": cat,
            "price": price,
            "cost": cost,
            "preparation_time": prep_time,
            "availability": availability,
        })

    df_menus = pd.DataFrame(records)
    return df_menus


def main():
    """
    Main execution routine for generating and saving menus CSV.
    """
    print("Initializing Menus dimension generation...")
    df_menus = generate_menus_data(num_menus=800)

    output_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "data", "raw"))
    os.makedirs(output_dir, exist_ok=True)
    output_path = os.path.join(output_dir, "menus.csv")

    df_menus.to_csv(output_path, index=False)
    print(f"Successfully generated {len(df_menus)} menu records -> {output_path}")


if __name__ == "__main__":
    main()
