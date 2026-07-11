# Enterprise Data Architecture & Dimensional Modeling Specification
## Food Delivery Business Analytics Platform (Google BigQuery Data Warehouse)

**Document Control**
- **Document Version:** 1.0
- **Target Platform:** Google BigQuery (Enterprise Data Warehouse)
- **Architecture Style:** Modern Dimensional Modeling (Kimball Star Schema / Lakehouse Architecture)
- **Target Audience:** Data Architects, Analytics Engineers, BI Developers, Data Engineers, Data Analysts

---

## Table of Contents
1. [Business Processes](#1-business-processes)
2. [Grain Definition](#2-grain-definition)
3. [Fact Tables Specification](#3-fact-tables-specification)
4. [Dimension Tables Specification](#4-dimension-tables-specification)
5. [Star Schema Architecture](#5-star-schema-architecture)
6. [Complete Data Dictionary](#6-complete-data-dictionary)
7. [Business Rules (40+ Rules)](#7-business-rules-40-rules)
8. [Data Quality & Validation Rules (40+ Rules)](#8-data-quality--validation-rules-40-rules)
9. [BigQuery Design Considerations](#9-bigquery-design-considerations)
10. [Future Scalability & Machine Learning Roadmap](#10-future-scalability--machine-learning-roadmap)

---

## 1. Business Processes

A multi-sided food delivery platform generates high-velocity transactional and behavioral telemetry across consumers, merchant partners, and courier drivers. The enterprise analytics data warehouse models eleven core business processes:

### 1.1 Customer Registration & Onboarding
- **Description:** Captures the lifecycle event when a new consumer downloads the mobile app, verifies their phone number/email, selects their home city/zone, and establishes a user profile.
- **Data Generated:** Profile metadata, acquisition marketing channel attributes, device operating system, initial geo-location, and consent preferences.

### 1.2 Order Placement & Checkout
- **Description:** Occurs when a consumer adds menu items to their digital shopping cart, selects delivery address, applies promotional voucher codes, and submits an order request to the platform.
- **Data Generated:** Order header record (`order_id`), line-item details (`item_id`, quantity, unit price), gross merchandise value (`GMV`), delivery fee calculation, and applied discount subsidies.

### 1.3 Payment Authorization & Settlement
- **Description:** Represents the transaction processing lifecycle where the platform interacts with external payment gateways (credit card processors, e-wallets, or cash-on-delivery driver verification) to authorize, lock, and capture funds.
- **Data Generated:** Payment transaction ID, payment gateway status (`SUCCESS`, `FAILED`, `PENDING`), payment method type, processing fee charges, and currency metadata.

### 1.4 Order Preparation (Merchant Operations)
- **Description:** Tracks the merchant-side operational workflow starting from exact order acceptance timestamp on the restaurant POS tablet through kitchen cooking, packaging, and marking the meal "Ready for Pickup."
- **Data Generated:** Restaurant acceptance delay, estimated vs. actual kitchen preparation duration, item out-of-stock modifications, and kitchen capacity status.

### 1.5 Driver Assignment & Dispatching
- **Description:** Captures the platform's automated algorithmic dispatch logic matching ready or near-ready restaurant orders with optimal nearby courier drivers based on real-time GPS proximity and vehicle capacity.
- **Data Generated:** Dispatch request timestamps, driver acceptance/rejection logs, assignment latency, driver approach time to restaurant, and courier idle waiting duration outside the kitchen.

### 1.6 Order Transit & Delivery
- **Description:** Models the physical logistics leg from courier order pickup at the restaurant storefront to final customer handoff at the drop-off geo-coordinates.
- **Data Generated:** Actual transit duration, route distance traveled (`meters`), traffic congestion delays, geo-spatial trajectory, and proof-of-delivery completion timestamp.

### 1.7 Order Completion & Lifecycle Close
- **Description:** The final operational state transition confirming that food has been successfully delivered, payment has been settled, and merchant/driver financial earnings ledger entries are unlocked.
- **Data Generated:** Final order status (`COMPLETED`), total end-to-end fulfillment duration (`Order -> Dropoff`), SLA compliance flags, and net platform margin calculations.

### 1.8 Customer & Restaurant Rating Submission
- **Description:** Post-delivery feedback loop where consumers submit numerical star ratings (`1.0 to 5.0`) and qualitative reviews evaluating food quality, packaging integrity, and courier delivery behavior.
- **Data Generated:** Consumer review scores, courier star ratings, restaurant taste/portion scores, and categorized customer feedback tags (`Cold Food`, `Late Delivery`, `Polite Driver`).

### 1.9 Voucher & Promotional Code Usage
- **Description:** Tracks the application and redemption lifecycle of platform-funded or merchant-funded discount coupons, referral codes, and free-delivery vouchers.
- **Data Generated:** Voucher code ID, campaign identifier, discount dollar amount subsidized, funding split ratio (`Platform % vs. Merchant %`), and redemption eligibility check status.

### 1.10 Refund & Dispute Resolution
- **Description:** Customer support workflows initiated when orders experience severe SLA breaches, missing items, food spoilage, or total delivery cancellation post-payment.
- **Data Generated:** Dispute ticket ID, refund dollar amount, root-cause classification (`Driver Spill`, `Kitchen Missing Item`, `Payment Double Charge`), and financial compensation ledger adjustments.

### 1.11 Restaurant Operational Health & Capacity
- **Description:** Continuous periodic monitoring of restaurant store online/offline status, operating hours adherence, order rejection rates, and POS responsiveness.
- **Data Generated:** Daily merchant active hours, store offline trigger events (`Kitchen Overload`, `Ingredient Outage`), and order acceptance conversion rates.

---

## 2. Grain Definition

In dimensional modeling, declaring the **Grain** (the lowest level of detail stored in a fact table) is the critical first design step. To prevent double-counting and ensure analytical flexibility, the enterprise warehouse enforces strict atomic grains:

| Fact Table Name | Atomic Grain Definition (`What exactly does 1 row represent?`) | Primary Justification & Analytical Utility |
| :--- | :--- | :--- |
| **`FactOrders`** | Exactly **one row per unique order placement attempt** (`order_id`), summarizing the header-level financial economics and end-to-end lifecycle timestamps. | Allows high-concurrency executive querying of top-line `GMV`, total order counts, cancellation rates, and end-to-end fulfillment duration without joining line-item details. |
| **`FactOrderItems`** | Exactly **one row per individual menu item line (`item_id`) within a specific order (`order_id`)**, capturing item quantity, unit price, and item-specific discounts. | Enables granular basket analysis, top/worst menu item rankings, cuisine popularity deep-dives, and add-on attachment rate modeling. |
| **`FactPayments`** | Exactly **one row per individual payment gateway transaction attempt** (`payment_id`) associated with an order checkout or refund. | Tracks payment gateway failure rates, e-wallet timeouts, cash-on-delivery (`COD`) collection discrepancies, and merchant gateway processing costs. |
| **`FactDelivery`** | Exactly **one row per physical courier logistics dispatch assignment** (`delivery_id`) for an order, capturing detailed transit and queue metrics. | Isolates courier performance, pickup waiting times, restaurant prep delays, `P90` delivery SLA compliance, and localized traffic bottlenecks. |
| **`FactCustomerActivity`** | Exactly **one row per daily active customer session / behavioral event aggregate** (`customer_id` + `activity_date`) summarizing app logins, menu views, cart abandons, and order conversions. | Powers customer funnel conversion analytics, RFM segmentation, daily active user (`DAU`) tracking, and early churn warning detection. |
| **`FactMarketingCampaign`** | Exactly **one row per promotional voucher redemption attempt** (`order_id` + `voucher_id`), capturing discount subsidy spend and funding allocation. | Essential for evaluating marketing campaign ROI, discount-to-GMV ratios, promo code cannibalization, and synthetic multi-account voucher abuse. |
| **`FactRestaurantPerformance`** | Exactly **one row per restaurant branch per calendar day** (`branch_id` + `performance_date`), aggregating daily operational health metrics. | Provides restaurant partnership teams with daily store scorecards covering gross sales, order rejections, average prep variance, and customer ratings. |

---

## 3. Fact Tables Specification

### 3.1 `FactOrders` (Core Marketplace Order Economics Fact)
- **Purpose:** Central transaction header fact table serving as the single source of truth for platform Gross Merchandise Value (`GMV`), net revenue, order volume, and macro SLA compliance.
- **Business Description:** Stores every single order initiated by a consumer, tracking financial line items (food total, delivery fee, discounts, taxes, driver tips) and core state transition timestamps.
- **Atomic Grain:** One row per unique order transaction (`order_id`).
- **Primary Key:** `order_id`
- **Foreign Keys:** `customer_id`, `branch_id`, `driver_id`, `order_date_key`, `order_time_key`, `city_id`, `payment_method_id`, `voucher_id`
- **Measures & Metrics:**
  - *Additive Measures:* `food_amount_subtotal`, `delivery_fee_amount`, `small_order_surcharge`, `platform_discount_amount`, `merchant_discount_amount`, `gross_merchandise_value_gmv`, `net_platform_revenue`, `merchant_commission_amount`, `driver_earning_payout`, `tax_amount`, `driver_tip_amount`
  - *Semi-Additive / Non-Additive Measures:* `order_status_id` (State flag), `is_completed` (`1/0`), `is_cancelled` (`1/0`), `is_late_delivery` (`1/0`), `total_fulfillment_duration_seconds`, `customer_star_rating`, `restaurant_star_rating`
- **Expected Row Volume:** ~500,000 rows/day (~182 million rows/year for a mature growth-stage platform).

### 3.2 `FactOrderItems` (Basket & Menu Line-Item Fact)
- **Purpose:** Detailed line-item fact table enabling product, menu, and cuisine-level sales analytics.
- **Business Description:** Deconstructs each `order_id` into individual food items, side dishes, beverages, and customization add-ons purchased by the consumer.
- **Atomic Grain:** One row per menu item line inside an order (`order_id` + `item_id`).
- **Primary Key:** `order_item_id` (or composite `order_id` + `item_id`)
- **Foreign Keys:** `order_id`, `item_id`, `category_id`, `branch_id`, `order_date_key`
- **Measures & Metrics:**
  - *Additive Measures:* `quantity_ordered`, `item_unit_price`, `item_gross_amount` (`quantity * price`), `item_discount_amount`, `item_net_amount`
  - *Non-Additive Measures:* `is_item_cancelled` (`1/0`), `is_special_request_attached` (`1/0`)
- **Expected Row Volume:** ~1,800,000 rows/day (Assuming average basket size of ~3.6 items per order).

### 3.3 `FactPayments` (Financial Settlement & Gateway Fact)
- **Purpose:** Captures payment gateway processing reliability, transaction costs, and settlement status across cashless and cash channels.
- **Business Description:** Records each authorization attempt, charge capture, and refund transaction executed via credit card networks, e-wallets, or driver Cash-on-Delivery remittances.
- **Atomic Grain:** One row per payment gateway transaction attempt (`payment_id`).
- **Primary Key:** `payment_id`
- **Foreign Keys:** `order_id`, `customer_id`, `payment_method_id`, `payment_date_key`, `payment_time_key`
- **Measures & Metrics:**
  - *Additive Measures:* `transaction_amount`, `gateway_processing_fee`, `net_settlement_amount`, `refund_amount`
  - *Non-Additive Measures:* `payment_status_code` (`SUCCESS`, `FAILED`, `TIMEOUT`), `gateway_latency_milliseconds`, `is_cod_discrepancy` (`1/0`)
- **Expected Row Volume:** ~550,000 rows/day (Accounting for ~10% payment retry and failed checkout attempts).

### 3.4 `FactDelivery` (Courier Logistics & SLA Fulfillment Fact)
- **Purpose:** The definitive logistics telemetry fact table utilized by operations teams to track courier efficiency, assignment speed, restaurant pickup queues, and transit SLAs.
- **Business Description:** Captures every stage of the physical delivery lifecycle, comparing estimated target arrival times (`ETAs`) against actual GPS timestamps.
- **Atomic Grain:** One row per courier delivery dispatch assignment (`delivery_id`).
- **Primary Key:** `delivery_id`
- **Foreign Keys:** `order_id`, `driver_id`, `branch_id`, `city_id`, `delivery_date_key`, `delivery_time_key`
- **Measures & Metrics:**
  - *Additive Measures:* `transit_distance_meters`, `driver_base_delivery_fee`, `driver_surge_bonus_amount`, `delivery_duration_seconds`, `driver_assignment_latency_seconds`, `driver_approach_duration_seconds`, `courier_kitchen_wait_seconds`, `transit_duration_seconds`
  - *Non-Additive Measures:* `target_sla_duration_seconds`, `sla_breach_seconds` (`actual - target`), `is_sla_breached` (`1/0`), `driver_cancellation_flag` (`1/0`)
- **Expected Row Volume:** ~520,000 rows/day.

### 3.5 `FactCustomerActivity` (Daily Behavioral Session Aggregate Fact)
- **Purpose:** Bridges top-of-funnel app engagement telemetry with bottom-of-funnel transactional conversion for CRM and retention teams.
- **Business Description:** Aggregates consumer daily app interactions, tracking login frequency, restaurant menu browsing, cart abandonment, and active ordering state.
- **Atomic Grain:** One row per customer per calendar day of active engagement (`customer_id` + `activity_date_key`).
- **Primary Key:** `customer_activity_id` (composite `customer_id` + `activity_date_key`)
- **Foreign Keys:** `customer_id`, `city_id`, `activity_date_key`
- **Measures & Metrics:**
  - *Additive Measures:* `app_session_count`, `menu_view_count`, `cart_add_count`, `cart_abandon_count`, `checkout_initiate_count`, `orders_placed_count`, `total_daily_spend_amount`
  - *Non-Additive Measures:* `device_platform_code` (`iOS`, `Android`, `Web`), `rfm_segment_id`, `churn_risk_score` (`0.00 to 1.00`)
- **Expected Row Volume:** ~2,500,000 rows/day (Capturing daily active app users across all operating cities).

### 3.6 `FactMarketingCampaign` (Promotional Voucher & Subsidy Fact)
- **Purpose:** Tracks the financial return on investment (`ROI`) and subsidy burn rate of promotional campaigns, vouchers, and discount coupons.
- **Business Description:** Isolates every order where a discount code or free-delivery promo was applied, tracking subsidy funding splits between platform marketing budgets and merchant co-funding.
- **Atomic Grain:** One row per voucher redemption attempt (`order_id` + `voucher_id`).
- **Primary Key:** `campaign_redemption_id`
- **Foreign Keys:** `order_id`, `voucher_id`, `promotion_id`, `customer_id`, `branch_id`, `redemption_date_key`
- **Measures & Metrics:**
  - *Additive Measures:* `total_order_gmv`, `voucher_discount_amount`, `platform_funded_subsidy_amount`, `merchant_funded_subsidy_amount`, `net_incremental_gmv_lift`
  - *Non-Additive Measures:* `is_first_time_user_promo` (`1/0`), `is_abuse_flagged` (`1/0`), `voucher_redemption_status` (`APPLIED`, `REJECTED_EXPIRED`)
- **Expected Row Volume:** ~200,000 rows/day (~40% platform voucher utilization rate).

### 3.7 `FactRestaurantPerformance` (Daily Merchant Snapshot Fact)
- **Purpose:** Daily periodic snapshot fact table enabling restaurant partnership teams to monitor merchant store reliability, order capacity, and quality scores.
- **Business Description:** Aggregates daily performance metrics for every active restaurant branch across completed sales, order rejections, food preparation delays, and customer ratings.
- **Atomic Grain:** One row per active restaurant branch per calendar day (`branch_id` + `performance_date_key`).
- **Primary Key:** `branch_daily_snapshot_id`
- **Foreign Keys:** `branch_id`, `restaurant_id`, `city_id`, `performance_date_key`
- **Measures & Metrics:**
  - *Additive Measures:* `daily_gross_orders_received`, `daily_completed_orders`, `daily_merchant_cancelled_orders`, `daily_item_stockout_count`, `daily_total_gmv_generated`, `daily_total_online_minutes`, `daily_kitchen_overload_offline_minutes`
  - *Non-Additive Measures:* `average_prep_duration_seconds`, `prep_time_variance_seconds`, `daily_average_restaurant_star_rating`, `order_acceptance_rate` (`completed / gross`)
- **Expected Row Volume:** ~35,000 rows/day (Tracking ~35,000 active restaurant branches/cloud kitchens).

---

## 4. Dimension Tables Specification

Surrounding the central fact tables are 13 conformed dimension tables providing rich descriptive context, historical attribute tracking across Slowly Changing Dimensions (`SCD Type 1 and Type 2`), and hierarchy drill-down paths:

| Dimension Name | SCD Type | Purpose & Core Descriptive Attributes | Primary Key | Key Relationships |
| :--- | :---: | :--- | :--- | :--- |
| **`DimCustomer`** | **Type 2** | Captures consumer profile history, acquisition channel, birth year, gender, membership status (`Free vs. VIP Subscriber`), home city, and lifetime order tier. | `customer_key` (`SK`) | `1:M` with `FactOrders`, `FactPayments`, `FactCustomerActivity`, `FactMarketingCampaign`. |
| **`DimRestaurant`** | **Type 1** | Represents parent corporate brand entities (`e.g., McDonald's Corporate, Sushi Tei Brand`), brand tier (`Key Account vs. Independent`), tax registration, and corporate headquarters city. | `restaurant_id` (`PK`) | `1:M` with `DimBranch`. |
| **`DimBranch`** | **Type 2** | Specific physical restaurant outlets or cloud kitchens. Attributes include store address, geo-coordinates (`latitude/longitude`), branch manager name, seating capacity, kitchen type, operating hours, and active status (`OPEN/CLOSED`). | `branch_key` (`SK`) | `M:1` to `DimRestaurant`, `DimCity`. `1:M` with `FactOrders`, `FactOrderItems`, `FactDelivery`, `FactRestaurantPerformance`. |
| **`DimMenu`** | **Type 2** | Individual food items and beverages sold by branches. Attributes include item name, SKU code, base price, nutritional calories, dietary flags (`Halal`, `Vegan`, `Gluten-Free`), item preparation complexity tier, and active menu status. | `item_key` (`SK`) | `M:1` to `DimCategory`, `DimBranch`. `1:M` with `FactOrderItems`. |
| **`DimCategory`** | **Type 1** | High-level culinary classification and menu categories (`e.g., Fast Food, Japanese, Beverages & Desserts, Healthy Salads, Noodles`). | `category_id` (`PK`) | `1:M` with `DimMenu`. |
| **`DimDriver`** | **Type 2** | Courier driver-partner profiles including full name, vehicle type (`Motorcycle`, `Bicycle`, `Car`), license plate, onboarding date, background check status, driver tier (`Bronze/Silver/Gold`), and assigned home zone. | `driver_key` (`SK`) | `1:M` with `FactOrders`, `FactDelivery`. |
| **`DimCity`** | **Type 1** | Geographic metropolitan operating cities (`e.g., Jakarta, Surabaya, Bandung, Bangkok, Singapore`). Attributes include city name, urban density classification (`Core Metro vs. Suburban`), delivery fee base tier, and time zone. | `city_id` (`PK`) | `M:1` to `DimProvince`. `1:M` with `DimBranch`, `DimCustomer`, `FactOrders`, `FactDelivery`. |
| **`DimProvince`** | **Type 1** | Higher-level administrative states, provinces, or operating countries (`e.g., DKI Jakarta, West Java, Central Thailand, Singapore`). | `province_id` (`PK`) | `1:M` with `DimCity`. |
| **`DimDate`** | **Type 0** | Standard calendar dimension pre-populated for 20 years (`2020-2040`). Attributes include full date string, day of week (`1-7`), day name (`Monday-Sunday`), day of month, month name, fiscal quarter (`Q1-Q4`), calendar year, weekend flag (`1/0`), and national holiday flag (`1/0`). | `date_key` (`YYYYMMDD`) | `1:M` across all Fact table date keys (`order_date_key`, `delivery_date_key`, etc.). |
| **`DimTime`** | **Type 0** | Standard time-of-day dimension containing 1,440 rows representing every minute of a 24-hour day (`00:00 to 23:59`). Attributes include hour of day (`0-23`), minute (`0-59`), day part (`Morning, Lunch Rush, Afternoon, Dinner Rush, Late Night`), and peak rush hour flag (`1/0`). | `time_key` (`HHMM`) | `1:M` across all Fact table time keys (`order_time_key`, `delivery_time_key`). |
| **`DimPaymentMethod`** | **Type 1** | Payment gateway methods (`Credit Card, Debit Card, E-Wallet, Cash on Delivery, Bank Transfer`). Attributes include gateway provider name (`Stripe, Adyen, GoPay, OVO`), settlement cycle days, and processing fee percentage. | `payment_method_id` (`PK`)| `1:M` with `FactOrders`, `FactPayments`. |
| **`DimVoucher`** | **Type 2** | Individual promotional coupon codes (`e.g., WELCOME50, LUNCHFREE`). Attributes include voucher code text, discount structure (`Percentage Off vs. Flat Off`), maximum cap amount, minimum basket requirement, funding source (`Platform vs. Merchant`), and validity date range. | `voucher_key` (`SK`) | `M:1` to `DimPromotion`. `1:M` with `FactOrders`, `FactMarketingCampaign`. |
| **`DimPromotion`** | **Type 1** | Macro corporate marketing campaigns (`e.g., Q3 Mega Food Festival, Ramadan Feasting Campaign, New City Launch Drive`). Attributes include campaign name, marketing budget allocation, target customer segment, and overall start/end dates. | `promotion_id` (`PK`) | `1:M` with `DimVoucher`. |

---

## 5. Star Schema Architecture

The enterprise data warehouse follows a **Bus Architecture** where conformed dimensions are shared across multiple fact tables. Below is the Entity-Relationship Star Schema illustrating how dimensions surround the central order economics and delivery logistics facts:

```mermaid
erDiagram
    DimCustomer ||--o{ FactOrders : places
    DimBranch ||--o{ FactOrders : fulfills
    DimDriver ||--o{ FactOrders : delivers
    DimCity ||--o{ FactOrders : located_in
    DimDate ||--o{ FactOrders : ordered_on
    DimTime ||--o{ FactOrders : ordered_at
    DimPaymentMethod ||--o{ FactOrders : paid_via
    DimVoucher ||--o{ FactOrders : discounted_by

    FactOrders ||--|{ FactOrderItems : contains_lines
    DimMenu ||--o{ FactOrderItems : item_sold
    DimCategory ||--o{ DimMenu : classifies

    FactOrders ||--o| FactDelivery : tracked_logistics
    DimDriver ||--o{ FactDelivery : assigned_to
    DimBranch ||--o{ FactDelivery : pickup_from

    FactOrders ||--o{ FactPayments : settled_by
    DimPaymentMethod ||--o{ FactPayments : processed_via

    DimRestaurant ||--|{ DimBranch : owns
    DimProvince ||--|{ DimCity : contains
    DimPromotion ||--|{ DimVoucher : groups
```

### 5.1 Cardinality & Relationship Dynamics
- **`FactOrders` to `FactOrderItems` (`1:M`):** Every completed order contains at least one menu line item. Aggregating line item `item_net_amount` across an order exactly matches `FactOrders.food_amount_subtotal`.
- **`FactOrders` to `FactDelivery` (`1:1` or `1:0`):** Each order requiring courier fulfillment generates exactly one logistics tracking record (`FactDelivery`). Pick-up-by-customer or dine-in orders do not generate delivery records (`1:0`).
- **`FactOrders` to `FactPayments` (`1:M`):** A single order may generate multiple payment records if initial credit card authorizations fail or if partial customer refunds are processed post-delivery.
- **Conformed Dimensions (`1:M` to Facts):** `DimDate`, `DimCity`, `DimBranch`, and `DimCustomer` act as conformed dimensions across all 7 fact tables. This allows multi-fact drill-across queries (`e.g., joining daily GMV in FactOrders with daily active app sessions in FactCustomerActivity by DimDate.date_key and DimCity.city_id`).

### 5.2 Filtering & Query Behavior
- **Predicate Pushdown:** When querying BigQuery, BI dashboards apply filters on conformed dimensions (`e.g., DimDate.calendar_year = 2026 AND DimCity.city_name = 'Jakarta'`). The star schema joins push these filters directly to the partitioned (`order_date_key`) and clustered (`city_id`) columns of the fact tables, scanning only a tiny fraction of total warehouse storage.
- **SCD Type 2 Historical Accuracy:** When joining `FactOrders` with `DimCustomer` via `customer_key` (surrogate key), the query automatically reflects the exact customer attributes (`e.g., home city or membership status`) that were active **at the exact historical moment the order was placed**, preventing historical data overwrites.

---

## 6. Complete Data Dictionary

To ensure strict engineering governance, below is the exhaustive data dictionary detailing every column across the core fact tables (`FactOrders`, `FactDelivery`) and primary dimensions (`DimCustomer`, `DimBranch`):

### 6.1 Data Dictionary: `FactOrders` (Core Order Economics Fact)

| Column Name | Data Type | Description | Business Meaning | Nullable | Example Value |
| :--- | :--- | :--- | :--- | :---: | :--- |
| `order_id` | `STRING` | Primary Key. Unique UUID identifying the order transaction. | Unique identifier for consumer order tracking and internal auditing. | `NO` | `"ORD-20260711-98412"` |
| `customer_key` | `INT64` | Foreign Key (`SK`) linking to `DimCustomer`. | Identifies the exact historical profile of the consumer placing the order. | `NO` | `10048291` |
| `branch_key` | `INT64` | Foreign Key (`SK`) linking to `DimBranch`. | Identifies the physical restaurant outlet fulfilling the meal preparation. | `NO` | `40812` |
| `driver_key` | `INT64` | Foreign Key (`SK`) linking to `DimDriver`. | Identifies the courier assigned to deliver the order (`NULL` if unassigned/cancelled). | `YES` | `501928` |
| `order_date_key` | `INT64` | Foreign Key linking to `DimDate` (`YYYYMMDD`). | Partitioning key representing the calendar date the order was placed. | `NO` | `20260711` |
| `order_time_key` | `INT64` | Foreign Key linking to `DimTime` (`HHMM`). | Identifies the exact minute of the day the order was placed (`0000-2359`). | `NO` | `1245` |
| `city_id` | `INT64` | Foreign Key linking to `DimCity`. | Primary clustering key designating the metropolitan operating zone. | `NO` | `101` (`Jakarta Core`) |
| `payment_method_id`| `INT64` | Foreign Key linking to `DimPaymentMethod`. | Identifies the checkout payment instrument used by the consumer. | `NO` | `3` (`GoPay E-Wallet`) |
| `voucher_key` | `INT64` | Foreign Key linking to `DimVoucher`. | Identifies the promotional voucher code applied (`NULL` if full price). | `YES` | `88102` |
| `food_amount_subtotal`| `NUMERIC`| Total gross price of all menu items ordered before discounts (`Local Currency`). | Base food revenue before platform delivery markup and subsidies. | `NO` | `145000.00` |
| `delivery_fee_amount` | `NUMERIC`| Fee charged to consumer for courier logistics delivery service. | Variable revenue earned by platform based on transit distance and surge. | `NO` | `18000.00` |
| `small_order_surcharge`| `NUMERIC`| Additional surcharge applied when food subtotal is below minimum basket cap. | Protects unit margins on small-basket orders (`e.g., single coffee delivery`). | `NO` | `0.00` (`or 5000.00`) |
| `platform_discount_amount`| `NUMERIC`| Monetary discount subsidized directly by corporate marketing budgets. | Platform CAC / retention investment cost expended on this order. | `NO` | `15000.00` |
| `merchant_discount_amount`| `NUMERIC`| Monetary discount co-funded directly by the restaurant partner. | Merchant promotional contribution reducing their net payout. | `NO` | `10000.00` |
| `gross_merchandise_value_gmv`| `NUMERIC`| Total top-line order value (`Food Subtotal + Delivery Fee + Surcharge`). | Top-line GMV metric reported to investors and corporate board. | `NO` | `163000.00` |
| `net_platform_revenue`| `NUMERIC`| True platform revenue (`Commissions + Delivery Fee - Platform Discounts`). | Actual corporate revenue earned by the platform on this transaction. | `NO` | `32000.00` |
| `merchant_commission_amount`| `NUMERIC`| Commission fee deducted by platform (`GMV * Commission %`). | Core platform monetization intake earned from restaurant partner. | `NO` | `29000.00` |
| `driver_earning_payout`| `NUMERIC`| Total monetary payout remitted to courier (`Base + Surge + Tips`). | Direct variable labor cost of logistics fulfillment. | `NO` | `21000.00` |
| `tax_amount` | `NUMERIC`| Government value-added tax (`VAT / PB1`) collected on transaction. | Mandatory regulatory tax liability payable to municipal authorities. | `NO` | `14500.00` |
| `driver_tip_amount` | `NUMERIC`| Voluntary gratuity added by consumer directly for the courier driver. | Passthrough earning remitted 100% to driver (`Zero platform take-rate`).| `NO` | `10000.00` |
| `order_status_id` | `STRING` | Standardized order state code (`COMPLETED`, `CANCELLED_USER`, `CANCELLED_MERCHANT`). | Filters completed revenue-generating orders vs. operational cancellations. | `NO` | `"COMPLETED"` |
| `is_completed` | `INT64` | Binary integer flag (`1` = Completed, `0` = Not Completed). | Enables high-performance SUM aggregations for completion metrics. | `NO` | `1` |
| `is_cancelled` | `INT64` | Binary integer flag (`1` = Cancelled, `0` = Not Cancelled). | Enables rapid cancellation rate (`SUM(is_cancelled)/COUNT(1)`) calculation. | `NO` | `0` |
| `is_late_delivery` | `INT64` | Binary integer flag (`1` = Delivered past SLA, `0` = On-Time). | Isolates logistics SLA breaches (`Total Duration > Target SLA`). | `NO` | `0` |
| `total_fulfillment_duration_seconds`| `INT64`| Elapsed duration in seconds (`Dropoff Timestamp - Order Timestamp`). | Core logistics speed KPI analyzed for `P50` and `P90` benchmarks. | `YES` | `1980` (`33 minutes`) |
| `customer_star_rating`| `NUMERIC`| Consumer post-delivery overall star rating (`1.0 to 5.0`). | Voice-of-customer CSAT tracking platform satisfaction. | `YES` | `5.0` |
| `restaurant_star_rating`| `NUMERIC`| Consumer post-delivery rating assigned to merchant (`1.0 to 5.0`). | Merchant quality scorecard utilized for in-app ranking algorithms. | `YES` | `4.5` |

### 6.2 Data Dictionary: `FactDelivery` (Courier Logistics & SLA Fact)

| Column Name | Data Type | Description | Business Meaning | Nullable | Example Value |
| :--- | :--- | :--- | :--- | :---: | :--- |
| `delivery_id` | `STRING` | Primary Key. Unique UUID identifying the courier dispatch assignment. | Primary identifier for logistics tracking and driver telemetry auditing. | `NO` | `"DEL-20260711-55102"` |
| `order_id` | `STRING` | Foreign Key linking to `FactOrders`. | Associates logistics tracking with core financial order economics. | `NO` | `"ORD-20260711-98412"` |
| `driver_key` | `INT64` | Foreign Key (`SK`) linking to `DimDriver`. | Identifies specific courier partner completing the transit assignment. | `NO` | `501928` |
| `branch_key` | `INT64` | Foreign Key (`SK`) linking to `DimBranch`. | Identifies restaurant pickup location where food was collected. | `NO` | `40812` |
| `city_id` | `INT64` | Foreign Key linking to `DimCity`. | Clustering key designating metropolitan logistics zone. | `NO` | `101` |
| `delivery_date_key` | `INT64` | Foreign Key linking to `DimDate` (`YYYYMMDD`). | Partitioning key representing date of logistics completion. | `NO` | `20260711` |
| `transit_distance_meters`| `INT64`| Total physical GPS route distance traveled from restaurant to dropoff (`meters`). | Measures physical logistics work and validates driver distance payouts. | `NO` | `4250` (`4.25 km`) |
| `driver_assignment_latency_seconds`| `INT64`| Elapsed time (`seconds`) from order placement to driver dispatch acceptance. | Isolates dispatch engine speed and local courier supply liquidity. | `NO` | `120` (`2 minutes`) |
| `driver_approach_duration_seconds`| `INT64`| Elapsed time (`seconds`) for driver to travel from current GPS to restaurant. | Tracks driver travel time to pickup location. | `NO` | `360` (`6 minutes`) |
| `courier_kitchen_wait_seconds`| `INT64`| Elapsed time (`seconds`) driver waited outside restaurant for food readiness. | Critical metric exposing restaurant food preparation delays and bottlenecks.| `NO` | `480` (`8 minutes`) |
| `transit_duration_seconds`| `INT64`| Elapsed time (`seconds`) driver spent traveling from pickup to customer dropoff. | Measures street transit speed and localized traffic congestion delays. | `NO` | `1020` (`17 minutes`) |
| `target_sla_duration_seconds`| `INT64`| Dynamic target fulfillment SLA (`seconds`) displayed to consumer (`e.g., 2700s = 45m`).| Benchmark against which delivery lateness is strictly evaluated. | `NO` | `2700` (`45 minutes`) |
| `sla_breach_seconds` | `INT64` | Positive seconds exceeding target SLA (`Actual Duration - Target SLA`). | Quantifies severity of late delivery (`0` if delivered on time). | `NO` | `0` |
| `is_sla_breached` | `INT64` | Binary flag (`1` = SLA Breached, `0` = On-Time Fulfillment). | Powers operations dashboard `SLA Compliance Rate (%)` scorecards. | `NO` | `0` |

### 6.3 Data Dictionary: `DimCustomer` (Slowly Changing Dimension Type 2)

| Column Name | Data Type | Description | Business Meaning | Nullable | Example Value |
| :--- | :--- | :--- | :--- | :---: | :--- |
| `customer_key` | `INT64` | Primary Key (`Surrogate Key`). Unique integer generated by data warehouse. | Unique SK ensuring Type 2 historical profile tracking across time. | `NO` | `10048291` |
| `customer_id` | `STRING` | Natural Key (`Business ID`). Permanent UUID assigned upon app registration. | Immutable natural identifier assigned to user profile across all versions. | `NO` | `"CUST-881920-ID"` |
| `first_name` | `STRING` | Consumer's first name (`PII masked in general analytical views`). | Personalization field utilized by customer support and CRM campaigns. | `NO` | `"Budi"` |
| `last_name` | `STRING` | Consumer's last name (`PII masked in general analytical views`). | Profile legal identification attribute. | `YES` | `"Santoso"` |
| `email_address` | `STRING` | Consumer's email contact (`PII masked/hashed via SHA256 in analytics`). | Primary digital communication and receipt delivery channel. | `NO` | `"b.santoso@example.com"`|
| `phone_number` | `STRING` | Consumer's mobile phone (`PII masked/hashed via SHA256 in analytics`). | Essential contact for courier dropoff coordination and SMS OTP. | `NO` | `"+6281299887766"` |
| `registration_date` | `DATE` | Exact calendar date consumer registered their profile on the mobile app. | Used to define customer cohort month (`e.g., 2026-07 Cohort`). | `NO` | `2025-11-14` |
| `acquisition_channel`| `STRING` | Digital ad channel or referral source driving registration (`Paid Search, Social`). | Evaluates marketing CAC recovery and acquisition channel efficiency. | `NO` | `"Instagram Paid Ad"` |
| `membership_tier_code`| `STRING`| Current subscription tier (`FREE_USER`, `VIP_SUBSCRIBER`, `CORPORATE`). | Identifies high-LTV zero-delivery-fee subscription members. | `NO` | `"VIP_SUBSCRIBER"` |
| `home_city_id` | `INT64` | Foreign Key linking to `DimCity` representing consumer's primary residence. | Geographic classification for regional marketing and cohort cuts. | `NO` | `101` (`Jakarta Core`) |
| `lifetime_order_count`| `INT64` | Cumulative total count of completed orders placed by customer to date. | Segmentation indicator distinguishing one-time buyers from power users.| `NO` | `42` |
| `effective_start_timestamp`|`TIMESTAMP`| Timestamp when this specific version of customer profile became active (`SCD 2`). | Enforces historical point-in-time accuracy when joining with fact tables.| `NO` | `2026-01-01 00:00:00 UTC`|
| `effective_end_timestamp`|`TIMESTAMP`| Timestamp when this profile version was superseded (`9999-12-31 if current`). | Closes historical window when profile attributes (`e.g., city`) change. | `NO` | `9999-12-31 23:59:59 UTC`|
| `is_current_record` | `BOOL` | Boolean flag (`TRUE` = Active current profile, `FALSE` = Historical version). | Simplifies queries where analysts only need the latest current profile. | `NO` | `TRUE` |

### 6.4 Data Dictionary: `DimBranch` (Slowly Changing Dimension Type 2)

| Column Name | Data Type | Description | Business Meaning | Nullable | Example Value |
| :--- | :--- | :--- | :--- | :---: | :--- |
| `branch_key` | `INT64` | Primary Key (`Surrogate Key`). Unique integer generated by data warehouse. | Unique SK isolating historical branch operational state and address. | `NO` | `40812` |
| `branch_id` | `STRING` | Natural Key (`Business ID`). Permanent UUID identifying physical outlet. | Immutable merchant outlet identifier assigned during onboarding. | `NO` | `"BR-JKT-SUSHITEI-04"`|
| `restaurant_id` | `STRING` | Foreign Key linking to `DimRestaurant` (`Parent Corporate Brand ID`). | Associates branch with parent corporate brand (`e.g., Sushi Tei Brand`). | `NO` | `"REST-SUSHITEI-CORP"`|
| `branch_name` | `STRING` | Public branch name displayed to consumers on app (`e.g., Sushi Tei - Senayan`).| Consumer-facing merchant display name. | `NO` | `"Sushi Tei - Senayan City"`|
| `store_type_code` | `STRING` | Operational classification (`DINE_IN_RESTAURANT`, `CLOUD_KITCHEN_HUB`, `KIOSK`).| Distinguishes physical dine-in outlets from delivery-only cloud kitchens.| `NO` | `"DINE_IN_RESTAURANT"`|
| `city_id` | `INT64` | Foreign Key linking to `DimCity` where branch is physically located. | Geographic clustering key for regional merchant performance cuts. | `NO` | `101` (`Jakarta Core`) |
| `latitude` | `FLOAT64`| Precise GPS latitude coordinate of physical merchant storefront. | Spatial attribute utilized in BigQuery GIS routing and dispatch zoning.| `NO` | `-6.227448` |
| `longitude` | `FLOAT64`| Precise GPS longitude coordinate of physical merchant storefront. | Spatial attribute utilized in BigQuery GIS routing and dispatch zoning.| `NO` | `106.797310` |
| `target_prep_time_seconds`|`INT64` | Baseline estimated food preparation duration (`seconds`) configured by merchant. | Benchmark compared against actual prep duration to compute variance. | `NO` | `900` (`15 minutes`) |
| `is_active_store` | `BOOL` | Boolean flag (`TRUE` = Operating branch, `FALSE` = Permanently closed). | Filters active partner network from decommissioned store locations. | `NO` | `TRUE` |
| `effective_start_timestamp`|`TIMESTAMP`| Timestamp when this branch version became active (`SCD 2 tracking`). | Tracks point-in-time changes to target prep times or store names. | `NO` | `2025-06-01 00:00:00 UTC`|
| `effective_end_timestamp`|`TIMESTAMP`| Timestamp when this branch version was superseded (`9999-12-31 if current`). | Closes historical tracking window upon attribute modification. | `NO` | `9999-12-31 23:59:59 UTC`|
| `is_current_record` | `BOOL` | Boolean flag (`TRUE` = Current active version, `FALSE` = Historical cut). | Simplifies latest merchant roster querying. | `NO` | `TRUE` |

---

## 7. Business Rules (40+ Rules)

To maintain absolute data integrity and represent real-world food delivery operations, the analytics data warehouse strictly enforces the following **42 Business Rules** across transformation workflows (`sql/dml/`) and downstream reporting:

### 7.1 Order Status Flow & Lifecycle Rules
1. **Rule ORD-01:** Every order (`order_id`) must originate in an `INITIATED` state upon initial consumer shopping cart submission.
2. **Rule ORD-02:** An order transitions from `INITIATED` to `ACCEPTED_BY_MERCHANT` only when the restaurant POS tablet explicitly confirms order readiness.
3. **Rule ORD-03:** An order transitions to `IN_TRANSIT` only when a courier driver (`driver_key`) arrives at the branch, confirms food pickup, and swipes "Start Transit."
4. **Rule ORD-04:** An order transitions to `COMPLETED` only when the courier reaches the customer dropoff geo-coordinates and marks the delivery fulfilled.
5. **Rule ORD-05:** If an order reaches `COMPLETED` state, the binary indicator `FactOrders.is_completed` must equal `1`, and `is_cancelled` must equal `0`.
6. **Rule ORD-06:** If an order reaches any `CANCELLED` state (`CANCELLED_USER`, `CANCELLED_MERCHANT`, `CANCELLED_DRIVER`), `FactOrders.is_cancelled` must equal `1`, and `is_completed` must equal `0`.
7. **Rule ORD-07:** Orders cancelled within 60 seconds of `INITIATED` status (`Grace Period Cancellation`) incur zero cancellation penalties for the consumer.

### 7.2 Payment & Settlement Rules
8. **Rule PAY-01:** Every completed order (`is_completed = 1`) must possess at least one corresponding `FactPayments` record with `payment_status_code = 'SUCCESS'`.
9. **Rule PAY-02:** If payment instrument is `Cash on Delivery (COD)`, the `FactPayments.transaction_amount` must equal `FactOrders.gross_merchandise_value_gmv`, and funds are debited against the driver's platform digital balance.
10. **Rule PAY-03:** For credit card or e-wallet transactions (`payment_method_id in (1, 2, 3)`), payment authorization must succeed before the order is transmitted to the restaurant POS.
11. **Rule PAY-04:** If a payment authorization times out (`gateway_latency_milliseconds > 15000`), the order automatically aborts with `order_status_id = 'CANCELLED_PAYMENT_FAILED'`.
12. **Rule PAY-05:** Total payment gateway processing fees (`gateway_processing_fee`) cannot exceed `3.5%` of `gross_merchandise_value_gmv` per regulatory vendor caps.

### 7.3 Logistics & Delivery Fulfillment Rules
13. **Rule DEL-01:** Every completed order must possess exactly one corresponding logistics record in `FactDelivery` linking to `DimDriver`.
14. **Rule DEL-02:** Total delivery duration (`total_fulfillment_duration_seconds`) equals the exact elapsed difference between `Order Placement Timestamp` and `Dropoff Timestamp`.
15. **Rule DEL-03:** An order is flagged as `is_late_delivery = 1` if and only if `FactDelivery.actual_duration_seconds > FactDelivery.target_sla_duration_seconds + 300 seconds (5 minute grace buffer)`.
16. **Rule DEL-04:** If physical transit distance (`transit_distance_meters`) exceeds `15,000 meters (15 km)`, the order must be flagged as `LONG_DISTANCE_DELIVERY` with mandatory surge driver compensation.
17. **Rule DEL-05:** Courier idle waiting time at restaurant (`courier_kitchen_wait_seconds`) is calculated from `Driver Arrival at Branch Timestamp` to `Kitchen Food Ready Timestamp`. If driver arrives *after* food is ready, wait time equals `0`.

### 7.4 Voucher, Discount & Promotional Rules
18. **Rule VOU-01:** Total applied discount (`platform_discount_amount + merchant_discount_amount`) can never exceed the gross food subtotal (`food_amount_subtotal`). Negative order subtotals are strictly forbidden.
19. **Rule VOU-02:** If a promotional voucher (`voucher_key`) is applied, `FactOrders.voucher_key` must not be `NULL`, and a corresponding record must exist in `FactMarketingCampaign`.
20. **Rule VOU-03:** First-time user acquisition vouchers (`WELCOME50`) can only be applied where `DimCustomer.lifetime_order_count = 1`. Any secondary application is flagged as `is_abuse_flagged = 1`.
21. **Rule VOU-04:** Platform-funded vouchers (`platform_discount_amount`) directly reduce `net_platform_revenue`, whereas merchant-funded vouchers (`merchant_discount_amount`) reduce `merchant_commission_amount` payouts.
22. **Rule VOU-05:** Free delivery promotional coupons only discount `delivery_fee_amount` up to a maximum promotional cap (`e.g., max discount Rp 20,000 / $2.00`).

### 7.5 Customer & Restaurant Rating Rules
23. **Rule RAT-01:** Consumer star ratings (`customer_star_rating` and `restaurant_star_rating`) can only be submitted for completed orders (`is_completed = 1`). Cancelled orders must have `NULL` rating fields.
24. **Rule RAT-02:** Submitted star ratings must be strict numeric increments between `1.0` and `5.0`.
25. **Rule RAT-03:** If a consumer submits a rating of `1.0 or 2.0 stars`, the platform automatically triggers an asynchronous customer support review ticket in `FactCustomerActivity`.
26. **Rule RAT-04:** A restaurant's rolling average star rating (`DimBranch.rolling_average_rating`) is calculated over the preceding 90 calendar days across all `FactOrders` where `restaurant_star_rating IS NOT NULL`.

### 7.6 Customer & Membership Rules
27. **Rule CUST-01:** A customer is defined as `VIP_SUBSCRIBER` (`membership_tier_code`) if they have an active monthly subscription transaction in `FactPayments` within the preceding 30 days.
28. **Rule CUST-02:** VIP Subscribers enjoy `delivery_fee_amount = 0.00` on all orders where `food_amount_subtotal >= minimum_subscriber_basket_cap`.
29. **Rule CUST-03:** A customer is classified into `RFM Segment: At-Risk Churn` if their elapsed days since last completed order (`Recency`) exceeds 45 days, despite having `lifetime_order_count >= 5`.
30. **Rule CUST-04:** When a customer updates their home address city, `DimCustomer` inserts a new Type 2 surrogate record (`customer_key`) with `is_current_record = TRUE`, while expiring the prior record (`is_current_record = FALSE`).

### 7.7 Restaurant Operational & Branch Rules
31. **Rule REST-01:** If a restaurant branch (`DimBranch`) rejects three consecutive orders within a 30-minute window due to kitchen capacity, the platform automatically toggles `DimBranch.is_active_store = FALSE` (`Auto-Offline Trigger`) for 45 minutes.
32. **Rule REST-02:** Net merchant earning payout per order equals `gross_merchandise_value_gmv - merchant_commission_amount - merchant_discount_amount - tax_amount`.
33. **Rule REST-03:** A branch is classified as a `CLOUD_KITCHEN_HUB` (`store_type_code`) if `seating_capacity = 0` and `is_delivery_only = TRUE`.
34. **Rule REST-04:** Total daily branch order cancellations (`FactRestaurantPerformance.daily_merchant_cancelled_orders`) must equal the exact count of `FactOrders` where `branch_key = X` and `order_status_id = 'CANCELLED_MERCHANT'`.

### 7.8 Refund & Cancellation Governance Rules
35. **Rule REF-01:** If an order is cancelled by the merchant (`CANCELLED_MERCHANT`) after payment capture, `FactPayments.refund_amount` must equal `100%` of `transaction_amount` credited back to consumer e-wallet within 15 minutes.
36. **Rule REF-02:** If an order is cancelled by the driver (`CANCELLED_DRIVER`) after food pickup due to severe accident or vehicle breakdown, the merchant is still paid `100%` of their food subtotal (`Platform absorbs food loss`).
37. **Rule REF-03:** Total monthly refund costs per city cannot exceed `1.2%` of total city `GMV`; breaches trigger immediate regional general manager operational audits.
38. **Rule REF-04:** If `FactOrders.is_cancelled = 1`, `FactOrders.net_platform_revenue` must equal `0.00` (`or negative if platform absorbs non-recoverable payment gateway transaction fees`).
39. **Rule REF-05:** Partial customer refunds (`e.g., missing 1 side dish out of 4 items`) generate a secondary `FactPayments` refund record while keeping `FactOrders.is_completed = 1`.
40. **Rule REF-06:** Orders marked `COMPLETED` cannot transition to `CANCELLED` status under any circumstances after 24 hours elapsed from drop-off.
41. **Rule REF-07:** Any promotional voucher applied to a cancelled order (`is_cancelled = 1`) is immediately unlocked and restored to the consumer's active voucher wallet (`Redemption status reset to ELIGIBLE`).
42. **Rule REF-08:** Driver-partners who initiate more than 3 order cancellations per calendar week (`CANCELLED_DRIVER`) suffer temporary dispatch algorithm deprioritization (`Driver Tier penalty`).

---

## 8. Data Quality & Validation Rules (40+ Rules)

To ensure zero garbage-in-garbage-out (`GIGO`) inside BigQuery, all ETL batch pipelines (`sql/dml/`) run automated data quality assertions. Below are **42 Data Quality Validation Rules**:

### 8.1 Uniqueness & Primary Key Assertions
1. **Rule DQ-01 (`PK Uniqueness`):** `FactOrders.order_id` must be 100% unique across all partitions (`COUNT(1) - COUNT(DISTINCT order_id) = 0`).
2. **Rule DQ-02 (`PK Uniqueness`):** `FactOrderItems.order_item_id` must be strictly unique across the entire table.
3. **Rule DQ-03 (`PK Uniqueness`):** `FactPayments.payment_id` must be strictly unique.
4. **Rule DQ-04 (`PK Uniqueness`):** `FactDelivery.delivery_id` must be strictly unique.
5. **Rule DQ-05 (`Surrogate Key Uniqueness`):** Every dimension surrogate key (`customer_key`, `branch_key`, `item_key`, `driver_key`) must be strictly unique across all SCD Type 2 slices.
6. **Rule DQ-06 (`Natural Key + SCD Integrity`):** For `DimCustomer` and `DimBranch`, there must be exactly one row per natural key (`customer_id`, `branch_id`) where `is_current_record = TRUE`.

### 8.2 Referential Integrity & Foreign Key Assertions
7. **Rule DQ-07 (`FK Integrity`):** Every `FactOrders.customer_key` must exist in `DimCustomer.customer_key`. Zero orphan customer keys allowed (`Orphans defaulted to -1 Unknown Customer`).
8. **Rule DQ-08 (`FK Integrity`):** Every `FactOrders.branch_key` must exist in `DimBranch.branch_key`.
9. **Rule DQ-09 (`FK Integrity`):** Every `FactOrders.order_date_key` must exist in `DimDate.date_key`.
10. **Rule DQ-10 (`FK Integrity`):** Every `FactOrders.order_time_key` must exist in `DimTime.time_key`.
11. **Rule DQ-11 (`FK Integrity`):** Every `FactOrderItems.order_id` must exist in `FactOrders.order_id`.
12. **Rule DQ-12 (`FK Integrity`):** Every `FactDelivery.order_id` must exist in `FactOrders.order_id`.

### 8.3 Numerical Non-Negativity & Mathematical Assertions
13. **Rule DQ-13 (`Non-Negative Revenue`):** `FactOrders.food_amount_subtotal` must be `>= 0.00`.
14. **Rule DQ-14 (`Non-Negative Revenue`):** `FactOrders.delivery_fee_amount` must be `>= 0.00`.
15. **Rule DQ-15 (`Non-Negative Revenue`):** `FactOrders.gross_merchandise_value_gmv` must be `>= 0.00`.
16. **Rule DQ-16 (`Non-Negative Duration`):** `FactOrders.total_fulfillment_duration_seconds` must be `>= 0` (`and NULL if order is cancelled`).
17. **Rule DQ-17 (`Non-Negative Distance`):** `FactDelivery.transit_distance_meters` must be `>= 0`.
18. **Rule DQ-18 (`Non-Negative Commission`):** `FactOrders.merchant_commission_amount` must be `>= 0.00`.
19. **Rule DQ-19 (`Line-Item Mathematical Reconciliation`):** For every `order_id`, `SUM(FactOrderItems.item_net_amount)` must equal `FactOrders.food_amount_subtotal - FactOrders.merchant_discount_amount` within a `0.01` floating-point tolerance.
20. **Rule DQ-20 (`GMV Mathematical Reconciliation`):** `FactOrders.gross_merchandise_value_gmv` must exactly equal `food_amount_subtotal + delivery_fee_amount + small_order_surcharge + tax_amount - platform_discount_amount - merchant_discount_amount`.

### 8.4 Categorical & Domain Check Assertions
21. **Rule DQ-21 (`Order Status Domain Check`):** `FactOrders.order_status_id` must strictly belong to the allowed set (`COMPLETED`, `CANCELLED_USER`, `CANCELLED_MERCHANT`, `CANCELLED_DRIVER`, `CANCELLED_PAYMENT_FAILED`).
22. **Rule DQ-22 (`Payment Status Domain Check`):** `FactPayments.payment_status_code` must strictly belong to (`SUCCESS`, `FAILED`, `TIMEOUT`, `REFUNDED`).
23. **Rule DQ-23 (`Store Type Domain Check`):** `DimBranch.store_type_code` must strictly belong to (`DINE_IN_RESTAURANT`, `CLOUD_KITCHEN_HUB`, `KIOSK`).
24. **Rule DQ-24 (`Binary Flag Check`):** `FactOrders.is_completed`, `is_cancelled`, `is_late_delivery` must strictly contain `0` or `1`. Never `NULL` or any other integer.
25. **Rule DQ-25 (`Binary Mutual Exclusion`):** An order cannot be simultaneously completed and cancelled (`FactOrders.is_completed + FactOrders.is_cancelled <= 1`).

### 8.5 Temporal & Chronological Consistency Assertions
26. **Rule DQ-26 (`Chronological Timestamp Order`):** For completed deliveries (`FactDelivery`), timestamps must follow strict chronological sequence (`Order Placement <= Merchant Acceptance <= Driver Assignment <= Driver Pickup <= Customer Dropoff`).
27. **Rule DQ-27 (`Date Key Consistency`):** `FactOrders.order_date_key` must exactly match `CAST(FORMAT_TIMESTAMP('%Y%m%d', order_placement_timestamp) AS INT64)`.
28. **Rule DQ-28 (`Time Key Consistency`):** `FactOrders.order_time_key` must exactly match `CAST(FORMAT_TIMESTAMP('%H%M', order_placement_timestamp) AS INT64)`.
29. **Rule DQ-29 (`Future Date Exclusion`):** `FactOrders.order_date_key` cannot represent a date in the future (`order_date_key <= CURRENT_DATE() key`).
30. **Rule DQ-30 (`SCD Type 2 Chronological Range`):** In `DimCustomer` and `DimBranch`, `effective_start_timestamp` must strictly be `< effective_end_timestamp`.

### 8.6 Star Rating & Quality Bound Assertions
31. **Rule DQ-31 (`Rating Range Bound`):** If `FactOrders.customer_star_rating` is not `NULL`, it must strictly satisfy `1.0 <= customer_star_rating <= 5.0`.
32. **Rule DQ-32 (`Rating Range Bound`):** If `FactOrders.restaurant_star_rating` is not `NULL`, it must strictly satisfy `1.0 <= restaurant_star_rating <= 5.0`.
33. **Rule DQ-33 (`Cancelled Order Zero Ratings`):** If `FactOrders.is_cancelled = 1`, both `customer_star_rating` and `restaurant_star_rating` must be `NULL`.
34. **Rule DQ-34 (`Completed Order Payment Check`):** If `FactOrders.is_completed = 1`, total successful settled payment amount in `FactPayments` must equal `gross_merchandise_value_gmv`.

### 8.7 Nullability & Completeness Assertions
35. **Rule DQ-35 (`No Null Primary Keys`):** Primary keys across all 7 fact tables and 13 dimensions must never be `NULL`.
36. **Rule DQ-36 (`No Null Financial Columns`):** All financial revenue and cost columns in `FactOrders` (`food_amount_subtotal`, `gmv`, `commission`) must never be `NULL` (`Default to 0.00 if zero`).
37. **Rule DQ-37 (`No Null Geo-Coordinates`):** Active branches in `DimBranch` (`is_active_store = TRUE`) must never possess `NULL` or `0.000` latitude/longitude.
38. **Rule DQ-38 (`No Null Customer Email/Phone`):** Current active records in `DimCustomer` must possess non-null `email_address` and `phone_number`.

### 8.8 Outlier & Anomaly Bounds
39. **Rule DQ-39 (`Extreme Basket Outlier Check`):** `FactOrders.food_amount_subtotal` exceeding `Rp 15,000,000 / $1,000.00` on a single consumer order triggers an immediate manual anti-money laundering (`AML`) audit quarantine.
40. **Rule DQ-40 (`Extreme Fulfillment Lateness Check`):** `FactOrders.total_fulfillment_duration_seconds` exceeding `14,400 seconds (4 hours)` triggers an automated operational data verification check.
41. **Rule DQ-41 (`Extreme Distance Check`):** `FactDelivery.transit_distance_meters` exceeding `75,000 meters (75 km)` on a motorcycle delivery is flagged as invalid GPS drift telemetry.
42. **Rule DQ-42 (`Extreme Discount Cap Check`):** `FactOrders.platform_discount_amount` cannot exceed `100%` of `food_amount_subtotal`.

---

## 9. BigQuery Design Considerations

To guarantee sub-second query performance on Looker Studio dashboards while minimizing cloud storage and compute scanning costs (`$5.00 per TB scanned on BigQuery On-Demand pricing`), the warehouse architecture implements explicit BigQuery physical design patterns:

### 9.1 Partitioning Strategy
- **Design Rule:** All massive high-velocity fact tables (`FactOrders`, `FactOrderItems`, `FactPayments`, `FactDelivery`, `FactCustomerActivity`) must be physically partitioned by **Date (`DATE` type)** using the core event date (`e.g., PARTITION BY order_date`).
- **Why Date Partitioning?** 95% of executive Looker Studio queries filter by specific time windows (`e.g., Last 7 Days, Current Month, Year-to-Date`). Partitioning slices the physical storage so that a query for `order_date BETWEEN '2026-07-01' AND '2026-07-07'` scans only those 7 daily partition partitions, completely pruning the remaining 5+ years of historical data (`Pruning >98% of bytes scanned`).
- **Partition Granularity:** Enforce daily partitions (`DAY`). Do not use hourly partitioning on tables with `<100 GB/day` to avoid hitting BigQuery's `4,000 partition quota limit`.
- **Mandatory Partition Filter:** For all production fact tables, enable `require_partition_filter = TRUE` in the table DDL. This forces analysts and BI tools to explicitly include a date filter (`WHERE order_date >= ...`), preventing accidental full-table scans that consume massive compute budgets.

### 9.2 Clustering Strategy
- **Design Rule:** Within each daily date partition, cluster high-volume fact tables by up to 4 high-cardinality foreign key columns most frequently used in `WHERE` filtering and `JOIN` conditions.
- **Clustering Hierarchy for `FactOrders`:**
  1. `city_id` (Allows instant regional general manager queries isolating specific cities like `Jakarta Core`).
  2. `branch_key` (Speeds up restaurant-specific performance queries and joins with `DimBranch`).
  3. `customer_key` (Accelerates customer cohort lookups and user lifetime history queries).
  4. `order_status_id` (Allows instantaneous separation of completed vs. cancelled orders within a date range).
- **Clustering Hierarchy for `FactOrderItems`:**
  1. `order_id` (Ensures fast line-item retrieval when drilling down from an order header).
  2. `category_id` (Optimizes cuisine and category-level sales aggregations).
  3. `item_key` (Speeds up best-selling menu item rankings).

### 9.3 Naming Conventions
- **Case & Delimiters:** Strictly enforce `snake_case` across all dataset names, table names, column names, and view definitions (`e.g., fact_orders`, `gross_merchandise_value_gmv`).
- **Table Prefixes:**
  - `dim_`: Dimension tables (`dim_customer`, `dim_branch`).
  - `fct_`: Atomic fact tables (`fct_orders`, `fct_delivery`).
  - `agg_` or `mart_`: Pre-aggregated data mart summary tables (`mart_city_daily_revenue_summary`).
  - `stg_`: Raw staging tables loaded from cloud storage (`stg_raw_order_logs`).
- **Surrogate Keys vs. Natural Keys:** Surrogate integer keys always end in `_key` (`customer_key`, `branch_key`). Natural business alphanumeric IDs always end in `_id` (`customer_id`, `order_id`).

### 9.4 Performance, Storage & Cost Optimization
- **Denormalization of High-Frequency Attributes:** While strict star schemas separate facts and dimensions, BigQuery is a columnar MPP engine that excels at scanning wide tables. To optimize Looker Studio performance, frequently accessed dimensional attributes (`e.g., DimCity.city_name` and `DimBranch.branch_name`) can be safely denormalized directly into pre-aggregated analytical reporting views (`sql/analytics/`), eliminating multi-table join overhead during BI rendering.
- **Nested and Repeated Fields (`STRUCT` / `ARRAY`):** For advanced analytical data marts (`sql/analytics/`), leverage BigQuery's native `ARRAY<STRUCT>` data types to store `FactOrderItems` directly inside `FactOrders` as repeated records (`order_items ARRAY<STRUCT<item_id INT64, quantity INT64, price NUMERIC>>`). This achieves 100% data locality, eliminating `JOIN` operations entirely for basket queries while compressing columnar storage.
- **Materialized Views:** Create BigQuery **Materialized Views** for high-concurrency BI scorecards (`e.g., hourly GMV summaries by city`). Materialized views automatically compute incremental aggregations in the background and zero-scan raw tables when queried.
- **Long-Term Storage Cost Half-Price Discount:** BigQuery automatically discounts storage pricing by **50% (`$0.020/GB/month -> $0.010/GB/month`)** for any table or partition that has not been modified for 90 consecutive days. By enforcing immutable daily partitions on `FactOrders`, historical partitions automatically transition to long-term storage half-price tiers after 3 months without manual archival scripts.

---

## 10. Future Scalability & Machine Learning Roadmap

The enterprise dimensional data warehouse is architected not only as a backward-looking reporting repository, but as the foundational **Feature Store and Lakehouse Engine** powering advanced artificial intelligence and predictive modeling across the food delivery ecosystem:

```mermaid
flowchart TD
    BQ[(Google BigQuery Warehouse / Star Schema)] --> BQML[Google BigQuery ML Native Models]
    BQ --> VAI[Google Cloud Vertex AI Platform]
    BQ --> PUB[Pub/Sub + BigQuery Continuous Queries]

    BQML --> M1(1. Demand & Order Volume Forecasting via ARIMA_PLUS)
    BQML --> M2(2. Customer Segmentation via K-Means Clustering)
    VAI --> M3(3. Personalized Menu Recommendation via Neural Matrix Factorization)
    VAI --> M4(4. Real-Time Kitchen Prep-Time Prediction via XGBoost)
    PUB --> M5(5. Real-Time Dynamic Surge Dispatch Engine)
```

### 10.1 Native Machine Learning (`Google BigQuery ML`)
- **Demand Forecasting (`ARIMA_PLUS`):** By executing `CREATE MODEL ... USING model_type = 'ARIMA_PLUS'` directly over `FactOrders` and `DimCity`, data analysts can forecast hourly order volume across specific commercial zones 7 days in advance using standard SQL without exporting data to external Python servers.
- **Customer Segmentation (`K-Means Clustering`):** Leveraging `model_type = 'KMEANS'` over `FactCustomerActivity` and `DimCustomer` automatically clusters millions of app users into dynamic behavioral cohorts (`e.g., High-Value Weekend Feasters vs. Daily Lunch Deal Seekers`) to automate targeted push notification campaigns.

### 10.2 Advanced AI Integration (`Google Cloud Vertex AI`)
- **Personalized Menu Recommendation Systems:** Historical line-item purchase telemetry (`FactOrderItems` joined with `DimCustomer` and `DimMenu`) serves as the exact training feature dataset ingested by Vertex AI to train deep collaborative filtering algorithms (`Two-Tower Neural Networks`). Recommendations are served via low-latency API endpoints directly to consumer mobile app homepages.
- **Predictive Kitchen Preparation Duration (`Prep-Time ML`):** Historical order prep variance data (`FactDelivery.courier_kitchen_wait_seconds` joined with `FactOrderItems.quantity` and `DimBranch.store_type_code`) trains gradient boosted decision trees (`XGBoost`) in Vertex AI. This model predicts exact order readiness timestamps in real time, synchronizing courier dispatch arrival with kitchen food bagging.

### 10.3 Real-Time & Streaming Analytics Architecture
- **Real-Time Data Ingestion:** The architecture supports instant streaming ingestion via **Google Cloud Pub/Sub** connected directly to BigQuery Storage Write API (`Staging tables`). As consumer orders are placed on the mobile app, event JSON payloads flow immediately into `stg_realtime_orders` within milliseconds.
- **BigQuery Continuous Queries:** Utilizing BigQuery Continuous Queries (`Continuous SQL Execution`), real-time streaming tables are continuously joined with `DimCity` and `DimDriver` to detect instantaneous operational bottlenecks (`e.g., sudden spikes in unassigned order queues in District 4`). This triggers automated Slack alerts to logistics dispatch engineers and activates localized surge pricing algorithms in real time.
