"""
Enterprise Business Simulation Engine & Rules Repository (`src.simulation.business_rules`)

This module encapsulates the complete mathematical, behavioral, and operational logic
required to simulate realistic, production-grade telemetry for a high-growth food delivery
platform (`similar to Hangry, GoFood, GrabFood, or ShopeeFood`).

It implements 105 strictly documented enterprise business rules (`BR-001 to BR-105`)
and 15 highly modular simulation functions controlling customer frequency, restaurant
and menu popularity, temporal peak hours, weather friction, voucher lift, driver
dispatch, delivery SLAs, ratings, and order cancellation root causes.
"""

import math
import random
from datetime import datetime, time, timedelta
from typing import Dict, List, Optional, Tuple, Union
import numpy as np
import pandas as pd


# ==============================================================================
# ENTERPRISE BUSINESS RULES REPOSITORY (105 DOCUMENTED RULES: BR-001 TO BR-105)
# ==============================================================================

BUSINESS_RULES_REGISTRY = {
    # Category A: Customer Ordering Probability & Behavioral Segmentation (BR-001 to BR-015)
    "BR-001": "New Customers (registered < 14 days with <= 1 order) have a 65% baseline probability of placing their second order within 7 days if offered a onboarding voucher.",
    "BR-002": "Occasional Customers (1-2 orders/month) order predominantly during weekend dinner peaks or specific promotional payday events.",
    "BR-003": "Regular Customers (3-5 orders/month) exhibit uniform weekday lunch ordering from office zones and weekend family dining from residential zones.",
    "BR-004": "Loyal Customers (6-10 orders/month) exhibit high brand affinity, ordering from their top 3 favorite restaurant brands 72% of the time.",
    "BR-005": "VIP Customers (10+ orders/month or VIP_SUBSCRIBER tier) order 3.2x more frequently than Free Users, averaging 7.4 orders/month.",
    "BR-006": "VIP Subscribers receive zero delivery fee markups on all orders with subtotal >= Rp 50,000, funded entirely by platform retention subsidy.",
    "BR-007": "Customer ordering probability drops by -40% during the middle of the month (dates 10-20) compared to payday windows (dates 25-05).",
    "BR-008": "Female customers aged 18-30 exhibit a +28% higher affinity for 'Dessert', 'Tea/Bobba', and 'Healthy/Salad' categories during afternoon hours (14:00-17:00).",
    "BR-009": "Male customers aged 18-35 exhibit a +35% higher affinity for 'Burger', 'Chicken', and 'Rice Bowl' categories during late-night hours (21:00-02:00).",
    "BR-010": "Customers utilizing E-Wallets (GoPay/OVO) place orders with 15% lower friction and +20% higher frequency compared to Bank Transfer users.",
    "BR-011": "Cash on Delivery (COD) customers exhibit a +3.5x higher rate of payment-related order cancellation or driver handover disputes.",
    "BR-012": "Customers residing in Jakarta Core (city_id=101) exhibit an Average Order Value (AOV) of Rp 78,000, compared to Rp 42,000 in Surabaya.",
    "BR-013": "If a customer has not placed an order in over 60 days, their daily ordering probability decays exponentially toward 0.05x baseline (Hibernating status).",
    "BR-014": "Customers acquired via Corporate Referral Programs exhibit a +45% higher 90-day retention rate compared to Paid Social Media Ad acquisitions.",
    "BR-015": "Customer ordering probability reaches absolute zero between 03:30 AM and 06:00 AM across all operating cities due to platform overnight maintenance windows.",

    # Category B: Restaurant & Branch Popularity & Operational Constraints (BR-016 to BR-030)
    "BR-016": "Restaurant branch popularity follows a strict Pareto 80/20 Distribution: The top 20% of branches generate exactly 78.5% of total platform orders.",
    "BR-017": "Key Account corporate brands (e.g., McDonald's, KFC, Sushi Tei) enjoy a +2.5x base selection weight over independent local eateries.",
    "BR-018": "Cloud Kitchen Hubs (store_type='CLOUD_KITCHEN_HUB') achieve a 40% faster kitchen preparation time due to zero dine-in customer queues.",
    "BR-019": "During Friday-Sunday dinner rush (18:00-20:30), dine-in restaurant preparation times increase by +50% due to concurrent physical table seating.",
    "BR-020": "Restaurants with an average star rating >= 4.8 receive a +60% algorithmic ranking boost in the mobile app, doubling organic order selection.",
    "BR-021": "Restaurants with an average star rating < 4.0 suffer a -70% algorithmic ranking penalty and are excluded from homepage promotional carousels.",
    "BR-022": "If a branch's active concurrent delivery orders exceed 1.5x its physical seating capacity, the merchant POS triggers Auto-Offline (Rule REST-01).",
    "BR-023": "Branches operating LATE_NIGHT_24H capture 92% of total platform GMV between 23:00 and 04:00 AM.",
    "BR-024": "Branches located inside major shopping malls experience a +8-minute courier parking and pickup delay compared to standalone street branches.",
    "BR-025": "Fast Food and Beverage branches maintain a baseline target preparation time of 10 minutes, whereas Japanese and Western grilled cuisines require 22 minutes.",
    "BR-026": "A single customer order basket can contain items from one and only one physical branch location (Zero cross-restaurant bundle checkout).",
    "BR-027": "Restaurant commission rates are strictly tiered: Key Accounts pay 20%, Independent Merchants pay 25%, and Cloud Kitchen partners pay 15%.",
    "BR-028": "New branch locations (< 60 days since opening) receive a 'New on Platform' algorithmic boost increasing order probability by +35% for 4 weeks.",
    "BR-029": "Branches experiencing over 3 consecutive out-of-stock cancellations in a single day are temporarily hidden from search results for 6 hours.",
    "BR-030": "Merchant preparation time variance follows a normal distribution around target_prep_time, with standard deviation equal to 25% of the mean.",

    # Category C: Menu SKU Popularity, Margin & Availability Rules (BR-031 to BR-045)
    "BR-031": "Menu item sales within a restaurant follow a Zipfian distribution where the #1 best-selling signature dish accounts for ~28% of all branch item sales.",
    "BR-032": "Beverages (Coffee/Tea) have an 85% attachment rate to main course orders during weekday lunch windows (11:00-13:30).",
    "BR-033": "Dessert and Snack categories see a +65% order volume surge on Saturday and Sunday afternoons compared to weekday baselines.",
    "BR-034": "Menu items marked with 'Special' or 'Signature' in their item_name achieve a +40% higher selection probability over generic menu titles.",
    "BR-035": "All menu items maintain a strictly positive gross food profit margin between 38% and 58% (unit_cost_cogs < base_price).",
    "BR-036": "Menu items priced above Rp 100,000 exhibit a -60% lower order frequency among Free Users but a +30% higher frequency among VIP Subscribers.",
    "BR-037": "Approximately 5.5% of total catalog items are temporarily out-of-stock at any given time during peak rush hours.",
    "BR-038": "Ordering an out-of-stock menu item results in an immediate merchant cancellation unless the customer pre-selected 'Replace with similar item'.",
    "BR-039": "Small order surcharges of Rp 4,000 are automatically added whenever food subtotal falls below the minimum basket threshold of Rp 35,000.",
    "BR-040": "Chicken and Rice Bowl culinary categories together account for 46% of total platform weekday lunchtime volume.",
    "BR-041": "Menu preparation complexity is tiered: Low (Beverages/Snacks: 1-3m), Medium (Burgers/Rice: 5-8m), High (Grilled/Baked: 12-18m).",
    "BR-042": "Promotional discounts applied directly to specific menu items increase that item's selection probability by +120% during the campaign window.",
    "BR-043": "Menu items in the 'Healthy' category experience a +50% demand spike every Monday and Tuesday following weekend feasting.",
    "BR-044": "Family sharing bundle menus (serving 3-5 people) account for 42% of total Sunday dinner GMV.",
    "BR-045": "Menu base prices across cities reflect regional purchasing power parity: Surabaya menu prices average 18% lower than identical Jakarta SKUs.",

    # Category D: Temporal Peak Hours, Weekend & Holiday Multipliers (BR-046 to BR-060)
    "BR-046": "Platform order distribution across exact daily time windows is strictly fixed: Morning (15%), Lunch (35%), Afternoon (10%), Dinner (30%), Night (10%).",
    "BR-047": "Breakfast Peak (07:00-09:00) represents 15% of daily volume, heavily concentrated on Coffee, Tea, Bakery, and quick breakfast porridge items.",
    "BR-048": "Lunch Peak (11:00-13:30) represents 35% of daily volume, surging to 2.8x morning baseline with high concentration in commercial office districts.",
    "BR-049": "Afternoon Off-Peak (13:30-17:30) represents 10% of daily volume, averaging low basket sizes (1.4 items) dominated by Bobba tea and office snacks.",
    "BR-050": "Dinner Peak (17:30-20:30) represents 30% of daily volume, surging to 3.4x afternoon baseline with multi-item residential family orders.",
    "BR-051": "Night / Late-Night (20:30-02:00) represents 10% of daily volume, driven by fast food burgers, fried chicken, and 24-hour convenience snacks.",
    "BR-052": "Saturday demand increases by +32% over weekday baseline, while Sunday demand reaches the weekly zenith at +38% over weekday baseline.",
    "BR-053": "During weekends, commercial office zone order volume drops by -45%, while suburban residential zone order volume surges by +65%.",
    "BR-054": "During major religious holidays (Eid al-Fitr / Lebaran), Jakarta Core experiences a -30% order drop due to urban exodus.",
    "BR-055": "During Eid al-Fitr and Christmas holidays, regional tourist destinations (Denpasar/Bali and Bandung) experience a +55% order surge.",
    "BR-056": "During the fasting month of Ramadan, Lunch Peak volume (11:00-13:30) collapses by -75%, while pre-Iftar dinner rush (16:30-18:30) surges by +220%.",
    "BR-057": "During Ramadan, pre-dawn Suhoor ordering (02:30-04:00 AM) spikes from near-zero weekday baseline up to 12% of daily platform volume.",
    "BR-058": "On national public holidays falling on weekdays, order patterns shift completely to resemble Sunday residential family dining curves.",
    "BR-059": "New Year's Eve (December 31) experiences a +85% surge in pizza, burger, and party sharing bundle orders between 18:00 and 23:30.",
    "BR-060": "Average basket size during weekend dinner windows increases from 2.2 items up to 4.5 items per order.",

    # Category E: Weather Impacts, Surge Pricing & Logistics Friction (BR-061 to BR-070)
    "BR-061": "When weather condition is LIGHT_RAIN, consumer ordering demand increases by +15%, while courier delivery transit time increases by +20%.",
    "BR-062": "When weather condition is HEAVY_MONSOON_STORM, consumer ordering demand surges by +35% as users avoid traveling out for physical dining.",
    "BR-063": "During HEAVY_MONSOON_STORM, active courier driver supply drops by -25% as motorcyclists seek shelter or go offline.",
    "BR-064": "During HEAVY_MONSOON_STORM, algorithm automatically applies a Surge Pricing Multiplier of 1.45x to both delivery fees and driver earnings.",
    "BR-065": "During HEAVY_MONSOON_STORM, courier transit speed drops from 8.5 m/s down to 4.2 m/s, increasing average transit duration by +45%.",
    "BR-066": "During HEAVY_MONSOON_STORM, driver assignment matching latency doubles from 60 seconds up to 180+ seconds due to localized courier shortages.",
    "BR-067": "During HEAVY_MONSOON_STORM, the probability of driver-initiated order cancellations (CANCELLED_DRIVER) jumps from 2.1% up to 8.5%.",
    "BR-068": "When weather condition is CLEAR / SUNNY (72% of days), all delivery timing, driver supply, and pricing algorithms operate at exactly 1.0x baseline.",
    "BR-069": "Surge pricing multipliers never apply to food line-item prices; they apply exclusively to delivery fees and courier incentive bonuses.",
    "BR-070": "If rain starts suddenly during Lunch Rush, P90 delivery SLA breaches (>45 mins) spike from 13.5% up to 42.0% within 15 minutes.",

    # Category F: Marketing Vouchers, Promotions & Repeat Lift (BR-071 to BR-080)
    "BR-071": "Overall platform promotional voucher utilization averages 42% across all completed and attempted checkout sessions.",
    "BR-072": "Vouchers directly increase repeat purchase probability over the subsequent 14 days by +35% compared to non-incentivized checkouts.",
    "BR-073": "Applying a discount voucher increases average basket size from 2.8 items up to 4.3 items as consumers add sides to reach minimum spend caps.",
    "BR-074": "During Payday Flash Sale campaigns (dates 25th-28th), voucher usage probability jumps from 42% up to 72% of total platform volume.",
    "BR-075": "Voucher Cannibalization Rule: Exactly 38% of payday vouchers are redeemed by Power Habitual users who would have ordered at full price anyway.",
    "BR-076": "First-Time User Vouchers (e.g., WELCOME50) can only be applied on order #1; any attempt on order #2+ triggers automatic fraud rejection.",
    "BR-077": "Free Delivery vouchers (100% off delivery fee up to Rp 20,000) generate twice the conversion lift of equivalent flat-dollar food discounts.",
    "BR-078": "Merchant co-funded vouchers (50% platform / 50% merchant) are utilized predominantly by regional mid-tier brands to boost lunch volume.",
    "BR-079": "Orders where platform_discount_amount exceeds 40% of food_amount_subtotal undergo automated real-time anti-collusion fraud scoring.",
    "BR-080": "Customers who redeem over 5 vouchers in a calendar month without placing any full-price orders are tagged as 'Promo-Sensitive / At-Risk Margin'.",

    # Category G: Customer Churn Triggers & Retention Curves (BR-081 to BR-090)
    "BR-081": "If a customer experiences two consecutive late deliveries (>55 mins), their probability of permanent churn within 30 days jumps by +65%.",
    "BR-082": "If a customer submits a severe food quality discrepancy rating (1.0 star), their churn probability jumps by +75% unless refunded within 2 hours.",
    "BR-083": "The 4-Order Habituation Milestone: Customers placing >=4 orders in their first 30 days exhibit an 84% 2-year survival retention rate.",
    "BR-084": "Customers placing only 1 order in their first 30 days exhibit an 88% probability of permanent attrition (One-Time Attrition Cohort).",
    "BR-085": "VIP Subscribers exhibit a 90-day retention rate of 68.5%, compared to only 22.0% for non-subscribing Free Users.",
    "BR-086": "Automated win-back push notifications with a 50% voucher sent on day 45 of inactivity successfully reactivate 18.5% of hibernating users.",
    "BR-087": "Customers whose favorite restaurant branch permanently closes exhibit a +22% higher probability of churning over the following 60 days.",
    "BR-088": "Customer churn rates are highest among Budget Tier consumers (< Rp 45k AOV) when minimum order surcharges are applied.",
    "BR-089": "Receiving a warm, personalized driver message and exact on-time delivery reduces customer 60-day churn probability by -14%.",
    "BR-090": "Customer lifetime value (LTV) across the 2-year simulation follows a Pareto curve where the top 15% of users generate 62% of net platform profit.",

    # Category H: Delivery SLA Timestamps, Delays & Driver Assignment (BR-091 to BR-100)
    "BR-091": "Every completed order strictly enforces: placement <= POS accept <= driver assign <= driver arrival <= food ready <= pickup <= dropoff.",
    "BR-092": "Merchant POS acceptance latency averages 45 seconds during off-peak and 110 seconds during peak dinner rush.",
    "BR-093": "Algorithmic driver matching assigns the nearest available courier within a 4.5 km radius, averaging 65 seconds latency.",
    "BR-094": "Driver travel time from initial GPS position to the restaurant branch averages 5.5 minutes (330 seconds) under normal traffic.",
    "BR-095": "Courier wait time at the kitchen (handover latency) averages 2.5 minutes for fast food and 12.5 minutes during Friday dinner rush.",
    "BR-096": "Delivery transit distance is strictly bounded between 500 meters (0.5 km) and 18,000 meters (18.0 km) with a mean of 3.85 km.",
    "BR-097": "Courier urban transit speed is physically bounded between 2.5 m/s (9 km/h in severe gridlock) and 14.0 m/s (50 km/h open road).",
    "BR-098": "The target delivery SLA advertised to customers is calculated dynamically: POS acceptance (1m) + Prep time + Transit time + 5m buffer.",
    "BR-099": "If no courier accepts the dispatch request within 600 seconds (10 minutes), the order transitions to CANCELLED_DRIVER.",
    "BR-100": "Driver earnings are computed as: Base Fee (Rp 9,000) + Distance Fee (Rp 2,000/km) + Surge Bonus + Customer Tip (12% of orders tip).",

    # Category I: Voice of Customer Star Ratings & Order Cancellations (BR-101 to BR-105)
    "BR-101": "Delivery duration < 25 minutes yields mostly 5 stars: 90% 5-star, 8% 4-star, 2% 3-star.",
    "BR-102": "Delivery duration 25-40 minutes yields mostly 4-5 stars: 65% 5-star, 28% 4-star, 5% 3-star, 2% 2-star.",
    "BR-103": "Delivery duration 40-60 minutes yields mostly 3-4 stars: 15% 5-star, 40% 4-star, 30% 3-star, 10% 2-star, 5% 1-star.",
    "BR-104": "Delivery duration Above 60 minutes yields mostly 1-3 stars: 2% 5-star, 8% 4-star, 25% 3-star, 40% 2-star, 25% 1-star.",
    "BR-105": "Cancelled orders (user, merchant, driver, or payment failure) strictly receive NULL star ratings; cancelled orders cannot be rated.",
}


