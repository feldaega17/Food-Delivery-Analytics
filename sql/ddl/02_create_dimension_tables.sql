-- ==============================================================================
-- Google BigQuery DDL Script: 02_create_dimension_tables.sql
-- Project: Food Delivery Business Analytics Platform
-- Purpose: Provisions all 7 dimension tables (`dim_customers`, `dim_restaurants`,
--          `dim_branches`, `dim_menus`, `dim_drivers`, `dim_promotions`, `dim_calendar`)
--          with enterprise best practices: clustering, nullability, and descriptions.
-- ==============================================================================

-- 1. Dimension Table: dim_customers
CREATE OR REPLACE TABLE `food_delivery_analytics.dim_customers` (
    customer_id STRING NOT NULL OPTIONS(description="Unique primary key identifier for the customer (`e.g., CUST-1048192`)"),
    first_order_date TIMESTAMP OPTIONS(description="Timestamp when the customer placed their very first order on the platform"),
    gender STRING OPTIONS(description="Customer gender (`Male / Female / Other`)"),
    age INT64 OPTIONS(description="Customer age in years (`clamped 18-65`)"),
    city STRING OPTIONS(description="Primary residential city (`e.g., Jakarta Core, Surabaya Core`)"),
    province STRING OPTIONS(description="Province location (`e.g., DKI Jakarta, Jawa Timur`)"),
    membership STRING OPTIONS(description="Platform loyalty tier (`FREE_USER vs VIP_SUBSCRIBER`)"),
    registration_channel STRING OPTIONS(description="Acquisition channel (`Organic App, Google Search, Referral, Paid Ads`)"),
    preferred_payment STRING OPTIONS(description="Primary digital wallet / payment gateway preference"),
    customer_status STRING OPTIONS(description="Lifecycle segmentation status (`Active, Hibernating, Churned`)")
)
CLUSTER BY city, membership, customer_status
OPTIONS(
    description="Customer Master Dimension: Tracks demographics, lifecycle status, acquisition channels, and membership tiers."
);


-- 2. Dimension Table: dim_restaurants
CREATE OR REPLACE TABLE `food_delivery_analytics.dim_restaurants` (
    restaurant_id STRING NOT NULL OPTIONS(description="Unique primary key for parent restaurant brand (`e.g., REST-1004`)"),
    restaurant_name STRING OPTIONS(description="Official brand display name"),
    brand STRING OPTIONS(description="Parent corporate brand group"),
    city STRING OPTIONS(description="Headquarters city location"),
    province STRING OPTIONS(description="Headquarters province"),
    opening_year INT64 OPTIONS(description="Year the brand first partnered with the platform"),
    average_rating FLOAT64 OPTIONS(description="Aggregated lifetime customer star rating across all branches (`1.0 to 5.0`)")
)
CLUSTER BY city, brand
OPTIONS(
    description="Restaurant Master Dimension: Houses brand hierarchy, partnership history, and aggregate brand quality metrics."
);


-- 3. Dimension Table: dim_branches
CREATE OR REPLACE TABLE `food_delivery_analytics.dim_branches` (
    branch_id STRING NOT NULL OPTIONS(description="Unique primary key for physical outlet / kitchen (`e.g., BR-20012`)"),
    restaurant_id STRING NOT NULL OPTIONS(description="Foreign key linking to parent `dim_restaurants.restaurant_id`"),
    branch_name STRING OPTIONS(description="Specific branch display name (`e.g., Ayam Geprek Hangry - SCBD Cloud Kitchen`)"),
    city STRING OPTIONS(description="Operating city where the branch kitchen is located"),
    province STRING OPTIONS(description="Operating province"),
    latitude FLOAT64 OPTIONS(description="Exact GPS latitude coordinates of the kitchen"),
    longitude FLOAT64 OPTIONS(description="Exact GPS longitude coordinates of the kitchen"),
    opening_date TIMESTAMP OPTIONS(description="Exact date and time when the physical branch became active on the platform"),
    seating_capacity INT64 OPTIONS(description="Dine-in capacity (`0 for pure Cloud Kitchens`)"),
    target_prep_time_minutes INT64 OPTIONS(description="SLA target kitchen preparation time in minutes (`e.g., 12m for Cloud Kitchens`)"),
    operating_hours STRING OPTIONS(description="Daily operating window (`e.g., 07:00-23:00 or 24/7`)"),
    is_active BOOL OPTIONS(description="Boolean flag indicating whether the branch is currently accepting orders (`TRUE/FALSE`)")
)
CLUSTER BY restaurant_id, city, is_active
OPTIONS(
    description="Branch & Kitchen Dimension: Stores physical GPS coordinates, target SLAs, capacity, and operational status."
);


