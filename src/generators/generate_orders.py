"""
Orders Transactional Generator (`src.generators.generate_orders`)

Generates 500,000 realistic end-to-end food delivery transaction records (`data/raw/orders.csv`)
by integrating the existing dimension tables (`Customers`, `Restaurants`, `Branches`,
`Menus`, `Drivers`, `Promotions`, `Calendar`) with the simulation engine
(`src.simulation.business_rules`).

Enforces 100% referential integrity, logical chronological timestamps, Pareto 80/20
popularity curves, weather friction, cancellation root causes, and CSAT star ratings.
"""

import math
import os
import random
import time
from datetime import datetime, timedelta
from typing import Any, Dict, List, Optional, Tuple, Union
import numpy as np
import pandas as pd

from src.simulation.business_rules import (
    calculate_cancellation_probability_and_status,
    calculate_delivery_duration_and_delay,
    calculate_promotion_effectiveness_lift,
    calculate_weather_adjustments,
    generate_order_star_rating,
    get_customer_ordering_probability,
    get_membership_behavior_adjustments,
    get_menu_popularity_weights,
    get_peak_hour_multiplier,
    get_restaurant_popularity_weights,
    get_voucher_usage_probability,
    sample_order_timestamp_in_day,
)

# Set deterministic random seeds for exactly reproducible synthetic data
random.seed(42)
np.random.seed(42)


def load_dimension_tables(data_dir: str) -> Dict[str, pd.DataFrame]:
    """
    Loads all seven previously generated dimension tables from `data/raw/`.

    Args:
        data_dir (str): Absolute path to the raw data directory.

    Returns:
        Dict[str, pd.DataFrame]: Dictionary mapping table names to DataFrames.
    """
    files = ["customers.csv", "restaurants.csv", "branches.csv", "menus.csv", "drivers.csv", "promotions.csv", "calendar.csv"]
    dims = {}
    for filename in files:
        filepath = os.path.join(data_dir, filename)
        if not os.path.exists(filepath):
            raise FileNotFoundError(f"Dimension table missing: {filepath}. Please run `run_all_dimensions.py` first.")
        key = filename.split(".")[0]
        dims[key] = pd.read_csv(filepath)
    return dims