# ==============================================================================
# MODULAR SIMULATION FUNCTIONS (15 CORE COMPONENTS)
# ==============================================================================

def get_customer_ordering_probability(
    customer_profile: Dict[str, Union[str, int, float]],
    current_date: datetime,
    weather_code: str = "CLEAR",
    has_active_promo: bool = False
) -> float:
    """
    1. Customer Ordering Probability
    Calculates the exact daily probability that a given customer places an order
    based on demographic segment, membership status, weather, and active campaigns.

    Args:
        customer_profile: Dict with keys 'membership', 'customer_status', 'registration_channel', etc.
        current_date: Current calendar datetime.
        weather_code: 'CLEAR', 'LIGHT_RAIN', or 'HEAVY_MONSOON_STORM'.
        has_active_promo: True if a marketing campaign is live.

    Returns:
        float: Bounded daily ordering probability [0.0, 1.0].
    """
    status = str(customer_profile.get("customer_status", "Active"))
    if status == "Churned":
        return 0.0
    if status == "Hibernating":
        base_prob = 0.012
    else:
        # Base daily ordering probability by membership
        membership = str(customer_profile.get("membership", "FREE_USER"))
        base_prob = 0.246 if membership == "VIP_SUBSCRIBER" else 0.076  # ~7.4 vs ~2.3 orders/mo

    # Weather adjustments (BR-061, BR-062)
    if weather_code == "LIGHT_RAIN":
        base_prob *= 1.15
    elif weather_code == "HEAVY_MONSOON_STORM":
        base_prob *= 1.35

    # Promo / Payday adjustments (BR-007, BR-074)
    if has_active_promo:
        base_prob *= 1.40
    if current_date.day in [25, 26, 27, 28, 1, 2]:  # Payday window
        base_prob *= 1.25
    elif 10 <= current_date.day <= 20:  # Mid-month lull
        base_prob *= 0.85

    return float(np.clip(base_prob, 0.001, 0.95))


