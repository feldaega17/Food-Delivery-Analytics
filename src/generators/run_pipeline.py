"""
Full Enterprise Synthetic Database Pipeline (`src.generators.run_pipeline`)

Orchestrates the complete generation of all seven dimension tables (`Customers`,
`Restaurants`, `Branches`, `Menus`, `Drivers`, `Promotions`, `Calendar`) followed
by the 500,000-row core transactional fact dataset (`Orders`).
"""

import time
from src.generators import (
    generate_calendar,
    generate_promotions,
    generate_restaurants,
    generate_branches,
    generate_menus,
    generate_customers,
    generate_drivers,
    generate_orders,
)


def run_full_pipeline():
    """
    Executes the complete 8-table enterprise synthetic database generation pipeline.
    """
    print("=" * 75)
    print("STARTING FULL ENTERPRISE DATA WAREHOUSE GENERATION PIPELINE (8 TABLES)")
    print("Target Directory: data/raw/")
    print("=" * 75)

    start_total = time.time()

    # Step 1: Calendar
    t0 = time.time()
    generate_calendar.main()
    print(f"-> [1/8] Completed Calendar in {time.time() - t0:.2f}s\n")

    # Step 2: Promotions
    t0 = time.time()
    generate_promotions.main()
    print(f"-> [2/8] Completed Promotions in {time.time() - t0:.2f}s\n")

    # Step 3: Restaurants
    t0 = time.time()
    generate_restaurants.main()
    print(f"-> [3/8] Completed Restaurants in {time.time() - t0:.2f}s\n")

    # Step 4: Branches
    t0 = time.time()
    generate_branches.main()
    print(f"-> [4/8] Completed Branches in {time.time() - t0:.2f}s\n")

    # Step 5: Menus
    t0 = time.time()
    generate_menus.main()
    print(f"-> [5/8] Completed Menus in {time.time() - t0:.2f}s\n")

    # Step 6: Customers (~50,000 records)
    t0 = time.time()
    generate_customers.main()
    print(f"-> [6/8] Completed Customers in {time.time() - t0:.2f}s\n")

    # Step 7: Drivers (5,000 records)
    t0 = time.time()
    generate_drivers.main()
    print(f"-> [7/8] Completed Drivers in {time.time() - t0:.2f}s\n")

    # Step 8: Orders (500,000 records)
    t0 = time.time()
    generate_orders.main()
    print(f"-> [8/8] Completed Orders in {time.time() - t0:.2f}s\n")

    total_duration = time.time() - start_total
    print("=" * 75)
    print(f"ALL 8 ENTERPRISE DATASETS SYNTHESIZED & EXPORTED IN {total_duration:.2f} SECONDS")
    print("=" * 75)


if __name__ == "__main__":
    run_full_pipeline()
