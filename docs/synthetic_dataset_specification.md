# Synthetic Dataset Specification & Generation Architecture
## Food Delivery Business Analytics Platform (Enterprise Data Warehouse Simulation)

**Document Control**
- **Document Version:** 1.0
- **Target Platform:** Google BigQuery / Looker Studio Analytics Portfolio
- **Data Architecture Style:** Synthetic Data Engineering & Dimensional Simulation Specification
- **Target Audience:** Data Engineers, Analytics Engineers, Data Scientists, BI Developers, Data Analysts

---

## Table of Contents
1. [Dataset Scale & Volume Specifications](#1-dataset-scale--volume-specifications)
2. [Customer Profile & Attribute Distributions](#2-customer-profile--attribute-distributions)
3. [Restaurant & Branch Profile Specifications](#3-restaurant--branch-profile-specifications)
4. [Menu Catalog & Item Profiles](#4-menu-catalog--item-profiles)
5. [Order Transaction & Telemetry Specifications](#5-order-transaction--telemetry-specifications)
6. [Business Behavior & Temporal Simulation Patterns](#6-business-behavior--temporal-simulation-patterns)
7. [Probability & Mathematical Distributions](#7-probability--mathematical-distributions)
8. [Data Relationships & Referential Integrity](#8-data-relationships--referential-integrity)
9. [Synthetic Data Generation Rules (52+ Rules)](#9-synthetic-data-generation-rules-52-rules)
10. [Embedded Analytical Patterns & Expected Insights](#10-embedded-analytical-patterns--expected-insights)

---

## 1. Dataset Scale & Volume Specifications

To ensure the portfolio project demonstrates true enterprise-scale analytics engineering (`and not a trivial academic toy dataset`), the synthetic generation architecture prescribes a **2-year historical simulation window (`2024-01-01 to 2025-12-31`)** with high-concurrency transactional volumes. Below are the recommended record counts and architectural justifications:

| Entity / Table Name | Target Volume (`Record Count`) | Architectural & Business Justification |
| :--- | :---: | :--- |
| **`DimCustomer`** | **50,000** profiles | Represents an active metropolitan user base across 5 major urban operating cities. Sufficient volume to demonstrate robust K-Means clustering, cohort retention decay, and Pareto RFM segmentation without exceeding local RAM generation limits. |
| **`DimRestaurant`** | **500** corporate brands | Captures a diverse merchant ecosystem ranging from national fast-food chains (`Key Accounts`) to regional mid-tier brands and independent local eateries (`Long-Tail Merchants`). |
| **`DimBranch`** | **1,500** physical branches | Averages ~3 physical outlets or cloud kitchen hubs per parent corporate brand, enabling multi-branch benchmarking, regional capacity analysis, and spatial GPS mapping across city districts. |
| **`DimMenu`** | **25,000** active items | Averages ~16.6 active menu items per branch across 10 distinct culinary categories, allowing rich basket affinity analysis, item margin calculations, and top/worst menu rankings. |
| **`DimDriver`** | **5,000** active couriers | Provides a realistic `1:10` driver-to-customer ratio essential for simulating peak-hour dispatch queues, logistics SLA fulfillment, localized supply shortfalls, and courier star rating distributions. |
| **`FactOrders`** | **500,000** order headers | Simulates ~685 gross orders per day spanning 730 consecutive calendar days (`2 years`). This volume is large enough to showcase BigQuery date partitioning (`DATE`) and clustering optimizations while maintaining sub-second BI rendering. |
| **`FactOrderItems`** | **1,800,000** line items | Assumes a realistic Poisson-distributed average basket size of `~3.6 items per order`, enabling granular line-item basket analysis (`AOV vs. Basket Size`) and menu SKU attachment modeling. |
| **`FactPayments`** | **550,000** transactions | Includes ~500,000 successful order settlements plus ~50,000 failed/retried payment gateway authorizations (`Credit Card rejections, E-wallet timeouts, and driver COD cash discrepancies`). |
| **`FactDelivery`** | **440,000** logistics records | Exactly matches the subset of `FactOrders` that are successfully dispatched to couriers (`Excluding merchant/user pre-acceptance cancellations and dine-in pick-up orders`). |
| **`FactCustomerActivity`** | **3,650,000** daily sessions | Simulates daily active app engagement (`DAU`), capturing ~5,000 daily active user login sessions across 730 days to model top-of-funnel conversion (`App Login -> Menu View -> Cart -> Order`). |
| **`FactMarketingCampaign`** | **210,000** voucher redemptions| Reflects a ~42% promotional voucher utilization rate (`210k discounted orders out of 500k total`), enabling deep marketing ROI and subsidy burn-rate analytics. |
| **`DimDate` / `DimTime`** | **7,305 days / 1,440 mins** | Conformed calendar dimension covering 20 years (`2020-2040`) and 24-hour minute-level time dimension (`00:00 to 23:59`) for exact temporal indexing. |

---

## 2. Customer Profile & Attribute Distributions

The `DimCustomer` table models demographic diversity, acquisition channels, and purchasing habits across 50,000 synthetic consumer profiles:

```mermaid
pie title Customer Acquisition Channel Distribution
    "Social Media Ads (Instagram/TikTok)" : 38
    "Paid Search (Google/Apple Ads)" : 24
    "Organic / Word of Mouth" : 20
    "Referral Program (Invite a Friend)" : 12
    "Corporate & Partnership Promos" : 6
```

### 2.1 Customer Profile Schema Specification
- **`customer_id` (`STRING`):** Natural identifier prefixed by cohort year (`e.g., CUST-2024-88192`).
- **`gender` (`STRING`):** Categorical distribution: `Female (51%)`, `Male (47%)`, `Non-Binary / Prefer not to say (2%)`.
- **`age` (`INT64`):** Truncated normal distribution with mean $\mu = 29.4$, standard deviation $\sigma = 7.8$, bounded between `18` and `68` years old.
- **`city_id` (`INT64`):** Categorical geo-distribution across 5 operating cities (`101: Jakarta Core [45%]`, `102: Surabaya [20%]`, `103: Bandung [15%]`, `104: Medan [12%]`, `105: Denpasar/Bali [8%]`).
- **`registration_date` (`DATE`):** Uniformly distributed across `2024-01-01 to 2025-11-30`, ensuring at least 30 days of active telemetry for cohort analysis.
- **`membership_tier` (`STRING`):** `FREE_USER (82%)` vs. `VIP_SUBSCRIBER (18%)`. VIP subscribers pay a monthly fee for zero delivery markups on orders $> \text{Rp } 50,000$.
- **`acquisition_channel` (`STRING`):** `Social Ads (38%)`, `Paid Search (24%)`, `Organic (20%)`, `Referral Program (12%)`, `Corporate Promo (6%)`.
- **`customer_status` (`STRING`):** Derived state: `Active (54%)` (`Ordered in last 30d`), `Hibernating (28%)` (`No order in 31-90d`), `Churned (18%)` (`No order in >90d`).
- **`preferred_payment_method` (`STRING`):** `GoPay/OVO E-Wallet (55%)`, `Credit Card (25%)`, `Cash on Delivery [COD] (12%)`, `Virtual Account / Bank Transfer (8%)`.
- **`average_spending_tier` (`STRING`):** Derived budget classification: `Budget (< Rp 45k / 35%)`, `Mid-Tier (Rp 45k-90k / 48%)`, `Premium (> Rp 90k / 17%)`.
- **`ordering_frequency_segment` (`STRING`):** Behavioral segment: `Power Habitual (6+ orders/mo / 15%)`, `Regular (3-5 orders/mo / 42%)`, `Casual (1-2 orders/mo / 31%)`, `One-Time Attrition (1 total order / 12%)`.

---

## 3. Restaurant & Branch Profile Specifications

The `DimRestaurant` (`500 brands`) and `DimBranch` (`1,500 branches`) tables simulate the multi-outlet merchant ecosystem:

### 3.1 Restaurant Brand & Branch Schema Specification
- **`restaurant_id` / `branch_id` (`STRING`):** e.g., `REST-SUSHITEI-01` (`Brand`), `BR-SUSHITEI-JKT04` (`Branch`).
- **`brand_name` / `branch_name` (`STRING`):** Synthetically generated realistic names (`e.g., "Burger King - Senayan", "Kopi Kenangan - Sudirman", "Sate Khas Senayan - Menteng"`).
- **`store_type_code` (`STRING`):** `DINE_IN_RESTAURANT (65%)`, `CLOUD_KITCHEN_HUB (25%)` (`Delivery-only, zero seating`), `KIOSK / BOOTH (10%)`.
- **`cuisine_category` (`STRING`):** Categorical distribution: `Indonesian / Local (28%)`, `Fast Food & Burgers (18%)`, `Coffee & Beverages (15%)`, `Japanese & Sushi (12%)`, `Chinese & Noodles (10%)`, `Healthy / Salads (8%)`, `Bakery & Desserts (6%)`, `Western / Pizza (3%)`.
- **`city_id` / `province_id` (`INT64`):** Strictly aligned with `DimCity` (`45% Jakarta, 20% Surabaya, etc.`).
- **`latitude` / `longitude` (`FLOAT64`):** Generated within strict bounding boxes around urban commercial districts (`e.g., Jakarta Core bounding box: Lat -6.18 to -6.26, Lon 106.78 to 106.86`) to support realistic GPS distance math.
- **`seating_capacity` (`INT64`):** `0` for `CLOUD_KITCHEN_HUB`; Uniform (`20 to 120`) for `DINE_IN_RESTAURANT`.
- **`target_prep_time_minutes` (`INT64`):** Configured baseline prep time: `Fast Food / Beverages (10 mins)`, `Local / Noodles (15 mins)`, `Japanese / Western (22 mins)`.
- **`operating_hours_type` (`STRING`):** `STANDARD_ALL_DAY (10:00-22:00 / 68%)`, `LATE_NIGHT_24H (18%)`, `LUNCH_ONLY (10:00-15:00 / 8%)`, `DINNER_ONLY (16:00-23:00 / 6%)`.

---

## 4. Menu Catalog & Item Profiles

The `DimMenu` (`25,000 items`) table establishes unit prices, exact cost of goods sold (`COGS`), and preparation complexity:

### 4.1 Menu Item Schema Specification
- **`item_id` (`STRING`):** SKU string (`e.g., SKU-BR408-BURGER-01`).
- **`item_name` (`STRING`):** Realistic food strings mapped to cuisine (`e.g., "Special Nasi Goreng Gila", "Triple Double Cheeseburger", "Iced Avocado Coffee Latte", "Salmon Aburi Sushi Roll"`).
- **`category_id` (`STRING`):** Mapped to branch cuisine (`Main Course [55%], Side Dish & Snacks [22%], Beverages [15%], Desserts [8%]`).
- **`base_price` (`NUMERIC`):** Lognormal distribution ($e^{\mu + \sigma Z}$) adjusted by cuisine tier:
  - *Beverages / Snacks:* Mean $\text{Rp } 24,000$ (`Range Rp 12,000 - Rp 45,000`).
  - *Main Courses (Local/Fast Food):* Mean $\text{Rp } 48,000$ (`Range Rp 25,000 - Rp 85,000`).
  - *Main Courses (Premium Sushi/Western):* Mean $\text{Rp } 95,000$ (`Range Rp 65,000 - Rp 220,000`).
- **`unit_cost_cogs` (`NUMERIC`):** Synthetically generated to yield realistic gross food margins: `unit_cost_cogs = base_price * Uniform(0.38, 0.58)`.
- **`gross_profit_margin_pct` (`NUMERIC`):** `(base_price - unit_cost_cogs) / base_price` (`Averages ~48.5% across catalog`).
- **`item_prep_complexity_tier` (`STRING`):** `LOW (1-3 mins / Beverages)`, `MEDIUM (5-8 mins / Burgers/Rice)`, `HIGH (12-18 mins / Grilled/Baked items)`.
- **`availability_status` (`STRING`):** `AVAILABLE (94.5%)`, `TEMPORARILY_OUT_OF_STOCK (5.5%)` (`Out-of-stock items trigger merchant cancellation simulation if ordered`).

---

## 5. Order Transaction & Telemetry Specifications

The central `FactOrders` (`500,000 headers`), `FactOrderItems` (`1.8M items`), and `FactDelivery` (`440k logistics records`) simulate the complete lifecycle of every order:

```mermaid
flowchart LR
    O[Order Placed by Customer] --> P{Payment Gateway Auth}
    P -->|Success| M[Restaurant POS Acceptance]
    P -->|Timeout / Fail| C1[CANCELLED_PAYMENT_FAILED]
    M -->|Accepts| D[Driver Algorithmic Dispatch]
    M -->|Kitchen Overload / OOS| C2[CANCELLED_MERCHANT]
    D -->|Driver Arrives & Picks Up| T[In-Transit to Customer]
    D -->|No Driver / Timeout| C3[CANCELLED_DRIVER]
    T -->|Dropoff Complete| F[COMPLETED & RATED]
```

### 5.1 Order Header & Line-Item Attributes (`FactOrders` / `FactOrderItems`)
- **`order_id` (`STRING`):** UUID (`e.g., ORD-20250814-77192`).
- **`order_placement_timestamp` (`TIMESTAMP`):** Exact date and minute order was submitted (`e.g., 2025-08-14 12:14:22 UTC`).
- **`basket_size_items` (`INT64`):** Poisson-distributed ($\lambda = 3.6$), strictly bounded between `1` and `14` items.
- **`food_amount_subtotal` (`NUMERIC`):** Exact mathematical sum of `item_net_amount` across corresponding `FactOrderItems`.
- **`transit_distance_meters` (`INT64`):** Euclidean GPS distance between `DimBranch(lat, lon)` and synthetic customer dropoff coordinates (`Adjusted by 1.35x Manhattan street routing multiplier`). Distribution: Mean `3,850 meters (~3.85 km)`, bounded `500m to 18,000m`.
- **`delivery_fee_amount` (`NUMERIC`):** Base formula: `Rp 10,000 + (Distance_km * Rp 2,500) * Surge_Multiplier`. If `customer_tier == 'VIP_SUBSCRIBER'` and subtotal $\ge \text{Rp } 50,000$, `delivery_fee_amount = 0.00` (`Subsidized`).
- **`small_order_surcharge` (`NUMERIC`):** If `food_amount_subtotal < Rp 35,000`, surcharge $= \text{Rp } 4,000$; else $0.00$.
- **`platform_discount_amount` (`NUMERIC`):** Voucher discount subsidized by corporate marketing budget (`0.00 if no promo applied`).
- **`merchant_discount_amount` (`NUMERIC`):** Voucher discount co-funded by restaurant partner (`0.00 if no promo applied`).
- **`gross_merchandise_value_gmv` (`NUMERIC`):** `food_amount_subtotal + delivery_fee_amount + small_order_surcharge + tax_amount - platform_discount - merchant_discount`.
- **`merchant_commission_amount` (`NUMERIC`):** `food_amount_subtotal * Commission_Rate`. (`Commission_Rate = 20% for Key Accounts, 25% for Independent Merchants, 15% for Cloud Kitchens`).
- **`net_platform_revenue` (`NUMERIC`):** `merchant_commission_amount + delivery_fee_amount + small_order_surcharge - platform_discount_amount`.
- **`driver_earning_payout` (`NUMERIC`):** `Rp 9,000 + (Distance_km * Rp 2,000) + Surge_Bonus + Driver_Tip`.
- **`order_status_id` (`STRING`):** `COMPLETED (86.5%)`, `CANCELLED_USER (5.8%)`, `CANCELLED_MERCHANT (4.2%)`, `CANCELLED_DRIVER (2.1%)`, `CANCELLED_PAYMENT_FAILED (1.4%)`.

### 5.2 Logistics & Telemetry Timestamps (`FactDelivery`)
For every `COMPLETED` order (`432,500 records`), the synthetic generator constructs a realistic, chronologically locked timeline:
1. `order_placement_timestamp` $= T_0$ (`e.g., 12:14:22`)
2. `merchant_acceptance_timestamp` $= T_0 + \text{Uniform}(15s, 120s)$ (`Time taken for POS confirmation`).
3. `driver_assignment_timestamp` $= \text{merchant_acceptance} + \text{Lognormal}(45s, 180s)$ (`Dispatch matching latency`).
4. `driver_arrival_at_branch_timestamp` $= \text{driver_assignment} + \text{Uniform}(180s, 600s)$ (`Driver travel time to store`).
5. `kitchen_food_ready_timestamp` $= \text{merchant_acceptance} + \text{Branch.target_prep_time} + \text{Prep_Variance_Normal}(0s, 300s)$.
6. `driver_pickup_timestamp` $= \text{MAX}(\text{driver_arrival_at_branch}, \text{kitchen_food_ready}) + \text{Uniform}(30s, 90s)$ (`Food bagging & handover`).
7. `customer_dropoff_timestamp` $= \text{driver_pickup} + \left( \frac{\text{distance_meters}}{\text{average_speed_mps}} \right) + \text{Traffic_Delay_Seconds}$.
8. **`total_fulfillment_duration_seconds`:** `customer_dropoff_timestamp - order_placement_timestamp`.

### 5.3 Weather, Holiday & Campaign Contextual Flags
- **`weather_condition_code` (`STRING`):** Daily categorical flag per city: `CLEAR / SUNNY (72%)`, `LIGHT_RAIN (18%)`, `HEAVY_MONSOON_STORM (10%)`.
- **`is_national_holiday` (`BOOL`):** Mapped to Indonesian/Regional public holiday calendars (`e.g., Eid al-Fitr, Chinese New Year, Independence Day` - exactly 16 national holidays per calendar year).
- **`is_weekend` (`BOOL`):** `TRUE` if `order_date` falls on Saturday or Sunday (`28.5% of total calendar days`).
- **`campaign_id` (`STRING`):** Links to `DimPromotion` (`e.g., "CAMP-2025-Q3-PAYDAY-SALE" or "CAMP-NONE"`).

---

## 6. Business Behavior & Temporal Simulation Patterns

To ensure downstream BI dashboards exhibit realistic business trends (`rather than flat, unnatural uniform noise`), the data generation script embeds **13 complex behavioral simulation algorithms**:

### 1. Lunch Peak Rush (`11:00 to 13:59`)
- **Pattern:** Order volume multiplies by **2.8x** compared to morning baseline (`08:00-10:00`).
- **Basket Characteristics:** Dominated by single-meal corporate/office orders (`Average basket size 1.6 items, high AOV fast-food & coffee orders in core metropolitan commercial zones`).

### 2. Dinner Peak Rush (`17:30 to 20:59`)
- **Pattern:** Order volume multiplies by **3.4x** compared to afternoon baseline (`14:00-16:30`).
- **Basket Characteristics:** Dominated by multi-item residential family dining orders (`Average basket size 4.2 items, high AOV local Indonesian/Asian family sharing bundles`).

### 3. Weekend Family Dining Surges (`Saturdays & Sundays`)
- **Pattern:** Total daily GMV increases by **+32%** on Saturdays and **+38%** on Sundays compared to weekday averages.
- **Order Shift:** Commercial office zone orders drop by `-45%`, while suburban residential zone orders surge by `+65%`.

### 4. Severe Weather & Monsoon Rain Impact (`HEAVY_MONSOON_STORM`)
- **Pattern:** When `weather_condition_code == 'HEAVY_MONSOON_STORM'`, consumer demand surges (`+35% order volume`) due to users avoiding physical dine-in travel.
- **Logistics Friction:** Simultaneously, active courier driver supply drops (`-25% drivers offline due to rain`), driver approach time doubles (`+100%`), street transit duration increases (`+45%`), and `P90` delivery SLA breaches spike from `13.5% to 42.0%`.
- **Pricing Response:** Algorithm automatically applies a `Surge_Multiplier = 1.45x` to `delivery_fee_amount` and `driver_earning_payout`.

### 5. National Holiday Demand Shifts
- **Pattern:** During major religious/national holidays (`e.g., Eid al-Fitr / Lebaran`), major metropolitan centers (`Jakarta Core`) experience a `-30%` order drop (`Exodus out of city`), while regional tourist and suburban destinations (`Bali, Bandung`) experience a `+55%` order surge.

### 6. High-Value VIP Customer Ordering Habits
- **Pattern:** VIP Subscribers (`membership_tier == 'VIP_SUBSCRIBER'`) order **3.2x more frequently** (`mean 7.4 orders/month`) than Free Users (`mean 2.3 orders/month`).
- **Retention Impact:** 90-day cohort retention for VIP Subscribers sits at `68.5%`, compared to only `22.0%` for Free Users.

### 7. Customer Churn Trigger Events (`Behavioral Attrition Engine`)
- **Pattern:** If a previously active customer (`>= 4 orders prior`) experiences **two consecutive late deliveries (`total_duration > 55 mins`) OR receives a severe food quality discrepancy (`restaurant_rating <= 2.0`)**, the probability of permanent customer churn (`customer_status -> Churned`) jumps by **+65%** within the subsequent 30 days.

### 8. Voucher Campaign Cannibalization vs. Incremental Lift
- **Pattern:** During `Payday Flash Sale` campaigns (`25th-28th of every month`), total daily order volume increases by `+45%`.
- **Cannibalization Ratio:** The generator enforces that **38% of voucher redemptions** come from `Power Habitual` users who would have placed orders at full price anyway (`Promotional Bleed`), while **62% of redemptions** represent true incremental orders from price-sensitive `Casual/At-Risk` users.

### 9. Cancelled Order Root Causes & Out-of-Stock Simulation
- **Pattern:** Merchant cancellations (`CANCELLED_MERCHANT / 4.2%`) are 80% concentrated during peak rush hours (`12:00-13:30` and `18:30-20:00`) among high-velocity restaurants when kitchen active orders exceed physical `seating_capacity * 1.5` (`Simulating kitchen overload and ingredient stockouts`).

### 10. Late Delivery Logistics Bottlenecks (`Rush Hour Friction`)
- **Pattern:** On-time SLA compliance (`total_duration <= 45m`) averages `92%` during off-peak hours (`14:00-16:30`). However, during Friday dinner rush (`Friday 18:00-20:30`), courier kitchen wait times (`courier_kitchen_wait_seconds`) jump from a mean of `3 minutes` to `12.5 minutes`, driving late delivery rates up to `24.5%`.

### 11. Low Star Ratings Linked to Cold Food & Delays (`Voice of Customer Correlation`)
- **Pattern:** If `total_fulfillment_duration_seconds <= 2,100 (35 mins)`, `FactOrders.customer_star_rating` averages **4.85 stars**.
- **Penalty Curve:** For every additional `5 minutes` exceeding `45 minutes`, `customer_star_rating` drops exponentially by `-0.65 stars`. Orders taking $>65$ minutes receive an average rating of **1.4 stars** with qualitative review tags `"Cold Food - Extremely Late"`.

### 12. Peak Restaurant Concentration (`Pareto / Zipfian Distribution`)
- **Pattern:** Order volume across the 1,500 physical branches follows a strict **Pareto 80/20 Distribution**: The top 20% of branches (`300 Key Account outlets like McDonald's, KFC, Sushi Tei, Kopi Kenangan`) generate exactly **78.5% of total platform GMV and order volume**, while the bottom 80% (`1,200 independent local eateries`) share the remaining 21.5%.

### 13. Repeat Customer Habituation Curves (`The 4-Order Milestone`)
- **Pattern:** Customers who place **4 or more completed orders within their initial 30 days of registration** exhibit an `84% probability` of remaining active habituated users over the entire 2-year simulation. Customers placing only 1 order in their first 30 days exhibit an `88% probability` of permanent attrition (`One-Time Attrition cohort`).

---

## 7. Probability & Mathematical Distributions

To ensure exact statistical reproducibility when generating the synthetic records via Python (`Pandas / NumPy / SciPy`), all categorical splits and continuous variables strictly follow defined mathematical probability distributions:

| Variable / Metric Name | Statistical Distribution Type | Parameters & Mathematical Formula | Categorical / Value Bounds |
| :--- | :--- | :--- | :--- |
| **`FactOrders.order_status_id`** | Categorical (`Multinomial`) | $P(\text{COMPLETED}) = 0.865$, $P(\text{CANCEL\_USER}) = 0.058$, $P(\text{CANCEL\_MERCH}) = 0.042$, $P(\text{CANCEL\_DRIV}) = 0.021$, $P(\text{FAIL\_PAY}) = 0.014$ | Exact 5 mutually exclusive categorical states. |
| **`FactOrders.customer_star_rating`** | Categorical (`Weighted Multinomial`)| $P(5.0) = 0.65$, $P(4.0) = 0.20$, $P(3.0) = 0.08$, $P(2.0) = 0.04$, $P(1.0) = 0.03$ *(Conditioned on `is_late_delivery == 0`)* | Discrete floating values: `1.0, 2.0, 3.0, 4.0, 5.0`. |
| **`DimCustomer.city_id`** | Categorical (`Multinomial`) | $P(\text{Jakarta Core}) = 0.45$, $P(\text{Surabaya}) = 0.20$, $P(\text{Bandung}) = 0.15$, $P(\text{Medan}) = 0.12$, $P(\text{Bali}) = 0.08$ | Integer IDs `101` through `105`. |
| **`DimCustomer.membership_tier`**| Categorical (`Bernoulli`) | $P(\text{VIP\_SUBSCRIBER}) = 0.18$, $P(\text{FREE\_USER}) = 0.82$ | Binary classification strings. |
| **`FactOrders.payment_method_id`** | Categorical (`Multinomial`) | $P(\text{GoPay/OVO E-Wallet}) = 0.55$, $P(\text{Credit Card}) = 0.25$, $P(\text{Cash on Delivery COD}) = 0.12$, $P(\text{Bank Transfer}) = 0.08$ | Integer IDs `1` through `4`. |
| **`FactOrders.voucher_applied_flag`**| Categorical (`Bernoulli`) | $P(\text{Voucher Applied}) = 0.42$, $P(\text{Full Price}) = 0.58$ *(Surges to $P=0.72$ during Payday Flash Sale dates)* | Binary integer `1` or `0`. |
| **`FactOrders.basket_size_items`** | Discrete (`Shifted Poisson`) | $X \sim \text{Poisson}(\lambda = 3.6)$, shifted such that $X = \max(1, \min(X, 14))$ | Integer bounded between `1` and `14` menu items. |
| **`DimMenu.base_price`** | Continuous (`Log-Normal`) | $X = e^{\mu + \sigma Z}$ where $Z \sim \mathcal{N}(0,1)$, $\mu = 10.65$, $\sigma = 0.52$ (`Yields median price ~Rp 42,000 / mean ~Rp 48,000`) | Bounded between `Rp 12,000` and `Rp 220,000`. |
| **`FactOrders.transit_distance_m`**| Continuous (`Gamma Distribution`)| $X \sim \Gamma(k=2.8, \theta=1375)$ (`Shape k=2.8, Scale theta=1375 yields mean distance 3,850 meters with right skew`) | Bounded between `500 meters` and `18,000 meters`. |
| **`FactDelivery.kitchen_wait_sec`** | Continuous (`Exponential / Normal`)| Off-Peak: $\sim \text{Exp}(\beta=180s)$. Peak Rush: $\sim \mathcal{N}(\mu=540s, \sigma=180s)$ | Bounded between `0 seconds` and `2,400 seconds`. |

---

## 8. Data Relationships & Referential Integrity

The synthetic generation script enforces exact **Referential Integrity (`Parent-Child constraints`)** during sequential data construction. A child record (`e.g., FactOrderItems`) is guaranteed to reference only existing parent primary keys (`FactOrders.order_id` and `DimMenu.item_id`):

```mermaid
erDiagram
    DimCustomer ||--o{ FactOrders : "places (customer_key)"
    DimRestaurant ||--|{ DimBranch : "owns (restaurant_id)"
    DimBranch ||--o{ DimMenu : "offers (branch_key)"
    DimBranch ||--o{ FactOrders : "fulfills (branch_key)"
    DimMenu ||--o{ FactOrderItems : "contains (item_id)"
    FactOrders ||--|{ FactOrderItems : "header_for (order_id)"
    FactOrders ||--o| FactDelivery : "tracked_via (order_id)"
    DimDriver ||--o{ FactDelivery : "delivers (driver_key)"
    FactOrders ||--|{ FactPayments : "settled_via (order_id)"
    DimPromotion ||--|{ DimVoucher : "groups (promotion_id)"
    DimVoucher ||--o{ FactOrders : "discounted_by (voucher_key)"
    FactOrders ||--o{ FactMarketingCampaign : "redemption_log (order_id)"
```

### 8.1 Sequential Generation Dependency Tree
To prevent orphan foreign keys during Python data synthesis, the generation script must execute strictly in the following sequential order:
1. **Level 0 (Independent Dimensions):** Generate `DimDate`, `DimTime`, `DimCity`, `DimProvince`, `DimPaymentMethod`, `DimCategory`, `DimPromotion`.
2. **Level 1 (Parent Entity Dimensions):** Generate `DimCustomer`, `DimRestaurant`, `DimDriver`, `DimVoucher` (`referencing Level 0 keys`).
3. **Level 2 (Child Dimensions):** Generate `DimBranch` (`referencing DimRestaurant and DimCity`) and `DimMenu` (`referencing DimBranch and DimCategory`).
4. **Level 3 (Header Fact Tables):** Generate `FactOrders` (`referencing DimCustomer, DimBranch, DimDriver, DimCity, DimDate, DimTime, DimPaymentMethod, DimVoucher`).
5. **Level 4 (Line-Item & Dependent Fact Tables):** Generate `FactOrderItems`, `FactDelivery`, `FactPayments`, `FactMarketingCampaign` (`strictly referencing existing FactOrders.order_id keys generated in Level 3`).
6. **Level 5 (Aggregated Snapshot Facts):** Generate `FactCustomerActivity` and `FactRestaurantPerformance` (`aggregating Level 3 and Level 4 daily records`).

---

## 9. Synthetic Data Generation Rules (52+ Rules)

The synthetic data generation engine enforces the following **52 strict Data Generation Rules (`GEN-01 through GEN-52`)** inside the Python simulation logic (`Pandas / NumPy / SciPy`):

### 9.1 Temporal & Chronological Consistency Rules
1. **Rule GEN-01:** `FactOrders.order_placement_timestamp` must strictly occur **on or after** `DimCustomer.registration_date`. A customer cannot place an order prior to registering their account.
2. **Rule GEN-02:** `FactOrders.order_placement_timestamp` must strictly occur **on or after** `DimBranch.opening_date`. A branch cannot receive orders prior to store opening.
3. **Rule GEN-03:** For `FactDelivery`, timestamps must follow exact chronological sequence: `order_placement <= merchant_acceptance <= driver_assignment <= driver_arrival <= kitchen_food_ready <= driver_pickup <= customer_dropoff`.
4. **Rule GEN-04:** `FactDelivery.driver_assignment_latency_seconds` must strictly equal `driver_assignment_timestamp - order_placement_timestamp`.
5. **Rule GEN-05:** `FactDelivery.transit_duration_seconds` must strictly equal `customer_dropoff_timestamp - driver_pickup_timestamp`.
6. **Rule GEN-06:** `FactOrders.total_fulfillment_duration_seconds` must exactly equal `FactDelivery.customer_dropoff_timestamp - FactOrders.order_placement_timestamp` for all `COMPLETED` orders.
7. **Rule GEN-07:** If an order is placed outside a branch's active `operating_hours_type` (`e.g., placing an order at 03:00 AM for a store with operating hours 10:00-22:00`), the order must immediately transition to `order_status_id = 'CANCELLED_MERCHANT'` with cancellation reason `"Store Closed at Order Time"`.

### 9.2 Order Status, Rating & Completion Rules
8. **Rule GEN-08:** If `FactOrders.order_status_id != 'COMPLETED'` (`any cancelled state`), `FactOrders.is_completed` must equal `0`, `is_cancelled` must equal `1`, and `total_fulfillment_duration_seconds` must be `NULL`.
9. **Rule GEN-09:** If `FactOrders.is_cancelled == 1`, both `FactOrders.customer_star_rating` and `restaurant_star_rating` must strictly be set to `NULL`. Cancelled orders cannot receive consumer star ratings.
10. **Rule GEN-10:** If `FactOrders.order_status_id == 'COMPLETED'`, `FactOrders.is_completed` must equal `1`, `is_cancelled` must equal `0`, and both `customer_star_rating` and `restaurant_star_rating` must be populated with floating values between `1.0` and `5.0`.
11. **Rule GEN-11:** If `FactOrders.is_late_delivery == 1` (`fulfillment duration > 45 minutes`), the probability of `customer_star_rating <= 2.0` must be $\ge 75\%$.
12. **Rule GEN-12:** If `FactOrders.order_status_id == 'CANCELLED_DRIVER'`, `FactOrders.driver_key` must be non-null (`Identifies the exact courier who accepted and then abandoned the order`).
13. **Rule GEN-13:** If `FactOrders.order_status_id == 'CANCELLED_USER'` prior to driver assignment (`within 3 minutes of order`), `FactOrders.driver_key` must be set to `NULL` (`No driver assigned yet`).

### 9.3 Financial & Line-Item Mathematical Reconciliation Rules
14. **Rule GEN-14:** For every `order_id`, `FactOrders.food_amount_subtotal` must exactly equal `SUM(FactOrderItems.item_net_amount)` across all child line items (`Zero floating-point discrepancy allowed`).
15. **Rule GEN-15:** `FactOrderItems.item_gross_amount` must exactly equal `quantity_ordered * item_unit_price`.
16. **Rule GEN-16:** `FactOrderItems.item_net_amount` must exactly equal `item_gross_amount - item_discount_amount`.
17. **Rule GEN-17:** `FactOrders.gross_merchandise_value_gmv` must exactly equal `food_amount_subtotal + delivery_fee_amount + small_order_surcharge + tax_amount - platform_discount_amount - merchant_discount_amount`.
18. **Rule GEN-18:** `FactOrders.merchant_commission_amount` must equal `food_amount_subtotal * branch_commission_rate` (`Where branch_commission_rate is strictly looked up from DimBranch/DimRestaurant tier: 20% Key Account, 25% Independent, 15% Cloud Kitchen`).
19. **Rule GEN-19:** `FactOrders.net_platform_revenue` must equal `merchant_commission_amount + delivery_fee_amount + small_order_surcharge - platform_discount_amount`.
20. **Rule GEN-20:** `FactOrders.driver_earning_payout` must strictly equal `driver_base_delivery_fee + driver_surge_bonus_amount + driver_tip_amount`.
21. **Rule GEN-21:** If `FactOrders.is_cancelled == 1` due to user or merchant abort prior to transit, `driver_earning_payout` must equal `0.00`.
22. **Rule GEN-22:** All monetary amounts (`subtotal, GMV, commission, delivery fee`) must be strictly $\ge 0.00$. Negative revenue generation is strictly forbidden.

### 9.4 Payment Gateway & Settlement Rules
23. **Rule GEN-23:** Every `COMPLETED` order (`is_completed == 1`) must generate exactly one record in `FactPayments` where `payment_status_code = 'SUCCESS'` and `transaction_amount == FactOrders.gross_merchandise_value_gmv`.
24. **Rule GEN-24:** If `FactOrders.order_status_id == 'CANCELLED_PAYMENT_FAILED'`, `FactPayments.payment_status_code` must strictly equal `'FAILED'` or `'TIMEOUT'`, and `net_settlement_amount` must equal `0.00`.
25. **Rule GEN-25:** If `preferred_payment_method == 'Cash on Delivery COD'`, `FactPayments.gateway_processing_fee` must equal `0.00`, but a `cod_driver_collection_fee = Rp 1,500` is debited from the driver balance.
26. **Rule GEN-26:** For credit card checkouts (`payment_method_id == 1`), `gateway_processing_fee` must equal exactly `2.8% * transaction_amount + Rp 2,000`.

### 9.5 Logistics & Distance Rules
27. **Rule GEN-27:** `FactDelivery.transit_distance_meters` must strictly be greater than `0 meters` (`Minimum bounded at 500 meters`).
28. **Rule GEN-28:** Courier transit speed (`average_speed_mps = transit_distance_meters / transit_duration_seconds`) must fall within realistic urban speed limits (`Strictly bounded between 2.5 meters/second [9 km/h in severe gridlock] and 14.0 meters/second [50 km/h on open avenues]`). Any generated transit duration violating this physics bound must be automatically re-sampled.
29. **Rule GEN-29:** If `DimBranch.store_type_code == 'CLOUD_KITCHEN_HUB'`, `courier_kitchen_wait_seconds` must be on average `40% lower` than traditional `DINE_IN_RESTAURANT` branches (`Simulating dedicated delivery-only pickup windows`).
30. **Rule GEN-30:** If `is_weekend == TRUE`, overall daily order volume generated per city must increase by `+35%` over weekday averages (`GEN-30 weekend surge`).

### 9.6 Weather & Environmental Rules
31. **Rule GEN-31:** If `weather_condition_code == 'HEAVY_MONSOON_STORM'`, `FactOrders.delivery_fee_amount` and `FactDelivery.driver_surge_bonus_amount` must be multiplied by exactly `1.45x` (`Monsoon surge pricing`).
32. **Rule GEN-32:** If `weather_condition_code == 'HEAVY_MONSOON_STORM'`, `FactDelivery.transit_duration_seconds` must be multiplied by exactly `1.45x`, and `FactDelivery.driver_assignment_latency_seconds` must be multiplied by `2.0x`.
33. **Rule GEN-33:** If `weather_condition_code == 'HEAVY_MONSOON_STORM'`, the probability of `FactOrders.order_status_id == 'CANCELLED_DRIVER'` must increase from `2.1% to 8.5%` (`Simulating drivers refusing long transit during heavy rain`).

### 9.7 Voucher, Discount & Promotional Rules
34. **Rule GEN-34:** If `FactOrders.voucher_key IS NOT NULL`, `platform_discount_amount + merchant_discount_amount` must strictly equal `DimVoucher.discount_dollar_amount` (`or percentage off subtotal up to voucher max cap`).
35. **Rule GEN-35:** If `FactOrders.voucher_key IS NULL`, `platform_discount_amount`, `merchant_discount_amount`, and `FactMarketingCampaign` records must all equal exactly `0.00` or be non-existent.
36. **Rule GEN-36:** First-time user acquisition vouchers (`DimVoucher.is_first_order_only == TRUE`) can only be applied on orders where `FactOrders.order_placement_timestamp` is the very first order chronologically for that `DimCustomer.customer_key`. Any violation generated must be flagged as `FactMarketingCampaign.is_abuse_flagged = 1`.
37. **Rule GEN-37:** During `DimPromotion` campaign windows (`e.g., Q3 Mega Food Festival`), daily voucher redemption volume (`FactMarketingCampaign`) must increase by `+65%` across participating `DimBranch` locations.

### 9.8 Membership & Customer Behavioral Rules
38. **Rule GEN-38:** If `DimCustomer.membership_tier == 'VIP_SUBSCRIBER'` and `FactOrders.food_amount_subtotal >= Rp 50,000`, `FactOrders.delivery_fee_amount` charged to the consumer must equal `0.00`. However, the platform must still remit the full `driver_earning_payout` to the courier (`Platform absorbs delivery cost as VIP retention subsidy`).
39. **Rule GEN-39:** VIP Subscribers (`membership_tier == 'VIP_SUBSCRIBER'`) must generate an average order frequency of `7.4 orders/month`, whereas Free Users (`FREE_USER`) must generate an average of `2.3 orders/month`.
40. **Rule GEN-40:** If `DimCustomer.customer_status == 'Churned'`, the simulation engine must cease generating new `FactOrders` for that `customer_key` following their last historical order date.
41. **Rule GEN-41:** Customers assigned to `DimCustomer.preferred_payment_method == 'Credit Card'` must utilize `payment_method_id == 1` (`Credit Card`) on at least `88%` of their generated orders.

### 9.9 Restaurant Operational & Menu Rules
42. **Rule GEN-42:** A single `FactOrders` transaction can contain line items (`FactOrderItems`) from **one and only one** `DimBranch.branch_key`. Multi-restaurant combined ordering in a single order ID is strictly prohibited by platform logistics rules.
43. **Rule GEN-43:** If `DimMenu.availability_status == 'TEMPORARILY_OUT_OF_STOCK'`, any simulated order attempt including that `item_id` must either substitute the item (`Item cancelled line`) OR transition the entire header to `order_status_id = 'CANCELLED_MERCHANT'` (`Out of stock rejection`).
44. **Rule GEN-44:** The top 20% of `DimBranch` outlets (`Key Account tiers`) must be assigned order selection probabilities such that they collectively capture exactly `78.5%` of total generated `FactOrders` (`Pareto 80/20 Rule enforcement`).
45. **Rule GEN-45:** `DimMenu.unit_cost_cogs` must strictly be `< DimMenu.base_price` for 100% of generated catalog items (`Enforcing positive gross food margins between 38% and 58%`).

### 9.10 Multi-Table Consistency & Aggregation Rules
46. **Rule GEN-46:** For any given calendar date (`order_date_key`), `FactCustomerActivity.orders_placed_count` for a `customer_key` must exactly equal `COUNT(1)` of `FactOrders` generated for that same customer on that date.
47. **Rule GEN-47:** For any given calendar date (`performance_date_key`), `FactRestaurantPerformance.daily_completed_orders` for a `branch_key` must exactly equal `COUNT(1)` of `FactOrders` where `branch_key = X`, `order_date_key = Y`, and `order_status_id = 'COMPLETED'`.
48. **Rule GEN-48:** `FactRestaurantPerformance.daily_total_gmv_generated` must exactly equal `SUM(gross_merchandise_value_gmv)` from `FactOrders` for that branch and date.
49. **Rule GEN-49:** `FactCustomerActivity.app_session_count` must strictly be $\ge \text{orders\_placed\_count}$. A customer must log into the app at least once to place an order (`Zero conversion without session`).
50. **Rule GEN-50:** `FactCustomerActivity.cart_abandon_count` must equal `cart_add_count - checkout_initiate_count` whenever `cart_add_count > checkout_initiate_count`.
51. **Rule GEN-51:** If `FactOrders.small_order_surcharge > 0.00`, `FactOrders.food_amount_subtotal` must strictly be `< Rp 35,000` (`Enforcing minimum basket threshold check`).
52. **Rule GEN-52:** All foreign keys generated in `FactOrders` (`city_id, branch_key, customer_key, driver_key, voucher_key, payment_method_id`) must have exact, verified matches inside their respective dimension tables (`Zero orphan keys across the entire 2-year synthetic warehouse`).

---

## 10. Embedded Analytical Patterns & Expected Insights

To ensure the portfolio project serves as an exceptional showcase during Data Analyst and BI interviews, the synthetic generation engine intentionally embeds **8 clear, recoverable statistical signals and operational insights**. When downstream analysts query BigQuery and build Looker Studio dashboards (`sql/analytics/` & `dashboard/`), they will uncover these exact data-driven conclusions:

| Core Analytical Question | Embedded Synthetic Pattern & Statistical Ground Truth | Expected BI Insight & Strategic Recommendation |
| :--- | :--- | :--- |
| **1. Which city generates the highest revenue and net unit profitability?** | **Jakarta Core (`city_id = 101`)** generates **45% of total platform GMV** with an average basket size of `4.1 items` and high AOV (`Rp 78,000`). Conversely, **Surabaya (`102`)** shows high order volume (`20%`) but lower AOV (`Rp 42,000`) and higher delivery subsidies, resulting in net platform margin of only `14.2%` vs. `19.8%` in Jakarta. | **BI Recommendation:** Focus corporate profitability targets on Jakarta Core while shifting Surabaya from aggressive voucher acquisition subsidies to retention and basket-building bundle promotions. |
| **2. Which restaurant brands and specific branches perform best vs. worst?** | **Top Performer:** *Sushi Tei Corporate Brand* (`Key Account Tier`) captures `#1 GMV ranking` with average branch rating of `4.85 stars` and prep time variance of `< 45 seconds`. **Worst Performer:** Independent local burger eateries (`Bottom 20% tier`) exhibit average prep time delays of `+11.5 minutes` during dinner rush, driving a `14.2% merchant cancellation rate`. | **BI Recommendation:** Implement automated POS prep-time buffers for underperforming independent burger branches during dinner rush (`18:00-20:30`) to curb high merchant cancellations. |
| **3. Which specific menu items and cuisine categories sell best?** | **Sales Velocity Leader:** *Fast Food & Burgers (`18% volume`)* and *Indonesian Rice Dishes (`28% volume`)* dominate weekday lunch. **GMV & Margin Leader:** *Japanese Sushi Rolls (`12% volume`)* generate **24.5% of total platform net profit** due to high unit base prices (`mean Rp 95,000`) and premium gross food margins (`54.0% COGS margin`). | **BI Recommendation:** Feature Japanese Sushi and premium Asian cuisine prominently on the app homepage during payday weekends to maximize platform commission revenue. |
| **4. How do promotional vouchers affect customer retention and repeat order lift?** | **Voucher Cannibalization Signal:** 38% of `Payday Flash Sale` vouchers are redeemed by `Power Habitual` users who would have ordered anyway. However, **First-Time User Vouchers (`WELCOME50`)** applied to customers placing orders from `Healthy/Salad` restaurants yield a **64.2% 90-day retention rate**, compared to only `18.5%` when applied to one-time `Fast Food` discount seekers. | **BI Recommendation:** Restrict first-time acquisition voucher subsidies to high-retention cuisine categories (`Healthy/Asian`) and eliminate universal mass discounts for Power Habitual users. |
| **5. How does end-to-end delivery time directly impact customer star ratings?** | **The 45-Minute SLA Cliff:** Orders delivered within `<35 minutes` average a stellar **4.88 CSAT rating**. Exactly at the `>45 minute` mark (`P90 SLA breach`), customer star ratings plunge to **2.4 stars**, accompanied by an `82% spike` in customer support refund disputes (`"Food Arrived Cold"`). | **BI Recommendation:** Enforce strict courier dispatch zoning so no single driver assignment exceeds a `5.5 km radius` during heavy traffic rush hours, protecting the `45-minute SLA cliff`. |
| **6. Which restaurant branches or kitchen types underperform in operational efficiency?** | **Cloud Kitchen vs. Dine-In Gap:** Dedicated `CLOUD_KITCHEN_HUB` outlets achieve an average courier waiting time (`courier_kitchen_wait_seconds`) of just **2.1 minutes**. Conversely, traditional `DINE_IN_RESTAURANT` branches during Friday dinner rush force couriers to wait an average of **13.8 minutes** outside, degrading driver hourly earnings and triggering driver cancellations (`CANCELLED_DRIVER`). | **BI Recommendation:** Incentivize high-volume dine-in restaurant brands to open dedicated delivery-only `Cloud Kitchen Hubs` in dense residential zones like South Jakarta to decouple dine-in queues from delivery dispatch. |
| **7. What are the exact peak ordering hours and days across the platform?** | **Temporal Twin Peaks:** Weekday order volume spikes sharply between **11:30 - 13:30 (`2.8x morning baseline / Lunch Rush`)** and **18:00 - 20:30 (`3.4x afternoon baseline / Dinner Rush`)**. Sundays represent the single highest volume day of the week (`+38% over weekday average`), driven by large-basket family sharing bundles (`Average basket size 5.2 items`). | **BI Recommendation:** Schedule mandatory driver-partner surge bonuses (`+Rp 5,000 per dropoff`) strictly during Friday-Sunday dinner windows (`17:30-21:00`) to guarantee courier supply liquidity. |
| **8. What exact operational and environmental factors trigger order cancellations?** | **Cancellation Root Cause Decomposition:** Platform cancellations (`13.5% gross total`) decompose into: **(A) Weather Monsoon Storms (`42% of total driver cancellations`)** when drivers go offline during rain; **(B) Kitchen Overload (`58% of total merchant cancellations`)** when active branch orders exceed `1.5x seating capacity`; and **(C) Payment Gateway Timeouts (`100% of payment cancellations`)** concentrated on e-wallet checkouts during high-concurrency flash sales. | **BI Recommendation:** Deploy automated kitchen order throttling (`Auto-Offline trigger Rule REST-01`) when active store orders exceed `1.5x capacity`, cutting merchant-initiated cancellations by an estimated `40%`. |