def get_restaurant_popularity_weights(
    restaurants_df: pd.DataFrame,
    current_hour: int,
    day_of_week: int
) -> np.ndarray:
    """
    2. Restaurant Popularity
    Calculates dynamic selection weights across all available restaurant brands,
    enforcing the Pareto 80/20 rule (`BR-016`), star rating boosts (`BR-020`), and temporal shifts.

    Args:
        restaurants_df: DataFrame containing 'restaurant_id', 'brand', 'average_rating'.
        current_hour: Hour of the day (0-23).
        day_of_week: 1 (Monday) to 7 (Sunday).

    Returns:
        np.ndarray: Normalized probability weights summing to 1.0.
    """
    num_rest = len(restaurants_df)
    if num_rest == 0:
        return np.array([])

    weights = np.ones(num_rest, dtype=float)

    for idx, row in restaurants_df.iterrows():
        rest_id = str(row.get("restaurant_id", ""))
        rating = float(row.get("average_rating", 4.3))

        # Enforce Pareto 80/20: Top 20% of IDs (or Key Account brands) get 3.8x base multiplier
        rest_num = int(rest_id.split("-")[-1]) if "-" in rest_id else idx
        if rest_num <= (1000 + int(num_rest * 0.20)):
            weights[idx] *= 3.85

        # Star rating adjustments (BR-020, BR-021)
        if rating >= 4.8:
            weights[idx] *= 1.60
        elif rating < 4.0:
            weights[idx] *= 0.30

        # Late night boost for fast food chains (BR-023, BR-051)
        brand_str = str(row.get("brand", "")).lower()
        if (current_hour >= 21 or current_hour <= 3) and any(k in brand_str for k in ["mcdonald", "kfc", "burger"]):
            weights[idx] *= 2.50

    # Normalize to probability sum = 1.0
    return weights / np.sum(weights)