def build_lookup_indexes(dims: Dict[str, pd.DataFrame]) -> Dict[str, Any]:
    """
    Constructs high-performance memory lookup indexes (`O(1)` dict lookups) to enable
    sub-second row generation across 500,000 order iterations without DataFrame filtering bottlenecks.

    Returns:
        Dict: Optimized index structures for customers, branches, menus, drivers, calendar, and promos.
    """
    print("Pre-indexing dimension relationships for fast 500,000 order generation...")
    idx = {}

    # 1. Calendar dictionary keyed by ISO date string 'YYYY-MM-DD'
    df_cal = dims["calendar"]
    idx["calendar"] = {str(row["date"]): row.to_dict() for _, row in df_cal.iterrows()}
    idx["calendar_dates"] = sorted(list(idx["calendar"].keys()))

    # 2. Customers list and pre-calculated sampling weights by tier/status
    df_cust = dims["customers"]
    cust_records = df_cust.to_dict("records")
    cust_weights = np.ones(len(cust_records), dtype=float)
    for i, c in enumerate(cust_records):
        if c.get("customer_status") == "Churned":
            cust_weights[i] = 0.001
        elif c.get("customer_status") == "Hibernating":
            cust_weights[i] = 0.05
        elif c.get("membership") == "VIP_SUBSCRIBER":
            cust_weights[i] = 3.20  # (`BR-005`)
    cust_weights /= np.sum(cust_weights)
    idx["customers_list"] = cust_records
    idx["customers_weights"] = cust_weights

    # 3. Restaurants & Pareto weights pre-indexed
    df_rest = dims["restaurants"]
    idx["restaurants_list"] = df_rest.to_dict("records")
    idx["rest_weights_by_window"] = {}
    for win in ["Breakfast", "Lunch", "Afternoon", "Dinner", "Night"]:
        hr = {"Breakfast": 8, "Lunch": 12, "Afternoon": 15, "Dinner": 19, "Night": 22}[win]
        idx["rest_weights_by_window"][win] = get_restaurant_popularity_weights(df_rest, current_hour=hr, day_of_week=3)

    # 4. Branches grouped by parent restaurant_id
    df_branch = dims["branches"]
    branches_by_rest = {}
    for _, row in df_branch.iterrows():
        rid = str(row["restaurant_id"])
        if rid not in branches_by_rest:
            branches_by_rest[rid] = []
        branches_by_rest[rid].append(row.to_dict())
    idx["branches_by_rest"] = branches_by_rest

    # 5. Menus grouped by parent restaurant_id
    df_menu = dims["menus"]
    menus_by_rest = {}
    for _, row in df_menu.iterrows():
        rid = str(row["restaurant_id"])
        if rid not in menus_by_rest:
            menus_by_rest[rid] = []
        menus_by_rest[rid].append(row.to_dict())
    idx["menus_by_rest"] = menus_by_rest

    # Pre-calculate menu weights per restaurant to save CPU
    menu_weights_by_rest = {}
    for rid, m_list in menus_by_rest.items():
        if len(m_list) > 0:
            df_sub = pd.DataFrame(m_list)
            menu_weights_by_rest[rid] = get_menu_popularity_weights(df_sub, current_hour=12)
        else:
            menu_weights_by_rest[rid] = np.array([])
    idx["menu_weights_by_rest"] = menu_weights_by_rest

    # 6. Drivers grouped by operating city
    df_driver = dims["drivers"]
    drivers_by_city = {}
    for _, row in df_driver.iterrows():
        city = str(row["city"])
        if row.get("status") == "Active":
            if city not in drivers_by_city:
                drivers_by_city[city] = []
            drivers_by_city[city].append(str(row["driver_id"]))
    idx["drivers_by_city"] = drivers_by_city

    # 7. Promotions list
    df_promo = dims["promotions"]
    active_promos = df_promo[df_promo["is_active"] == True].to_dict("records")
    idx["promos_list"] = active_promos

    return idx


