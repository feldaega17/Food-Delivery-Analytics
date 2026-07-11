-- ==============================================================================
-- Google BigQuery DDL Script: 03_create_fact_tables.sql
-- Project: Food Delivery Business Analytics Platform
-- Purpose: Provisions the core transactional fact table `fact_orders` (`500,000+ rows`).
--          Utilizes DATE partitioning (`order_timestamp`) and multi-column clustering
--          (`restaurant_id, branch_id, customer_id, order_status`) for maximum performance.
-- ==============================================================================

CREATE OR REPLACE TABLE `food_delivery_analytics.fact_orders` (
    -- Primary & Foreign Keys
    order_id STRING NOT NULL OPTIONS(description="Unique primary key header for the transaction (`e.g., ORD-2025-1000000`)"),
    customer_id STRING NOT NULL OPTIONS(description="Foreign key linking to `dim_customers.customer_id`"),
    restaurant_id STRING NOT NULL OPTIONS(description="Foreign key linking to parent brand `dim_restaurants.restaurant_id`"),
    branch_id STRING NOT NULL OPTIONS(description="Foreign key linking to specific physical outlet `dim_branches.branch_id`"),
    menu_id STRING NOT NULL OPTIONS(description="Foreign key linking to lead basket item `dim_menus.menu_id`"),
    driver_id STRING OPTIONS(description="Foreign key linking to assigned courier `dim_drivers.driver_id` (`NULL if cancelled early`)"),
    promotion_id STRING OPTIONS(description="Foreign key linking to applied campaign `dim_promotions.promotion_id` (`NULL if no voucher used`)"),

    -- Chronological Fulfillment Timestamps (`BR-091 to BR-098`)
    order_timestamp TIMESTAMP NOT NULL OPTIONS(description="Exact UTC timestamp when customer placed order at POS"),
    preparation_time TIMESTAMP OPTIONS(description="Kitchen ready timestamp (`order_timestamp + POS accept latency + kitchen prep time`)"),
    pickup_time TIMESTAMP OPTIONS(description="Driver pickup timestamp (`MAX of kitchen ready and driver arrival + bagging buffer`)"),
    delivery_time TIMESTAMP OPTIONS(description="Customer dropoff completion timestamp (`pickup_time + GPS transit duration`)"),
    completion_time TIMESTAMP OPTIONS(description="Final terminal state timestamp (`matches delivery_time or cancellation timestamp`)"),

    -- Core Financials (`Subtotal + Tax [11%] + Delivery Fee - Discount = Final Amount`)
    subtotal FLOAT64 NOT NULL OPTIONS(description="Gross food basket subtotal (`including small order surcharge if < Rp 35k`)"),
    discount FLOAT64 NOT NULL OPTIONS(description="Total promotional discount applied (`capped by max_discount_amount`)"),
    tax FLOAT64 NOT NULL OPTIONS(description="Government restaurant tax (`11% PB1 applied directly to subtotal`)"),
    delivery_fee FLOAT64 NOT NULL OPTIONS(description="Calculated delivery distance charge after weather surge and VIP subsidies (`Rp 0 if VIP >= Rp 50k`)"),
    final_amount FLOAT64 NOT NULL OPTIONS(description="Net customer checkout amount paid at gateway"),

    -- Operational & Quality Statuses
    payment_method STRING NOT NULL OPTIONS(description="Selected payment gateway (`GoPay/OVO E-Wallet, Credit Card, Cash on Delivery COD, Bank Transfer`)"),
    order_status STRING NOT NULL OPTIONS(description="Terminal order lifecycle state (`COMPLETED, CANCELLED_USER, CANCELLED_MERCHANT, CANCELLED_DRIVER, CANCELLED_PAYMENT_FAILED`)"),
    customer_rating FLOAT64 OPTIONS(description="Customer CSAT star rating (`1.0 to 5.0`). Enforces SLA cliff (`>60m yields mostly 1-3 stars`). Canceled orders strictly NULL."),
    weather STRING OPTIONS(description="Weather condition during transaction (`CLEAR / SUNNY, LIGHT_RAIN, HEAVY_MONSOON_STORM`)"),
    holiday BOOL OPTIONS(description="True if order occurred on a public holiday"),
    weekday STRING OPTIONS(description="Day of week string name (`Monday through Sunday`)"),

    -- Enriched Temporal Dimensions
    order_year INT64 OPTIONS(description="Year of order (`e.g., 2025`)"),
    order_quarter INT64 OPTIONS(description="Quarter of order (`1 to 4`)"),
    order_month INT64 OPTIONS(description="Month of order (`1 to 12`)"),
    order_week INT64 OPTIONS(description="ISO week number (`1 to 53`)"),
    order_weekday_num INT64 OPTIONS(description="Day of week integer (`1=Monday, 7=Sunday`)"),
    order_weekday_name STRING OPTIONS(description="Full day name"),
    is_weekend BOOL OPTIONS(description="Boolean flag (`TRUE if Saturday or Sunday`)"),
    order_hour INT64 OPTIONS(description="Hour of day (`0 to 23`)"),
    meal_time_window STRING OPTIONS(description="Operational meal window classification (`Breakfast, Lunch, Afternoon, Dinner, Night`)"),

    -- Enriched Behavioral & Basket Classifications
    order_value_category STRING OPTIONS(description="Basket subtotal tier (`Budget < Rp 45k, Mid-Tier Rp 45k-90k, Premium > Rp 90k`)"),
    voucher_used_flag BOOL OPTIONS(description="True if any promotion/voucher was applied (`promotion_id IS NOT NULL AND discount > 0`)"),
    membership STRING OPTIONS(description="Customer membership tier at time of order (`FREE_USER vs VIP_SUBSCRIBER`)"),
    customer_status STRING OPTIONS(description="Customer lifecycle status (`Active vs Hibernating vs Churned`)"),
    customer_segment STRING OPTIONS(description="Aggregated customer segment (`VIP Customer, Regular Customer, Occasional Customer`)"),

    -- Enriched Logistics Fulfillment Durations (in Minutes)
    preparation_duration_minutes FLOAT64 OPTIONS(description="Kitchen preparation elapsed duration (`preparation_time - order_timestamp in minutes`)"),
    delivery_duration_minutes FLOAT64 OPTIONS(description="Transit elapsed duration (`delivery_time - pickup_time in minutes`)"),
    total_fulfillment_duration_minutes FLOAT64 OPTIONS(description="Total end-to-end fulfillment duration (`completion_time - order_timestamp in minutes`)"),
    is_late_delivery BOOL OPTIONS(description="SLA breach indicator (`TRUE if total_fulfillment_duration_minutes > 45.0 on COMPLETED order`)"),

    -- Enriched Unit Margin & Platform Unit Economics
    branch_name STRING OPTIONS(description="Physical branch display name"),
    commission_rate_pct FLOAT64 OPTIONS(description="Platform take rate / commission (`15% Cloud Kitchen, 20% Key Account, 25% Independent`)"),
    merchant_commission_amount FLOAT64 OPTIONS(description="Platform revenue from merchant commission (`Subtotal * commission_rate_pct`)"),
    net_platform_revenue FLOAT64 OPTIONS(description="Total net platform revenue (`Merchant Commission + Delivery Fee - Platform Discounts`)"),
    gross_profit_margin_pct FLOAT64 OPTIONS(description="Platform unit margin percentage (`(Net Platform Revenue / Final Amount) * 100`)")
)
PARTITION BY DATE(order_timestamp)
CLUSTER BY restaurant_id, branch_id, customer_id, order_status
OPTIONS(
    description="Core Enterprise Transactional Fact Table (`500,000+ records`). Partitioned daily and clustered by key entity hierarchies for optimal analytical query pruning."
);