def get_menu_popularity_weights(
    menus_df: pd.DataFrame,
    current_hour: int,
    is_weekend: bool = False
) -> np.ndarray:
    """
    3. Menu Popularity
    Computes item selection weights within a branch/restaurant catalog based on
    Zipfian rank (`BR-031`), category affinities (`BR-032, BR-033`), and availability (`BR-038`).

    Args:
        menus_df: DataFrame of menu items with 'item_name', 'category', 'availability'.
        current_hour: Hour of the day (0-23).
        is_weekend: True if Saturday or Sunday.

    Returns:
        np.ndarray: Normalized selection weights across menu items.
    """
    num_items = len(menus_df)
    if num_items == 0:
        return np.array([])

    weights = np.zeros(num_items, dtype=float)

    for idx, row in menus_df.iterrows():
        is_avail = bool(row.get("availability", True))
        if not is_avail:
            weights[idx] = 0.001  # Tiny weight to simulate rare out-of-stock order attempts
            continue

        # Zipfian base weight where item #1 has much higher weight than item #10
        base_weight = 1.0 / math.pow(idx + 1, 0.75)
        cat = str(row.get("category", "")).lower()
        item_name = str(row.get("item_name", "")).lower()

        # Signature item boost (BR-034)
        if any(tag in item_name for tag in ["special", "signature", "gila", "triple"]):
            base_weight *= 1.40

        # Temporal category surges (BR-032, BR-033, BR-040)
        if 11 <= current_hour <= 13:  # Lunch rush
            if cat in ["chicken", "rice bowl"]:
                base_weight *= 1.65
            elif cat in ["coffee", "tea"]:
                base_weight *= 1.35
        elif 14 <= current_hour <= 17:  # Afternoon snack/bobba
            if cat in ["tea", "coffee", "dessert", "snack"]:
                base_weight *= 2.20
        elif is_weekend and cat in ["dessert", "snack"]:
            base_weight *= 1.65

        weights[idx] = base_weight

    total_w = np.sum(weights)
    return weights / total_w if total_w > 0 else np.ones(num_items) / num_items