def generate_orders_data(num_orders: int = 500000, data_dir: str = "data/raw") -> pd.DataFrame:
    """
    Synthesizes `num_orders` realistic food delivery transaction records using pre-indexed
    dimensions and strict simulation rules from `src.simulation.business_rules`.

    Args:
        num_orders (int): Number of order headers to generate (Target: 500,000).
        data_dir (str): Relative or absolute path to existing dimension CSV directory.

    Returns:
        pd.DataFrame: Completed order header transaction table.
    """
    t0 = time.time()
    dims = load_dimension_tables(data_dir)
    idx = build_lookup_indexes(dims)

    # Pre-sample calendar dates and temporal windows according to exact order distributions (`BR-046`)
    print(f"Sampling temporal distribution across 2-year calendar window for {num_orders:,} orders...")
    calendar_dates = idx["calendar_dates"]
    
    # Weight dates slightly higher on weekends and payday windows (`BR-052, BR-074`)
    date_weights = np.ones(len(calendar_dates), dtype=float)
    for i, d_str in enumerate(calendar_dates):
        cal_row = idx["calendar"][d_str]
        if cal_row.get("weekend", False):
            date_weights[i] *= 1.35
        dt_obj = datetime.fromisoformat(d_str)
        if dt_obj.day in [25, 26, 27, 28, 1, 2]:
            date_weights[i] *= 1.25
    date_weights /= np.sum(date_weights)
    sampled_date_indices = np.random.choice(range(len(calendar_dates)), size=num_orders, p=date_weights)

    # Pre-sample customer indices using weighted status/tier distribution
    sampled_cust_indices = np.random.choice(
        range(len(idx["customers_list"])), size=num_orders, p=idx["customers_weights"]
    )

    # Pre-sample time of day windows according to (`BR-046`): Morning 15%, Lunch 35%, Afternoon 10%, Dinner 30%, Night 10%
    time_windows = ["Breakfast", "Lunch", "Afternoon", "Dinner", "Night"]
    window_weights = [0.15, 0.35, 0.10, 0.30, 0.10]
    sampled_windows = np.random.choice(time_windows, size=num_orders, p=window_weights)

    # Pre-sample weather for each date (72% Clear, 18% Rain, 10% Monsoon)
    weather_by_date = {}
    for d_str in calendar_dates:
        weather_by_date[d_str] = random.choices(
            ["CLEAR / SUNNY", "LIGHT_RAIN", "HEAVY_MONSOON_STORM"],
            weights=[0.72, 0.18, 0.10],
            k=1
        )[0]

    records = []
    print(f"Synthesizing {num_orders:,} order rows with full referential & mathematical reconciliation...")
    
    # Process in chunks to provide clean progress logging
    chunk_size = 100000
    for i in range(num_orders):
        if i > 0 and i % chunk_size == 0:
            elapsed = time.time() - t0
            rate = i / elapsed
            print(f"  -> Generated {i:,} / {num_orders:,} orders ({i/num_orders:.0%}) - Speed: {rate:,.0f} rows/s")

        # 1. Primary Keys & Date metadata
        order_id = f"ORD-2025-{1000000 + i}"
        d_str = calendar_dates[sampled_date_indices[i]]
        cal_row = idx["calendar"][d_str]
        win = sampled_windows[i]
        weather = weather_by_date[d_str]
        is_ramadan = cal_row.get("ramadan", False)

        # 2. Customer assignment
        cust = idx["customers_list"][sampled_cust_indices[i]]
        customer_id = cust["customer_id"]
        payment_method = cust.get("preferred_payment", "GoPay/OVO E-Wallet")
        membership = cust.get("membership", "FREE_USER")
        is_vip = membership == "VIP_SUBSCRIBER"

        # 3. Exact order timestamp sampling (`BR-046, BR-056`)
        base_dt = datetime.fromisoformat(d_str)
        order_dt = sample_order_timestamp_in_day(base_dt, is_ramadan=is_ramadan)
        order_timestamp_str = order_dt.strftime("%Y-%m-%d %H:%M:%S")
        curr_hr = order_dt.hour

        # 4. Restaurant & Branch assignment (`BR-016, BR-017, BR-026`)
        rest_list = idx["restaurants_list"]
        rest_weights = idx["rest_weights_by_window"][win]
        rest_idx = np.random.choice(range(len(rest_list)), p=rest_weights)
        rest = rest_list[rest_idx]
        restaurant_id = rest["restaurant_id"]

        # Assign one specific branch belonging to this restaurant
        branch_list = idx["branches_by_rest"].get(restaurant_id, [])
        if not branch_list:
            continue  # Safety check
        branch = random.choice(branch_list)
        branch_id = branch["branch_id"]
        branch_city = branch.get("city", "Jakarta Core")
        target_prep_time = branch.get("target_prep_time_minutes", 15)

        # 5. Menu item assignment (`BR-031, BR-035`)
        menu_list = idx["menus_by_rest"].get(restaurant_id, [])
        if not menu_list:
            continue
        m_weights = idx["menu_weights_by_rest"].get(restaurant_id, [])
        if len(m_weights) == len(menu_list):
            menu_idx = np.random.choice(range(len(menu_list)), p=m_weights)
        else:
            menu_idx = random.randint(0, len(menu_list) - 1)
        menu_item = menu_list[menu_idx]
        menu_id = menu_item["menu_id"]
        base_price = float(menu_item.get("price", 45000.0))
        is_out_of_stock = not bool(menu_item.get("availability", True))

        # 6. Promotion & Voucher attachment (`BR-071 to BR-075`)
        is_payday = base_dt.day in [25, 26, 27, 28, 1, 2]
        promo_prob = get_voucher_usage_probability("Regular Customer", is_payday=is_payday, has_active_promo=True)
        promo_applied = random.random() < promo_prob and len(idx["promos_list"]) > 0

        promotion_id = None
        discount_value = 0.0
        promo_type = "None"
        if promo_applied:
            promo = random.choice(idx["promos_list"])
            promotion_id = promo["promotion_id"]
            promo_type = promo.get("promotion_type", "Discount")
            discount_value = float(promo.get("discount_value", 20.0))

        # 7. Financial subtotal math (`BR-073, BR-039`)
        promo_lift = calculate_promotion_effectiveness_lift(promo_type, discount_value, "Regular Customer")
        basket_items = max(1, int(np.random.poisson(3.2) * promo_lift.get("basket_size_lift", 1.0)))
        
        # Subtotal formula: primary item + additional items
        subtotal = round(base_price + (basket_items - 1) * (base_price * 0.85), -2)

        # Small order surcharge check (`BR-039`)
        if subtotal < 35000.0:
            subtotal += 4000.0

        # Calculate exact discount dollar amount
        if promo_applied:
            if promo_type == "Discount":
                discount = round(min(subtotal * (discount_value / 100.0), promo.get("max_discount_amount", 30000.0)), -2)
            elif promo_type == "Voucher":
                discount = round(min(subtotal * (discount_value / 100.0), promo.get("max_discount_amount", 40000.0)), -2)
            else:
                discount = 0.0
        else:
            discount = 0.0

        # Tax calculation (11% PB1 restaurant tax on food subtotal)
        tax = round(subtotal * 0.11, -2)

        # Delivery fee math (`BR-006, BR-064`)
        weather_adj = calculate_weather_adjustments(weather.split()[0])
        # Base delivery distance ~3.85 km -> Base fee Rp 12,000 to Rp 22,000
        base_del_fee = round(random.uniform(12000.0, 24000.0) * weather_adj.get("delivery_fee_surge", 1.0), -2)
        
        if is_vip and subtotal >= 50000.0:
            delivery_fee = 0.0  # (`BR-006` Subsidized by platform)
        elif promo_applied and promo_type == "Free Delivery":
            delivery_fee = 0.0  # (`BR-077` 100% off delivery)
        else:
            delivery_fee = base_del_fee

        final_amount = round(max(0.0, subtotal + tax + delivery_fee - discount), -2)

        # 8. Cancellation check (`BR-022, BR-067, BR-038`)
        kitchen_load = 1.6 if (win in ["Lunch", "Dinner"] and rest_idx < 15) else 0.8
        cancel_prob, order_status = calculate_cancellation_probability_and_status(
            kitchen_load_ratio=kitchen_load,
            weather_code=weather.split()[0],
            payment_method=payment_method,
            is_out_of_stock=is_out_of_stock
        )

        # 9. Chronological Timestamps & Driver Assignment (`BR-091 to BR-099`)
        if order_status == "COMPLETED":
            # Assign Driver (`BR-093`)
            city_drivers = idx["drivers_by_city"].get(branch_city, ["DRV-FALLBACK-01"])
            driver_id = random.choice(city_drivers)

            # POS acceptance & prep timestamp math (`BR-091`)
            pos_accept_sec = random.randint(20, 90)
            prep_duration_sec = int((target_prep_time * 60) + np.random.normal(0, 180))
            prep_duration_sec = max(240, prep_duration_sec)  # Minimum 4 mins prep

            # Driver assignment & arrival
            assign_sec = pos_accept_sec + random.randint(45, 180)
            if weather.startswith("HEAVY"):
                assign_sec = int(assign_sec * 2.0)
            arrival_at_branch_sec = assign_sec + random.randint(180, 500)

            # Food ready timestamp (`order_dt + pos_accept + prep`)
            prep_dt = order_dt + timedelta(seconds=pos_accept_sec + prep_duration_sec)
            
            # Driver pickup timestamp (MAX of driver arrival at store and food ready time + bagging)
            pickup_dt = max(order_dt + timedelta(seconds=arrival_at_branch_sec), prep_dt) + timedelta(seconds=random.randint(30, 90))

            # Transit and dropoff completion (`BR-096, BR-097`)
            distance_km = round(random.uniform(1.2, 8.5), 2)
            dur_mins, is_late = calculate_delivery_duration_and_delay(
                target_prep_time, distance_km, weather_code=weather.split()[0], current_hour=curr_hr
            )
            transit_sec = int((pickup_dt - order_dt).total_seconds() + (distance_km / 0.35) * 60)
            completion_dt = order_dt + timedelta(seconds=transit_sec)

            preparation_time_str = prep_dt.strftime("%Y-%m-%d %H:%M:%S")
            pickup_time_str = pickup_dt.strftime("%Y-%m-%d %H:%M:%S")
            delivery_time_str = completion_dt.strftime("%Y-%m-%d %H:%M:%S")
            completion_time_str = delivery_time_str

            total_dur_m = round((completion_dt - order_dt).total_seconds() / 60.0, 1)
            customer_rating = generate_order_star_rating(total_dur_m, is_cancelled=False)

        else:
            # Cancelled Orders (`BR-008, BR-009, BR-105`)
            if order_status in ["CANCELLED_USER", "CANCELLED_PAYMENT_FAILED"]:
                driver_id = None
            else:
                city_drivers = idx["drivers_by_city"].get(branch_city, ["DRV-FALLBACK-01"])
                driver_id = random.choice(city_drivers)

            preparation_time_str = None
            pickup_time_str = None
            delivery_time_str = None
            completion_time_str = None
            customer_rating = None

        records.append({
            "Order ID": order_id,
            "Customer ID": customer_id,
            "Restaurant ID": restaurant_id,
            "Branch ID": branch_id,
            "Menu ID": menu_id,
            "Driver ID": driver_id if driver_id else "None",
            "Promotion ID": promotion_id if promotion_id else "None",
            "Order Timestamp": order_timestamp_str,
            "Preparation Time": preparation_time_str if preparation_time_str else "None",
            "Pickup Time": pickup_time_str if pickup_time_str else "None",
            "Delivery Time": delivery_time_str if delivery_time_str else "None",
            "Completion Time": completion_time_str if completion_time_str else "None",
            "Subtotal": subtotal,
            "Discount": discount,
            "Tax": tax,
            "Delivery Fee": delivery_fee,
            "Final Amount": final_amount,
            "Payment Method": payment_method,
            "Order Status": order_status,
            "Customer Rating": customer_rating if customer_rating is not None else "None",
            "Weather": weather,
            "Holiday": cal_row.get("holiday", False),
            "Weekday": cal_row.get("day_name", "Monday"),
        })

    df_orders = pd.DataFrame(records)
    print(f"Completed generation of {len(df_orders):,} orders in {time.time() - t0:.2f} seconds.")
    return df_orders


def main():
    """
    Main execution routine for generating and exporting the 500,000 order transaction CSV.
    """
    print("=" * 70)
    print("INITIALIZING CORE TRANSACTIONAL ORDER GENERATOR (~500,000 ORDERS)")
    print("=" * 70)

    # Resolve paths
    base_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    raw_dir = os.path.join(base_dir, "data", "raw")
    output_path = os.path.join(raw_dir, "orders.csv")

    df_orders = generate_orders_data(num_orders=500000, data_dir=raw_dir)

    print(f"Exporting dataset to: {output_path}...")
    df_orders.to_csv(output_path, index=False)
    print("=" * 70)
    print(f"SUCCESS: {len(df_orders):,} transactional records exported to {output_path}")
    print("=" * 70)


if __name__ == "__main__":
    main()