-- 4. Dimension Table: dim_menus
CREATE OR REPLACE TABLE `food_delivery_analytics.dim_menus` (
    menu_id STRING NOT NULL OPTIONS(description="Unique primary key for specific menu SKU (`e.g., MENU-50114`)"),
    restaurant_id STRING NOT NULL OPTIONS(description="Foreign key linking to parent `dim_restaurants.restaurant_id`"),
    item_name STRING OPTIONS(description="Item name displayed on menu (`e.g., Signature Chicken Katsu Rice Bowl`)"),
    category STRING OPTIONS(description="Culinary category (`Chicken, Rice Bowl, Beverage, Coffee, Dessert, Snack`)"),
    price FLOAT64 OPTIONS(description="Listed consumer retail price (`subtotal basis before vouchers`)"),
    cost FLOAT64 OPTIONS(description="Estimated kitchen COGS / preparation cost (`used for gross margin computation`)"),
    preparation_time INT64 OPTIONS(description="Estimated kitchen preparation minutes for this specific item"),
    availability BOOL OPTIONS(description="Real-time stock availability indicator (`TRUE if in stock`)")
)
CLUSTER BY restaurant_id, category, availability
OPTIONS(
    description="Menu & SKU Dimension: Contains catalog hierarchy, pricing, COGS estimates, and stock status."
);


-- 5. Dimension Table: dim_drivers
CREATE OR REPLACE TABLE `food_delivery_analytics.dim_drivers` (
    driver_id STRING NOT NULL OPTIONS(description="Unique primary key for delivery driver / courier (`e.g., DRV-40112`)"),
    full_name STRING OPTIONS(description="Courier display name"),
    experience_months INT64 OPTIONS(description="Total tenure in months operating on the platform"),
    experience_years FLOAT64 OPTIONS(description="Tenure converted to fractional years"),
    vehicle STRING OPTIONS(description="Courier vehicle classification (`Motorcycle, E-Bike, Bicycle`)"),
    city STRING OPTIONS(description="Assigned operating city zone"),
    rating FLOAT64 OPTIONS(description="Cumulative average customer star rating for the driver (`1.0 to 5.0`)"),
    status STRING OPTIONS(description="Current operational status (`Active vs Inactive/Suspended`)")
)
CLUSTER BY city, vehicle, status
OPTIONS(
    description="Driver Logistics Dimension: Tracks courier tenure, assigned zones, vehicle types, and quality ratings."
);


-- 6. Dimension Table: dim_promotions
CREATE OR REPLACE TABLE `food_delivery_analytics.dim_promotions` (
    promotion_id STRING NOT NULL OPTIONS(description="Unique primary key for marketing campaign / voucher (`e.g., PROMO-001`)"),
    campaign_name STRING OPTIONS(description="Internal marketing campaign identifier (`e.g., Payday Flash Sale 25% Off`)"),
    promotion_type STRING OPTIONS(description="Voucher mechanism (`Discount vs Free Delivery vs Flat Voucher`)"),
    discount_value FLOAT64 OPTIONS(description="Percentage discount (`e.g., 25.0`) or flat dollar value"),
    max_discount_amount FLOAT64 OPTIONS(description="Maximum discount cap (`e.g., Rp 30,000 max`)"),
    min_order_amount FLOAT64 OPTIONS(description="Minimum basket subtotal required to trigger voucher eligibility"),
    funding_source STRING OPTIONS(description="Subsidy split (`Platform Subsidized vs Merchant Subsidized vs Co-Funded`)"),
    start_date TIMESTAMP OPTIONS(description="Campaign validity start timestamp"),
    end_date TIMESTAMP OPTIONS(description="Campaign expiration timestamp"),
    is_active BOOL OPTIONS(description="Boolean flag indicating active campaign availability")
)
CLUSTER BY promotion_type, funding_source, is_active
OPTIONS(
    description="Marketing Promotions Dimension: Catalogs discount campaigns, funding subsidies, and eligibility rules."
);


-- 7. Dimension Table: dim_calendar
CREATE OR REPLACE TABLE `food_delivery_analytics.dim_calendar` (
    date TIMESTAMP NOT NULL OPTIONS(description="Full calendar date (`e.g., 2025-04-12 00:00:00 UTC`)"),
    date_key INT64 NOT NULL OPTIONS(description="Integer date lookup key (`e.g., 20250412`)"),
    weekday INT64 OPTIONS(description="Day of week integer (`1=Monday through 7=Sunday`)"),
    day_name STRING OPTIONS(description="Full day name (`Monday, Tuesday, ... Sunday`)"),
    weekend BOOL OPTIONS(description="True if Saturday or Sunday"),
    holiday BOOL OPTIONS(description="True if public holiday"),
    ramadan BOOL OPTIONS(description="True during Ramadan fasting month (`impacts Iftar & Sahur peak shifts`)"),
    christmas BOOL OPTIONS(description="True during Christmas holiday window"),
    new_year BOOL OPTIONS(description="True during New Year holiday window"),
    national_holiday STRING OPTIONS(description="Specific holiday name if applicable (`e.g., Eid al-Fitr, Independence Day`)")
)
CLUSTER BY weekend, holiday, ramadan
OPTIONS(
    description="Time & Calendar Dimension: Enables temporal reporting, holiday adjustments, and Ramadan shift analytics."
);