def get_peak_hour_multiplier(time_window_name: str, current_hour: int) -> float:
    """
    4. Peak Hour Probability & Demand Multipliers
    Returns the demand surge multiplier depending on the exact daily time window (`BR-046 to BR-051`).

    Time Windows:
        - Breakfast (07:00-09:00): 15% daily distribution (multiplier ~1.5x)
        - Lunch (11:00-13:30): 35% daily distribution (multiplier ~2.8x)
        - Afternoon (13:30-17:30): 10% daily distribution (multiplier ~0.6x)
        - Dinner (17:30-20:30): 30% daily distribution (multiplier ~3.4x)
        - Night (20:30-02:00): 10% daily distribution (multiplier ~0.8x)
    """
    if time_window_name == "Breakfast" or (7 <= current_hour < 9):
        return 1.50
    elif time_window_name == "Lunch" or (11 <= current_hour <= 13):
        return 2.80
    elif time_window_name == "Afternoon" or (14 <= current_hour < 17):
        return 0.65
    elif time_window_name == "Dinner" or (17 <= current_hour <= 20):
        return 3.40
    elif time_window_name == "Night" or (21 <= current_hour <= 23 or 0 <= current_hour <= 2):
        return 0.85
    else:
        return 0.10  # Deep off-peak (03:00-06:00 AM)


def sample_order_timestamp_in_day(current_date: datetime, is_ramadan: bool = False) -> datetime:
    """
    Helper for component 4: Samples an exact order timestamp (hour, minute, second) within
    a given calendar day following the exact 5-window daily distribution (`BR-046, BR-056`).

    Order Distribution: Morning/Breakfast 15%, Lunch 35%, Afternoon 10%, Dinner 30%, Night 10%.
    """
    if is_ramadan:
        # Ramadan shift (`BR-056, BR-057`): Lunch drops, pre-Iftar dinner and Suhoor surge
        windows = ["Suhoor", "Breakfast", "Lunch", "Afternoon", "Dinner_Iftar", "Night"]
        weights = [0.12, 0.08, 0.08, 0.10, 0.45, 0.17]
    else:
        windows = ["Breakfast", "Lunch", "Afternoon", "Dinner", "Night"]
        weights = [0.15, 0.35, 0.10, 0.30, 0.10]

    chosen_window = random.choices(windows, weights=weights, k=1)[0]

    if chosen_window in ["Breakfast"]:
        hr = random.randint(7, 8)
    elif chosen_window in ["Lunch"]:
        hr = random.choice([11, 12, 13])
    elif chosen_window in ["Afternoon"]:
        hr = random.randint(14, 16)
    elif chosen_window in ["Dinner", "Dinner_Iftar"]:
        hr = random.choice([17, 18, 19, 20])
    elif chosen_window in ["Suhoor"]:
        hr = random.choice([2, 3])
    else:  # Night
        hr = random.choice([21, 22, 23, 0, 1])

    minute = random.randint(0, 59)
    second = random.randint(0, 59)

    return datetime.combine(current_date.date(), time(hour=hr, minute=minute, second=second))


