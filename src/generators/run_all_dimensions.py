"""
Master Dimension Generator Orchestrator (`src.generators.run_all_dimensions`)

Executes all seven dimension table generators sequentially in their proper
referential dependency order (`Calendar`, `Promotions`, `Restaurants`, `Branches`,
`Menus`, `Customers`, and `Drivers`). Ensures all CSV outputs exist inside `data/raw/`.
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
)


def run_all_generators():
    """
    Executes each dimension generator module sequentially and logs runtime metrics.
    """
    print("=" * 70)
    print("STARTING ENTERPRISE DIMENSION TABLE GENERATION PIPELINE")
    print("Target Directory: data/raw/")
    print("=" * 70)

    start_total = time.time()

    # Step 1: Calendar
    t0 = time.time()
    generate_calendar.main()
    print(f"-> Completed Calendar in {time.time() - t0:.2f}s\n")

    # Step 2: Promotions
    t0 = time.time()
    generate_promotions.main()
    print(f"-> Completed Promotions in {time.time() - t0:.2f}s\n")

    # Step 3: Restaurants (Parent to Branches)
    t0 = time.time()
    generate_restaurants.main()
    print(f"-> Completed Restaurants in {time.time() - t0:.2f}s\n")

    # Step 4: Branches (Child to Restaurants, Parent to Menus)
    t0 = time.time()
    generate_branches.main()
    print(f"-> Completed Branches in {time.time() - t0:.2f}s\n")

    # Step 5: Menus (Child to Branches/Restaurants)
    t0 = time.time()
    generate_menus.main()
    print(f"-> Completed Menus in {time.time() - t0:.2f}s\n")

    # Step 6: Customers (~50,000 records)
    t0 = time.time()
    generate_customers.main()
    print(f"-> Completed Customers in {time.time() - t0:.2f}s\n")

    # Step 7: Drivers (5,000 records)
    t0 = time.time()
    generate_drivers.main()
    print(f"-> Completed Drivers in {time.time() - t0:.2f}s\n")

    total_duration = time.time() - start_total
    print("=" * 70)
    print(f"ALL 7 DIMENSION TABLES GENERATED SUCCESSFULLY IN {total_duration:.2f} SECONDS")
    print("=" * 70)


if __name__ == "__main__":
    run_all_generators()