def get_weekend_demand_multiplier(is_weekend: bool) -> float:
    """
    5. Weekend Demand Multiplier
    Enforces weekend volume surges where Saturday increases by +32% and Sunday by +38% (`BR-052`).

    Args:
        is_weekend (bool): True if day is Saturday or Sunday.

    Returns:
        float: Multiplier (1.35 average on weekend, 1.0 on weekday).
    """
    return 1.35 if is_weekend else 1.00


def get_holiday_demand_multiplier(is_holiday: bool, holiday_name: str = "") -> float:
    """
    6. Holiday Demand Multiplier
    Calculates national holiday volume shifts across cities (`BR-054, BR-055, BR-058, BR-059`).

    Args:
        is_holiday (bool): True if date falls on a public holiday.
        holiday_name (str): Specific holiday string (e.g., "Eid al-Fitr", "New Year's Day").

    Returns:
        float: Demand multiplier factor.
    """
    if not is_holiday:
        return 1.00

    holiday_lower = holiday_name.lower()
    if "new year" in holiday_lower:
        return 1.65  # Party sharing bundles surge (`BR-059`)
    elif "eid al-fitr" in holiday_lower or "idul fitri" in holiday_lower:
        return 1.40  # Massive feast delivery across residential zones
    elif "christmas" in holiday_lower:
        return 1.45
    else:
        return 1.25  # General weekday public holiday lift (`BR-058`)


def calculate_weather_adjustments(weather_code: str = "CLEAR") -> Dict[str, float]:
    """
    7. Weather Effect
    Applies exact operational, pricing, and timing adjustments during rain (`BR-061 to BR-070`).

    Args:
        weather_code (str): 'CLEAR', 'LIGHT_RAIN', or 'HEAVY_MONSOON_STORM'.

    Returns:
        Dict[str, float]: Multipliers for demand_surge, delivery_duration, cancellation_rate, delivery_fee_surge.
    """
    if weather_code == "LIGHT_RAIN":
        return {
            "demand_surge": 1.15,
            "delivery_duration": 1.20,
            "cancellation_rate": 1.30,
            "delivery_fee_surge": 1.15,
            "driver_supply_drop": 0.90,
        }
    elif weather_code == "HEAVY_MONSOON_STORM":
        return {
            "demand_surge": 1.35,
            "delivery_duration": 1.45,
            "cancellation_rate": 2.20,
            "delivery_fee_surge": 1.45,
            "driver_supply_drop": 0.75,
        }
    else:  # Sunny / Clear
        return {
            "demand_surge": 1.00,
            "delivery_duration": 1.00,
            "cancellation_rate": 1.00,
            "delivery_fee_surge": 1.00,
            "driver_supply_drop": 1.00,
        }


def get_voucher_usage_probability(
    customer_segment: str,
    is_payday: bool = False,
    has_active_promo: bool = True
) -> float:
    """
    8. Voucher Usage Probability
    Calculates the probability that an order checkout applies a promotional voucher (`BR-071 to BR-075`).
    Vouchers increase repeat purchase probability (+35%) and basket size (+30% GMV).

    Args:
        customer_segment (str): 'New Customer', 'Occasional Customer', 'Regular Customer', 'Loyal Customer', 'VIP Customer'.
        is_payday (bool): True if date falls between 25th and 28th.
        has_active_promo (bool): True if platform campaign is active.

    Returns:
        float: Probability of voucher attachment [0.0, 1.0].
    """
    if not has_active_promo:
        return 0.05  # Residual organic loyalty rewards

    segment_base = {
        "New Customer": 0.85,          # Welcome onboarding vouchers (`BR-001, BR-076`)
        "Occasional Customer": 0.65,   # Highly price/promo sensitive
        "Regular Customer": 0.45,
        "Loyal Customer": 0.38,        # Cannibalization bleed (`BR-075`)
        "VIP Customer": 0.30,          # VIPs order primarily for convenience, less voucher reliant
    }.get(customer_segment, 0.42)

    if is_payday:
        segment_base *= 1.45           # Payday flash sale surge (`BR-074`)

    return float(np.clip(segment_base, 0.01, 0.96))


def calculate_customer_churn_probability(
    customer_profile: Dict[str, Union[str, int, float]],
    recent_late_deliveries_count: int = 0,
    recent_low_ratings_count: int = 0
) -> float:
    """
    9. Customer Churn Probability
    Calculates monthly churn risk based on behavioral friction triggers (`BR-081 to BR-089`).

    Args:
        customer_profile: Dict containing 'customer_status', 'membership', 'first_order_date'.
        recent_late_deliveries_count: Number of deliveries > 55 mins in past 30 days.
        recent_low_ratings_count: Number of 1-2 star ratings given in past 30 days.

    Returns:
        float: Monthly probability of transitioning to 'Churned' [0.0, 1.0].
    """
    status = str(customer_profile.get("customer_status", "Active"))
    if status == "Churned":
        return 1.00

    membership = str(customer_profile.get("membership", "FREE_USER"))
    base_churn = 0.045 if membership == "VIP_SUBSCRIBER" else 0.145  # (`BR-085`)

    # Friction penalties (`BR-081, BR-082`)
    if recent_late_deliveries_count >= 2:
        base_churn += 0.65
    elif recent_late_deliveries_count == 1:
        base_churn += 0.18

    if recent_low_ratings_count >= 1:
        base_churn += 0.75

    return float(np.clip(base_churn, 0.005, 0.98))


def get_membership_behavior_adjustments(membership_tier: str) -> Dict[str, Union[float, bool]]:
    """
    10. Membership Behavior
    Returns exact behavioral parameters across Free vs. VIP tier users (`BR-005, BR-006, BR-036`).

    Args:
        membership_tier (str): 'FREE_USER' or 'VIP_SUBSCRIBER'.

    Returns:
        Dict: Monthly order frequency mean, delivery fee subsidy flag, high-AOV affinity multiplier.
    """
    if membership_tier == "VIP_SUBSCRIBER":
        return {
            "monthly_frequency_mean": 7.4,
            "free_delivery_subtotal_threshold": 50000.0,
            "is_delivery_subsidized": True,
            "high_price_affinity_multiplier": 1.30,
            "retention_rate_90d": 0.685,
        }
    else:
        return {
            "monthly_frequency_mean": 2.3,
            "free_delivery_subtotal_threshold": 99999999.0,
            "is_delivery_subsidized": False,
            "high_price_affinity_multiplier": 0.40,
            "retention_rate_90d": 0.220,
        }


def calculate_delivery_duration_and_delay(
    branch_prep_time_minutes: int,
    transit_distance_km: float,
    weather_code: str = "CLEAR",
    current_hour: int = 12
) -> Tuple[float, bool]:
    """
    11. Delivery Delay Probability & Total Fulfillment Duration
    Simulates end-to-end delivery timing from order placement to dropoff (`BR-091 to BR-098`).

    Formula: Total Duration = POS Acceptance + Kitchen Prep + Driver Assign + Transit + Traffic

    Args:
        branch_prep_time_minutes: Baseline kitchen prep time (10 to 25 mins).
        transit_distance_km: GPS distance in kilometers (0.5 to 18.0 km).
        weather_code: 'CLEAR', 'LIGHT_RAIN', or 'HEAVY_MONSOON_STORM'.
        current_hour: Hour of the day (0-23).

    Returns:
        Tuple[float, bool]: (total_duration_minutes, is_late_delivery_flag [>45m])
    """
    # 1. POS acceptance & Driver assignment latency
    pos_and_assign_m = round(random.uniform(1.2, 2.5), 2)

    # 2. Kitchen prep time with normal variance (`BR-030`)
    prep_variance = np.random.normal(0.0, branch_prep_time_minutes * 0.25)
    kitchen_prep_m = max(5.0, branch_prep_time_minutes + prep_variance)

    # 3. Transit speed and duration based on traffic & weather (`BR-097, BR-065`)
    # Base urban speed: ~25 km/h (0.416 km/min) off-peak, ~15 km/h during rush
    is_rush = (11 <= current_hour <= 13) or (17 <= current_hour <= 20)
    speed_km_per_min = 0.25 if is_rush else 0.42

    if weather_code == "HEAVY_MONSOON_STORM":
        speed_km_per_min *= 0.69  # Transit time increases +45% (`BR-065`)
        kitchen_prep_m *= 1.20
    elif weather_code == "LIGHT_RAIN":
        speed_km_per_min *= 0.83  # Transit time increases +20% (`BR-061`)

    transit_m = transit_distance_km / speed_km_per_min
    total_duration_minutes = round(pos_and_assign_m + kitchen_prep_m + transit_m, 1)

    # Late delivery threshold defined at > 45.0 minutes (`BR-098`)
    is_late = total_duration_minutes > 45.0
    return total_duration_minutes, is_late


def calculate_cancellation_probability_and_status(
    kitchen_load_ratio: float,
    weather_code: str = "CLEAR",
    payment_method: str = "GoPay/OVO E-Wallet",
    is_out_of_stock: bool = False
) -> Tuple[float, str]:
    """
    12. Cancellation Probability & Categorical Status Determination
    Evaluates whether an order attempt completes or cancels due to merchant overload,
    driver weather refusals, user aborts, or payment gateway failures (`BR-022, BR-067, BR-011`).

    Args:
        kitchen_load_ratio: Active store orders / seating capacity (e.g., 1.2).
        weather_code: Weather string.
        payment_method: Payment type string.
        is_out_of_stock: True if menu SKU unavailable.

    Returns:
        Tuple[float, str]: (cancellation_probability, resulting_order_status_id)
    """
    if is_out_of_stock:
        return 1.0, "CANCELLED_MERCHANT"  # (`BR-038`)

    prob_merchant = 0.02
    prob_driver = 0.015
    prob_user = 0.035
    prob_payment = 0.01

    # Kitchen overload (`BR-022`)
    if kitchen_load_ratio > 1.5:
        prob_merchant += 0.18

    # Weather driver refusals (`BR-067`)
    if weather_code == "HEAVY_MONSOON_STORM":
        prob_driver += 0.075

    # Payment friction (`BR-011`)
    if payment_method == "Cash on Delivery COD":
        prob_payment += 0.035
    elif payment_method == "Bank Transfer":
        prob_payment += 0.02

    total_cancel_prob = min(0.95, prob_merchant + prob_driver + prob_user + prob_payment)

    # Determine exact status if cancelled
    rand_val = random.random()
    if rand_val < total_cancel_prob:
        # Sample relative weights
        weights = [prob_merchant, prob_driver, prob_user, prob_payment]
        statuses = ["CANCELLED_MERCHANT", "CANCELLED_DRIVER", "CANCELLED_USER", "CANCELLED_PAYMENT_FAILED"]
        chosen_status = random.choices(statuses, weights=weights, k=1)[0]
        return total_cancel_prob, chosen_status
    else:
        return total_cancel_prob, "COMPLETED"


def generate_order_star_rating(
    fulfillment_duration_minutes: float,
    is_cancelled: bool = False
) -> Optional[float]:
    """
    13. Rating Generation Rule
    Enforces strict customer CSAT star rating distributions based directly on
    end-to-end delivery speed (`BR-101 to BR-105`).

    Rules:
        - Delivery < 25 minutes: Mostly 5 stars (90% 5, 8% 4, 2% 3)
        - 25-40 minutes: Mostly 4-5 stars (65% 5, 28% 4, 5% 3, 2% 2)
        - 40-60 minutes: Mostly 3-4 stars (15% 5, 40% 4, 30% 3, 10% 2, 5% 1)
        - Above 60 minutes: Mostly 1-3 stars (2% 5, 8% 4, 25% 3, 40% 2, 25% 1)
        - Cancelled orders strictly receive NULL (None).
    """
    if is_cancelled or fulfillment_duration_minutes is None:
        return None  # (`BR-105`)

    dur = float(fulfillment_duration_minutes)
    stars = [5.0, 4.0, 3.0, 2.0, 1.0]

    if dur < 25.0:
        weights = [0.90, 0.08, 0.02, 0.00, 0.00]
    elif dur <= 40.0:
        weights = [0.65, 0.28, 0.05, 0.02, 0.00]
    elif dur <= 60.0:
        weights = [0.15, 0.40, 0.30, 0.10, 0.05]
    else:  # Above 60 minutes (`BR-104`)
        weights = [0.02, 0.08, 0.25, 0.40, 0.25]

    chosen_star = random.choices(stars, weights=weights, k=1)[0]
    return float(chosen_star)


def simulate_driver_assignment(
    drivers_df: pd.DataFrame,
    branch_city: str,
    weather_code: str = "CLEAR",
    current_hour: int = 12
) -> Dict[str, Union[str, float, int]]:
    """
    14. Driver Assignment Logic
    Matches an available courier in the branch's operating city (`BR-093, BR-099`).
    Simulates weather supply drops (`BR-063`) and computes driver earning payout (`BR-100`).

    Args:
        drivers_df: DataFrame of drivers with 'driver_id', 'city', 'status', 'vehicle'.
        branch_city: Operating city string of the restaurant branch.
        weather_code: Weather string.
        current_hour: Hour of the day.

    Returns:
        Dict: Assigned driver metadata including driver_id, assignment_latency_sec, and surge_bonus.
    """
    # Filter active drivers in the branch city
    active_city_drivers = drivers_df[
        (drivers_df["city"] == branch_city) & (drivers_df["status"] == "Active")
    ]

    if len(active_city_drivers) == 0:
        # Fallback if city subset empty during standalone unit testing
        assigned_driver_id = f"DRV-FALLBACK-{random.randint(100, 999)}"
        vehicle = "Motorcycle"
    else:
        sample_row = active_city_drivers.sample(n=1).iloc[0]
        assigned_driver_id = str(sample_row["driver_id"])
        vehicle = str(sample_row["vehicle"])

    # Latency math (`BR-093, BR-066`)
    base_latency = random.randint(40, 90)
    surge_bonus = 0.0

    if weather_code == "HEAVY_MONSOON_STORM":
        base_latency = int(base_latency * 2.1)
        surge_bonus = 15000.0
    elif (11 <= current_hour <= 13) or (17 <= current_hour <= 20):
        base_latency = int(base_latency * 1.3)
        surge_bonus = 5000.0

    return {
        "driver_id": assigned_driver_id,
        "vehicle": vehicle,
        "assignment_latency_seconds": base_latency,
        "driver_surge_bonus_amount": surge_bonus,
    }


def calculate_promotion_effectiveness_lift(
    promo_type: str,
    discount_value: float,
    customer_segment: str
) -> Dict[str, float]:
    """
    15. Promotion Effectiveness
    Calculates exact behavioral lift in repeat frequency (`+35%`), basket size (`+1.5 items`),
    and AOV (`+30% GMV`) driven by specific voucher types (`BR-072, BR-073, BR-077`).

    Args:
        promo_type: 'Voucher', 'Discount', 'Cashback', or 'Free Delivery'.
        discount_value: Numerical discount amount or percentage.
        customer_segment: Customer behavioral segment string.

    Returns:
        Dict[str, float]: Lift multipliers for basket_size_items, subtotal_gmv, and repeat_order_prob.
    """
    if promo_type == "Free Delivery":
        # Free delivery drives highest top-of-funnel conversion (`BR-077`)
        return {
            "basket_size_lift": 1.20,
            "subtotal_gmv_lift": 1.15,
            "repeat_order_prob_lift": 1.35,
        }
    elif promo_type in ["Voucher", "Discount"]:
        # Flat/percentage food discounts drive users to add extra sides/drinks (`BR-073`)
        return {
            "basket_size_lift": 1.45,
            "subtotal_gmv_lift": 1.30,
            "repeat_order_prob_lift": 1.30,
        }
    elif promo_type == "Cashback":
        # Cashback drives long-term repeat loyalty rather than immediate basket surge
        return {
            "basket_size_lift": 1.10,
            "subtotal_gmv_lift": 1.10,
            "repeat_order_prob_lift": 1.45,
        }
    else:
        return {
            "basket_size_lift": 1.00,
            "subtotal_gmv_lift": 1.00,
            "repeat_order_prob_lift": 1.00,
        }
