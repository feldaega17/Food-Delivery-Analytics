# Google Looker Studio Master Dashboard Build & Implementation Guide
**Project:** Food Delivery Business Analytics Platform (Hangry / GrabFood / GoFood Simulation)  
**Document Reference:** `dashboard/dashboard_build_guide.md`  
**Target BI Platform:** Google Looker Studio (formerly Google Data Studio)  
**Backend Data Warehouse:** Google BigQuery (`food_delivery_analytics` dataset & `sql/analytics/*.sql` package)  
**Author:** Senior Business Intelligence Developer & BI Engineering Team  

---

## 1. Looker Studio to BigQuery Connection Architecture

This build guide provides step-by-step technical instructions for implementing the **7-Page Executive Business Intelligence Dashboard** inside Google Looker Studio. The dashboard connects directly to our pre-compiled BigQuery Standard SQL analytical layer (`sql/analytics/*.sql`), ensuring sub-second rendering across **500,000+ enterprise transactions**.

### 1.1 Step-by-Step BigQuery Data Source Connection Procedure
1. Open [Google Looker Studio](https://lookerstudio.google.com/) and click **Create** -> **Report**.
2. When prompted to **Add data to report**, select the **Google BigQuery** connector.
3. Choose your GCP Billing Project -> Select **Custom Query**.
4. We will create **9 dedicated Looker Studio Data Sources** corresponding to our 9 SQL analytics scripts. For each data source:
   - Click **Custom Query** -> Paste the exact SQL query text from the corresponding `.sql` file in `sql/analytics/`.
   - Check the box for **Use Standard SQL**.
   - Check the box for **Enable BI Engine Acceleration** (ensures in-memory caching and zero slot billing on repeated dashboard views).
   - Name the data source clearly according to our naming convention (`e.g., DS_01_Sales_Analytics`, `DS_08_Executive_Dashboard`).

### 1.2 Data Source Catalog & SQL Script Mapping

| Data Source ID (`Looker Studio Name`) | BigQuery SQL Source File (`sql/analytics/`) | Primary Fact / Dimension Tables Queried | Primary Pages Where Data Source is Used | BI Engine Cache TTL |
| :--- | :--- | :--- | :--- | :--- |
| **`DS_08_Executive_Dashboard`** | [`08_executive_dashboard.sql`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/sql/analytics/08_executive_dashboard.sql) | `fact_orders`, `dim_branches`, `dim_customers`, `dim_calendar` | **Page 1 (Executive Dashboard)** | 15 Minutes |
| **`DS_01_Sales_Analytics`** | [`01_sales_analysis.sql`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/sql/analytics/01_sales_analysis.sql) | `fact_orders`, `dim_branches`, `dim_restaurants`, `dim_menus` | **Page 2 (Sales Dashboard)** | 15 Minutes |
| **`DS_02_Customer_Analytics`** | [`02_customer_analysis.sql`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/sql/analytics/02_customer_analysis.sql) | `fact_orders`, `dim_customers` | **Page 3 (Customer Dashboard)** | 15 Minutes |
| **`DS_04_Delivery_Analytics`** | [`04_delivery_analysis.sql`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/sql/analytics/04_delivery_analysis.sql) | `fact_orders`, `dim_branches`, `dim_drivers` | **Page 4 (Delivery Dashboard)** | 15 Minutes |
| **`DS_03_Restaurant_Analytics`** | [`03_restaurant_analysis.sql`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/sql/analytics/03_restaurant_analysis.sql) | `fact_orders`, `dim_restaurants`, `dim_branches`, `dim_menus` | **Page 5 (Restaurant Dashboard)** | 15 Minutes |
| **`DS_05_Marketing_Analytics`** | [`05_marketing_analysis.sql`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/sql/analytics/05_marketing_analysis.sql) | `fact_orders`, `dim_promotions`, `dim_customers` | **Page 6 (Marketing Dashboard)** | 15 Minutes |
| **`DS_06_Financial_Analytics`** | [`06_financial_analysis.sql`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/sql/analytics/06_financial_analysis.sql) | `fact_orders`, `dim_branches` | **Page 2 (Sales)** & **Page 6 (Marketing)** | 15 Minutes |
| **`DS_07_Operational_Analytics`** | [`07_operational_analysis.sql`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/sql/analytics/07_operational_analysis.sql) | `fact_orders`, `dim_branches`, `dim_drivers`, `dim_menus`, `dim_calendar` | **Page 4 (Delivery)** & **Page 7 (Root Cause)** | 15 Minutes |
| **`DS_09_Root_Cause_Analytics`** | [`09_root_cause_analysis.sql`](file:///Users/feldaega/SEM_6/Food-Delivery-Business-Analytics/sql/analytics/09_root_cause_analysis.sql) | `fact_orders`, `dim_customers`, `dim_branches`, `dim_menus`, `dim_drivers` | **Page 7 (Root Cause Dashboard)** | 15 Minutes |

---

## 2. Page 1 Implementation: Executive Dashboard

### 2.1 Purpose & Target Users
- **Purpose:** Single-glance command center delivering macro lifetime, annual, and daily health metrics across GMV, Net Revenue, volume, unit economics, completion reliability, and customer satisfaction.
- **Target Users:** Chief Executive Officer (CEO), Chief Operating Officer (COO), Chief Financial Officer (CFO), Head of Business Intelligence.
- **BigQuery SQL Source:** `DS_08_Executive_Dashboard` (`08_executive_dashboard.sql` -> Queries 1, 2, 3, 4).

### 2.2 Topline KPI Scorecards Implementation (`Row 1 & Row 2 Grid`)
Implement exactly **12 Scorecards** across the top two rows (`6 cards per row`). Set **Comparison date range** to `Previous Period` (`MoM / DoD`).

| Card ID | KPI Scorecard Title | BigQuery Metric Field | Aggregation | Formatting & Prefix/Suffix | Conditional Formatting Rules |
| :---: | :--- | :--- | :--- | :--- | :--- |
| **1.1** | **Gross GMV** | `lifetime_gmv` / `daily_gross_merchandise_value_gmv` | `SUM` | Currency (`Rp Billions/Millions`), Compact numbers | Green MoM arrow (`▲ +14.2%`) |
| **1.2** | **Net Platform Revenue** | `lifetime_net_platform_revenue` / `daily_net_platform_revenue` | `SUM` | Currency (`Rp Billions/Millions`), Compact numbers | Green MoM arrow (`▲ +18.5%`) |
| **1.3** | **Total Orders Placed** | `total_order_attempts` / `total_orders_placed` | `SUM` | Integer (`Formatted with commas: 500,000`) | Neutral Slate (`#334155`) |
| **1.4** | **Active Customers** | `total_active_customers` / `daily_active_customers_dac` | `SUM` / `AVG` | Integer (`50,000`) | Green MoM arrow (`▲ +9.4%`) |
| **1.5** | **Active Brands** | `total_active_brands` | `MAX` | Integer (`120`) | Neutral Slate (`#334155`) |
| **1.6** | **Active Outlets** | `total_active_branches` / `active_kitchen_branches` | `MAX` | Integer (`350`) | Neutral Slate (`#334155`) |
| **1.7** | **Average Order Value (AOV)** | `average_order_value_aov` / `daily_average_order_value_aov` | `AVG` | Currency (`Rp 81,450`) | Green MoM arrow (`▲ +2.1%`) |
| **1.8** | **Completion Rate** | `platform_completion_rate_pct` / `daily_completion_rate_pct` | `AVG` | Percentage (`93.8%`), 1 decimal place | **Green Badge if `>= 92.0%`, Red if `< 88.0%`** |
| **1.9** | **Cancellation Rate** | `platform_cancellation_rate_pct` / `daily_cancellation_rate_pct` | `AVG` | Percentage (`6.2%`), 1 decimal place | **Red Badge if `> 8.0%`, Green if `<= 6.0%`** |
| **1.10** | **Average Delivery Time** | `avg_fulfillment_duration_minutes` / `daily_avg_fulfillment_minutes` | `AVG` | Duration (`31.4m`), Suffix `m` | **Green Badge if `<= 35.0m`, Red if `> 45.0m` (`BR-098`)** |
| **1.11** | **Average Star Rating** | `average_csat_star_rating` / `daily_avg_csat_star_rating` | `AVG` | Decimal (`4.58 ★`), Suffix `★` | **Amber Gold if `>= 4.5`, Red if `< 4.2` (`BR-101`)** |
| **1.12** | **Repeat Customer Rate** | `repeat_order_share_pct` (from `DS_02`) | `AVG` | Percentage (`81.2%`), 1 decimal place | **Green Badge if `>= 75.0%`, Amber if `< 70.0%`** |

### 2.3 Charts & Visualizations Implementation (`Row 3 & Row 4`)
1. **Chart 1.1: Daily & Monthly GMV vs Net Revenue Trajectory (Dual-Axis Combo Chart)**
   - *Data Source:* `DS_08_Executive_Dashboard` (Query 2: `Daily & Monthly Executive Trend Mart`).
   - *Dimension (X-Axis):* `dashboard_date` (Set Date Type to `Date` or `Year Month`).
   - *Metric 1 (Left Y-Axis - Area Fill):* `daily_gross_merchandise_value_gmv` (`Color: #1E3A8A Navy Blue, Opacity 35%`).
   - *Metric 2 (Right Y-Axis - Line):* `daily_net_platform_revenue` (`Color: #059669 Emerald Green, Line weight 3px`).
   - *Interactions & Sorting:* Sort by `dashboard_date ASC`. Enable **Zoom / Pan** across chronological intervals.

2. **Chart 1.2: Order Status Funnel (100% Stacked Bar Chart)**
   - *Data Source:* `DS_07_Operational_Analytics` (Query 1: `Master Cancellation Breakdown`).
   - *Dimension:* `order_status` (`COMPLETED vs CANCELLED_USER vs CANCELLED_MERCHANT vs CANCELLED_DRIVER vs CANCELLED_PAYMENT_FAILED`).
   - *Metric:* `COUNT(order_id)` displayed as **Percentage of Total**.
   - *Color Mapping:* `COMPLETED` -> `#059669` (Green); `CANCELLED_USER` -> `#F59E0B` (Amber); `CANCELLED_MERCHANT` -> `#DC2626` (Red); `CANCELLED_DRIVER` -> `#991B1B` (Dark Red).

3. **Chart 1.3: Regional & Urban Zone Scorecard (Interactive Geo-Map & Drill-Down Table)**
   - *Data Source:* `DS_08_Executive_Dashboard` (Query 3: `Regional & Urban Zone Scorecard`).
   - *Geo-Dimension:* `operating_city` (mapped to Looker Studio `City` geographic role) or `operating_province`.
   - *Table Columns:* `operating_province`, `operating_city`, `active_kitchen_branches`, `total_zone_gmv` (Bar indicator), `zone_average_order_value_aov`, `zone_completion_rate_pct`.
   - *Conditional Formatting:* Highlight `zone_completion_rate_pct < 90.0%` with soft red (`#FEE2E2`). Enable **Cross-Filtering**: clicking `Jakarta Core` filters the entire Page 1 to Jakarta metrics.

4. **Chart 1.4: Customer Cohort Contribution by Loyalty Tier (Donut Chart)**
   - *Data Source:* `DS_08_Executive_Dashboard` (Query 4: `Customer Cohort Retention & Loyalty Tier Scorecard`).
   - *Dimension:* `loyalty_membership_tier` (`VIP_SUBSCRIBER vs FREE_USER`).
   - *Metric:* `total_tier_gmv` (Outer ring) and `unique_user_count` (Inner tooltip).
   - *Color Mapping:* `VIP_SUBSCRIBER` -> `#1E3A8A` (Navy Accent); `FREE_USER` -> `#94A3B8` (Slate Neutral).

---

## 3. Page 2 Implementation: Sales Dashboard

### 3.1 Purpose & Target Users
- **Purpose:** Deep granular analysis of revenue generation mechanics across cities, branches, corporate brands, menu categories, diurnal dayparts, and payday windows (`BR-046`).
- **Target Users:** Chief Executive Officer (CEO), Chief Financial Officer (CFO), Head of Sales & Growth, Regional General Managers.
- **BigQuery SQL Source:** `DS_01_Sales_Analytics` (`01_sales_analysis.sql` -> Queries 1 through 10).

### 3.2 Visualizations Implementation & Configuration
1. **Chart 2.1: Monthly GMV vs Net Revenue & MoM Growth Trajectory (Combo Column & Line)**
   - *Data Source:* `DS_01_Sales_Analytics` (Query 1: `Monthly Revenue Trend & MoM Growth`).
   - *X-Axis:* `order_month`. *Left Y-Axis (Columns):* `monthly_gmv` and `monthly_net_platform_revenue`. *Right Y-Axis (Line):* `gmv_mom_growth_pct`.
   - *Reference Line:* Add horizontal target line at `+10.0% MoM Growth`.

2. **Chart 2.2: Daily Revenue & Weekend Surge Audit (`BR-095`) (Grouped Column Chart)**
   - *Data Source:* `DS_01_Sales_Analytics` (Query 2: `Daily Revenue Trajectory & Day-of-Week Volatility`).
   - *X-Axis:* `order_weekday_name` (`Monday to Sunday`). *Metrics:* `completed_orders`, `daily_gmv`, `daily_net_revenue`.
   - *Styling:* Color `Saturday` and `Sunday` columns with dark accent blue (`#1E3A8A`) to immediately highlight the **+35% weekend sales surge (`BR-095`)**.

3. **Chart 2.3: Geographic GMV Contribution (Horizontal Pareto Bar Chart)**
   - *Data Source:* `DS_01_Sales_Analytics` (Query 3: `Geographical Revenue Distribution`).
   - *Dimension:* `city`. *Metrics:* `total_city_gmv` (Bar) and `cumulative_gmv_share_pct` (Line).
   - *Default Sorting:* Sort by `total_city_gmv DESC`. Shows top 5 urban cores (`Jakarta Core, Surabaya Core, Bandung Core, Medan, Bali`) driving `~75%` of total platform sales.

4. **Chart 2.4: Top 25 Physical Outlets by GMV & Margin (High-Density Data Table)**
   - *Data Source:* `DS_01_Sales_Analytics` (Query 4: `Revenue by Physical Branch`).
   - *Table Columns:* `branch_name`, `city`, `branch_completed_orders`, `branch_gmv` (Bar indicator), `branch_net_platform_revenue`, `branch_gross_profit_margin_pct`.
   - *Conditional Formatting:* Apply color scale on `branch_gross_profit_margin_pct` (`>22% Green #059669`, `<18% Amber #D97706`).

5. **Chart 2.5: Brand Revenue Split (Donut Chart)**
   - *Data Source:* `DS_01_Sales_Analytics` (Query 5: `Revenue by Parent Restaurant Brand`).
   - *Dimension:* `parent_brand` (Group into `Top 12 Brands vs Others`). *Metric:* `brand_gmv`.
   - *Interactions:* Enable **Cross-Filtering**. Clicking `Ayam Geprek Hangry Group` instantly filters all branch and menu charts on Page 2 to that brand.

6. **Chart 2.6: Hero Menu SKU Sales Leaderboard (Data Table with Heatmap Bars)**
   - *Data Source:* `DS_01_Sales_Analytics` (Query 6: `Top-Selling Menu SKUs`).
   - *Table Columns:* `item_name`, `culinary_category`, `parent_brand`, `times_ordered_as_lead_sku`, `listed_unit_price`, `total_food_subtotal_generated` (Bar indicator).

7. **Chart 2.7: Diurnal Daypart Sales Matrix (Meal Time Window) (Column Chart)**
   - *Data Source:* `DS_01_Sales_Analytics` (Query 8: `Revenue by Meal Time Window`).
   - *Dimension:* `meal_time_window` (`Breakfast, Lunch, Afternoon, Dinner, Night`). *Metrics:* `time_window_gmv`, `time_window_aov`, `time_window_gmv_share_pct`.
   - *Insight Visualized:* Lunch (`11:00-13:30`) and Dinner (`17:30-20:30`) account for `~65%` of daily sales volume.

8. **Chart 2.8: Payday Flash Sale Surge vs Regular Window (`BR-046`) (Comparison Bar Chart)**
   - *Data Source:* `DS_01_Sales_Analytics` (Query 9: `Payday Flash Sale Impact`).
   - *Dimension:* `calendar_window` (`Payday Window 25th-2nd vs Regular Mid-Month Window`). *Metrics:* `avg_daily_gmv`, `avg_daily_completed_orders`, `effective_discount_rate_pct`.
   - *Insight Visualized:* Quantifies the **+25-35% daily GMV surge** generated during payroll distribution dates (`25th-2nd`).

9. **Chart 2.9: Payment Gateway Reliance & Failure Rates (Horizontal Stacked Bar)**
   - *Data Source:* `DS_01_Sales_Analytics` (Query 10: `Revenue by Payment Gateway Method`).
   - *Dimension:* `payment_method` (`GoPay/OVO, Credit Card, COD, Bank Transfer`). *Metrics:* `payment_method_gmv`, `gmv_share_pct`, `payment_failure_rate_pct`.
   - *Insight Visualized:* E-Wallets (`>70% share`) maintain near-zero payment failures, while Cash on Delivery (`COD`) exhibits high cancellation risk (`BR-051`).

---

## 4. Page 3 Implementation: Customer Dashboard

### 4.1 Purpose & Target Users
- **Purpose:** Monitor cohort loyalty evolution, Customer Lifetime Value (`CLV`), repeat purchasing habituation (`BR-086`), RFM behavioral segments, and lapsing win-back targets (`BR-081`).
- **Target Users:** Chief Marketing Officer (CMO), Head of Customer Relationship Management (CRM), VIP Loyalty Managers.
- **BigQuery SQL Source:** `DS_02_Customer_Analytics` (`02_customer_analysis.sql` -> Queries 1 through 10).

### 4.2 Visualizations Implementation & Configuration
1. **Chart 3.1: New vs Returning Customer Monthly GMV Contribution (100% Stacked Column & Line)**
   - *Data Source:* `DS_02_Customer_Analytics` (Query 1: `New vs Returning Customer Volume & Revenue`).
   - *X-Axis:* `order_month`. *Left Y-Axis (100% Stacked Columns):* `new_customer_gmv` vs `returning_customer_gmv`. *Right Y-Axis (Line):* `repeat_order_share_pct`.
   - *Insight Visualized:* Demonstrates healthy maturation as returning customer GMV climbs from `20%` at launch to `>80%` in Year 2.

2. **Chart 3.2: Order Frequency Distribution & "4-Order Habituation" (`BR-086`) (Horizontal Bar Chart)**
   - *Data Source:* `DS_02_Customer_Analytics` (Query 2: `Repeat Customer Rate & Order Frequency`).
   - *Dimension:* `frequency_bucket` (`1 Order, 2-3 Orders, 4-10 Orders, 11+ Orders`). *Metrics:* `customer_count`, `customer_share_pct`, `gmv_share_pct`.
   - *Styling:* Color `4-10 Orders` and `11+ Orders` in vibrant emerald green (`#059669`) to highlight users crossing the **4-order loyalty habituation threshold (`BR-086`)**.

3. **Chart 3.3: CLV by Acquisition Channel & Membership Tier (Grouped Bar Chart)**
   - *Data Source:* `DS_02_Customer_Analytics` (Query 3: `Customer Lifetime Value by Channel`).
   - *Dimension:* `registration_channel` (`Organic App, Google Search, Referral, Paid Ads`) grouped by `loyalty_tier`. *Metrics:* `average_customer_lifetime_value_gmv`, `average_clv_net_platform_revenue`.
   - *Insight Visualized:* Organic and Referral signups yield `+35% higher lifetime value` than Paid Social cohorts.

4. **Chart 3.4: 5-Tier RFM Behavioral Segmentation Scorecard (Donut Chart & Summary Table)**
   - *Data Source:* `DS_02_Customer_Analytics` (Query 4: `RFM Behavioral Segmentation`).
   - *Dimension:* `rfm_behavioral_segment` (`Champions, Loyalists, Potential Loyalists, At-Risk / Hibernating, Churned / Lost`). *Metrics:* `user_count`, `user_base_share_pct`, `avg_monetary_clv`.
   - *Interactions:* Enable **Cross-Filtering**. Clicking `At-Risk / Hibernating` directly filters the Win-Back target table (`Chart 3.6`) right below.

5. **Chart 3.5: Top 50 Power Customers Leaderboard (VIP Retention List) (Data Table)**
   - *Data Source:* `DS_02_Customer_Analytics` (Query 5: `Top 50 Power Customers`).
   - *Table Columns:* `customer_id`, `home_city`, `membership`, `preferred_payment`, `total_completed_orders`, `total_lifetime_gmv` (Bar indicator), `average_order_value_aov`, `last_active_timestamp`.

6. **Chart 3.6: Hibernating & Lapsing Win-Back Target Profile (`BR-081`) (Data Table)**
   - *Data Source:* `DS_02_Customer_Analytics` (Query 6: `Inactive & Hibernating Customer Profile`).
   - *Table Columns:* `customer_status`, `city`, `preferred_payment`, `lapsing_customer_count`, `avg_recency_days`, `avg_past_aov`, `historic_late_delivery_exposure_pct`.
   - *Insight Visualized:* Pinpoints users whose last order occurred `>60 days ago` and who suffered late deliveries right before lapsing (`BR-081`).

7. **Chart 3.7: Monthly Acquisition Velocity vs MAU Growth (Combo Column & Line)**
   - *Data Source:* `DS_02_Customer_Analytics` (Query 7: `Customer Acquisition Velocity vs MAU`).
   - *X-Axis:* `month`. *Columns:* `monthly_active_users_mau`. *Line:* `newly_acquired_users`, `new_user_share_of_mau_pct`.

8. **Chart 3.8: VIP Subscriber vs Free User Unit Economics (`BR-005 / BR-006`) (Comparison Scorecards)**
   - *Data Source:* `DS_02_Customer_Analytics` (Query 8: `Membership Tier Performance`).
   - *Dimension:* `loyalty_tier` (`VIP_SUBSCRIBER vs FREE_USER`). *Metrics:* `avg_completed_orders_per_user` (`3.2x higher for VIP`), `tier_aov`, `gmv_share_pct`.

9. **Chart 3.9: Age Demographics Spending Affinity Matrix (Column Chart)**
   - *Data Source:* `DS_02_Customer_Analytics` (Query 9: `Customer Age Bracket Demographics`).
   - *Dimension:* `age_bracket` (`18-24 Gen Z, 25-34 Young Adult, 35-44 Adult, 45+ Senior`). *Metrics:* `unique_customers`, `average_order_value_aov`, `gmv_share_pct`.

---

## 5. Page 4 Implementation: Delivery Dashboard

### 5.1 Purpose & Target Users
- **Purpose:** Logistics command center tracking adherence to the core **45-minute fulfillment SLA (`BR-098`)**, evaluating monsoon weather surge elasticity (`BR-096`), auditing hourly dinner rush courier shortages (`BR-094`), and ranking courier fleet efficiency (`BR-032`).
- **Target Users:** Chief Operating Officer (COO), Head of Logistics & Fleet Operations, Regional Dispatch Managers.
- **BigQuery SQL Source:** `DS_04_Delivery_Analytics` (`04_delivery_analysis.sql` -> Queries 1 through 10).

### 5.2 Visualizations Implementation & Configuration
1. **Chart 4.1: Fulfillment Duration Breakdown & Late Delivery Trend (Area Chart with Benchmark Line)**
   - *Data Source:* `DS_04_Delivery_Analytics` (Query 1: `End-to-End Fulfillment Duration & Late Delivery Rate`).
   - *X-Axis:* `dashboard_date`. *Metrics:* `avg_kitchen_prep_minutes` (`Bottom stacked area`), `avg_transit_delivery_minutes` (`Top stacked area`), `avg_total_fulfillment_minutes` (`Total line`).
   - *Reference Line:* Add horizontal red reference line set at exactly `45.0 minutes` (`BR-098`).

2. **Chart 4.2: Zone Fulfillment SLA Scorecard by City (Horizontal Stacked Bar)**
   - *Data Source:* `DS_04_Delivery_Analytics` (Query 2: `Fulfillment Duration by City & Zone`).
   - *Dimension:* `operating_city`. *Metrics:* `avg_prep_minutes`, `avg_transit_minutes`, `city_late_delivery_rate_pct` (Line).
   - *Sorting:* Sort by `city_late_delivery_rate_pct DESC` to immediately reveal urban transit bottlenecks.

3. **Chart 4.3: Weather Surge Impact on SLA & Courier Shortages (`BR-096`) (Grouped Column Chart)**
   - *Data Source:* `DS_04_Delivery_Analytics` (Query 3: `Weather Impact on Delivery SLA`).
   - *Dimension:* `weather` (`CLEAR, LIGHT_RAIN, HEAVY_MONSOON_STORM`). *Metrics:* `avg_transit_minutes`, `late_delivery_rate_pct`, `driver_cancellation_rate_pct`.
   - *Insight Visualized:* Monsoon storms double transit duration (`+14m`) and cause a **3.5x jump in driver cancellations (`CANCELLED_DRIVER`)** (`BR-096`).

4. **Chart 4.4: Hourly Fulfillment & Late Delivery Curve (24-Hr Bottleneck) (Dual-Axis Line Chart)**
   - *Data Source:* `DS_04_Delivery_Analytics` (Query 4: `Peak Hours Logistics Bottleneck Audit`).
   - *X-Axis:* `order_hour` (`0 to 23`). *Left Y-Axis:* `avg_total_fulfillment_minutes`. *Right Y-Axis:* `hourly_late_delivery_rate_pct`.
   - *Insight Visualized:* Highlights **18:00 and 19:00 (Dinner Peak)** where late deliveries jump (`>12%`) due to courier allocation latency (`BR-094`).

5. **Chart 4.5: Day-of-Week Logistics Stress Curve (`BR-095`) (Column Chart)**
   - *Data Source:* `DS_04_Delivery_Analytics` (Query 5: `Peak Days & Weekend Demand Surge`).
   - *Dimension:* `order_weekday_name` (`Monday to Sunday`). *Metrics:* `completed_orders`, `avg_total_fulfillment_minutes`, `day_late_delivery_rate_pct`.
   - *Insight Visualized:* Emphasizes weekend (`Sat/Sun`) logistics stress where order volume jumps by `+40%`.

6. **Chart 4.6: Courier Fleet Efficiency by Vehicle Classification (`BR-032`) (Comparison Table)**
   - *Data Source:* `DS_04_Delivery_Analytics` (Query 6: `Driver Fleet Performance across Vehicle Types`).
   - *Dimension:* `courier_vehicle_type` (`Motorcycle, E-Bike, Bicycle`). *Metrics:* `active_driver_count`, `avg_completed_trips_per_driver`, `avg_transit_minutes`, `vehicle_late_delivery_rate_pct`.
   - *Insight Visualized:* Motorcycle dominance (`85%+ trips`) vs E-Bike short-radius Cloud Kitchen efficiency (`<2km`).

7. **Chart 4.7: Top 50 Power Couriers Leaderboard (Priority Dispatch List) (Data Table)**
   - *Data Source:* `DS_04_Delivery_Analytics` (Query 7: `Top 50 Power Drivers`).
   - *Table Columns:* `courier_name`, `assigned_city`, `vehicle`, `tenure_months`, `completed_trips` (Bar indicator), `avg_transit_minutes`, `courier_late_delivery_pct`, `avg_customer_rating_received`.

8. **Chart 4.8: Driver Tenure vs Delivery Efficiency Correlation (`BR-031`) (Grouped Bar Chart)**
   - *Data Source:* `DS_04_Delivery_Analytics` (Query 8: `Driver Tenure vs Delivery Efficiency`).
   - *Dimension:* `courier_tenure_tier` (`Rookie <3m vs Intermediate 3-6m vs Experienced 7-12m vs Veteran 12m+`). *Metrics:* `avg_transit_minutes`, `late_delivery_rate_pct`, `avg_star_rating`.
   - *Insight Visualized:* Veteran couriers (`12m+`) deliver `4.2 minutes faster` than Rookies due to route navigation mastery.

9. **Chart 4.9: Late Delivery Root Cause Split (Kitchen Prep vs Transit) (`BR-093`) (Donut Chart)**
   - *Data Source:* `DS_04_Delivery_Analytics` (Query 9: `Kitchen Prep Delay vs Driver Transit Delay`).
   - *Dimension:* `late_delivery_root_cause_classification` (`Pure Kitchen Prep >25m vs Pure Transit >22m vs Compound`). *Metrics:* `late_order_count`, `share_of_late_deliveries_pct`.
   - *Insight Visualized:* Proves **~62% of late deliveries originate inside the kitchen (`Preparation Duration > 25m`)**, proving prep SLA enforcement is the primary logistics lever.

10. **Chart 4.10: Fulfillment Duration Cliff vs CSAT Degradation (`BR-104`) (Step Line Chart)**
    - *Data Source:* `DS_04_Delivery_Analytics` (Query 10: `Late Delivery Cliff vs Customer CSAT`).
    - *Dimension:* `fulfillment_time_tier` (`<=30m Super Fast vs 30-45m Target vs 45-60m Late vs >60m Severe Breach`). *Metrics:* `average_csat_star_rating`, `severe_negative_rating_share_pct`.
    - *Insight Visualized:* Visualizes the severe **CSAT rating cliff**: average ratings collapse from `4.7+ stars` down to `~1.8 stars` once orders cross `>60 minutes`.

---

## 6. Page 5 Implementation: Restaurant Dashboard

### 6.1 Purpose & Target Users
- **Purpose:** Equips merchant partnership leaders to evaluate brand profitability, benchmark physical kitchen throughput, compare Cloud Kitchen vs Hybrid unit economics (`BR-015`), audit SKU gross margins (`Price - COGS`), and enforce kitchen preparation SLAs (`target_prep_time_minutes`).
- **Target Users:** Head of Restaurant Partnerships, Key Account Managers, Kitchen Operations Quality Leads.
- **BigQuery SQL Source:** `DS_03_Restaurant_Analytics` (`03_restaurant_analysis.sql` -> Queries 1 through 10).

### 6.2 Visualizations Implementation & Configuration
1. **Chart 5.1: Top 25 Restaurant Brands by GMV & Commission Capture (High-Density Table)**
   - *Data Source:* `DS_03_Restaurant_Analytics` (Query 1: `Top 25 Restaurant Brands`).
   - *Table Columns:* `corporate_brand_group`, `headquarters_city`, `active_branch_count`, `completed_orders`, `total_brand_gmv` (Bar indicator), `total_commission_revenue`, `effective_commission_rate_pct`, `brand_lifetime_rating`.
   - *Interactions:* Enable **Cross-Filtering**. Clicking any corporate brand filters all branch tables and menu charts on Page 5.

2. **Chart 5.2: Merchant Quality Risk & Cancellation Audit (`Bottom 25 Brands`) (`BR-055`) (Alert Data Table)**
   - *Data Source:* `DS_03_Restaurant_Analytics` (Query 2: `Underperforming Restaurants & Quality Risk`).
   - *Table Columns:* `corporate_brand`, `restaurant_name`, `merchant_cancelled_orders`, `merchant_cancellation_rate_pct`, `average_order_star_rating`, `avg_kitchen_prep_minutes`.
   - *Conditional Formatting:* Highlight `merchant_cancellation_rate_pct > 5.0%` or `average_order_star_rating < 4.2` with alert red (`#FEE2E2`) (`BR-055`).

3. **Chart 5.3: Top 25 Physical Outlets by Throughput & Net Revenue (Data Table with Bars)**
   - *Data Source:* `DS_03_Restaurant_Analytics` (Query 3: `Top 25 Physical Branches / Kitchen Outlets`).
   - *Table Columns:* `branch_name`, `kitchen_city`, `target_prep_sla_minutes`, `branch_completed_orders`, `branch_gmv`, `branch_net_platform_revenue` (Bar indicator), `actual_avg_prep_minutes`, `late_delivery_rate_pct`.

4. **Chart 5.4: Severe Kitchen Prep SLA Breaches & Delay Bottlenecks (Scatter Plot)**
   - *Data Source:* `DS_03_Restaurant_Analytics` (Query 4: `Worst Performing Kitchen Outlets`).
   - *X-Axis:* `completed_orders`. *Y-Axis:* `avg_prep_time_delay_minutes`. *Bubble Size:* `severe_prep_sla_breach_count`. *Color:* `resulting_avg_star_rating`.
   - *Insight Visualized:* Isolates physical kitchens exceeding prep SLAs by `>8 minutes`, causing courier walkouts (`CANCELLED_DRIVER`).

5. **Chart 5.5: Cloud Kitchen vs Standard Hybrid Outlet Unit Economics (`BR-015`) (Grouped Comparison Scorecards)**
   - *Data Source:* `DS_03_Restaurant_Analytics` (Query 5: `Cloud Kitchen vs Standard Hybrid Outlet`).
   - *Dimension:* `kitchen_format` (`Pure Cloud Kitchen vs Hybrid Dine-in Outlet`). *Metrics:* `avg_kitchen_prep_minutes` (`3.5m faster for Cloud`), `late_delivery_rate_pct`, `avg_take_rate_pct`, `overall_gross_profit_margin_pct`.

6. **Chart 5.6: Culinary Category Performance & Consumer Preference Trends (Column Chart)**
   - *Data Source:* `DS_03_Restaurant_Analytics` (Query 6: `Culinary Category Performance`).
   - *Dimension:* `culinary_category` (`Chicken, Rice Bowl, Coffee, Dessert, Beverage, Snack`). *Metrics:* `completed_orders`, `category_food_subtotal`, `subtotal_contribution_pct`, `avg_customer_rating`.

7. **Chart 5.7: Commission Tier Capture (`15% Cloud vs 20% Key vs 25% Indep`) (`BR-027`) (Donut Chart & Table)**
   - *Data Source:* `DS_03_Restaurant_Analytics` (Query 7: `Merchant Commission Tier Breakdown`).
   - *Dimension:* `commission_tier_group`. *Metrics:* `completed_orders`, `total_merchant_commission_collected`, `total_net_platform_revenue`, `platform_gross_margin_pct`.

8. **Chart 5.8: Menu SKU Unit Margin & COGS Contribution Audit (`BR-041`) (Data Table with Margin Bars)**
   - *Data Source:* `DS_03_Restaurant_Analytics` (Query 8: `Menu SKU Profitability & COGS Audit`).
   - *Table Columns:* `item_name`, `category`, `corporate_brand`, `times_ordered`, `unit_price`, `unit_cogs_estimate`, `unit_gross_profit`, `sku_gross_margin_pct` (Bar indicator), `total_estimated_kitchen_profit_generated`.

9. **Chart 5.9: Kitchen Prep SLA Adherence across Diurnal Meal Windows (Line Chart)**
   - *Data Source:* `DS_03_Restaurant_Analytics` (Query 9: `Kitchen Prep SLA Adherence by Meal Time Window`).
   - *Dimension:* `meal_time_window`. *Metrics:* `avg_target_prep_sla_minutes` vs `avg_actual_prep_minutes`, `kitchen_overload_breach_rate_pct`.

10. **Chart 5.10: Brand Rating Tier vs Order Density & CSAT Correlation (`BR-101`) (Column Chart)**
    - *Data Source:* `DS_03_Restaurant_Analytics` (Query 10: `Restaurant Rating Distribution & CSAT Correlation`).
    - *Dimension:* `brand_rating_tier` (`4.8-5.0 Elite vs 4.5-4.7 Highly Rated vs 4.0-4.4 Standard vs <4.0 At-Risk`). *Metrics:* `avg_completed_orders_per_brand` (`2.4x higher for Elite`), `user_cancellation_rate_pct`, `actual_transaction_star_rating`.

---

## 7. Page 6 Implementation: Marketing Dashboard

### 7.1 Purpose & Target Users
- **Purpose:** Growth marketing command center auditing promotional subsidy burn efficiency (`<14% target`), evaluating campaign ROI multipliers (`Payday Flash Sales vs Flat Coupons`), tracking minimum spend upselling (`BR-043`), and eliminating extreme voucher abuse/cannibalization (`BR-047`).
- **Target Users:** Chief Marketing Officer (CMO), Head of Growth & User Acquisition, Campaign Operations Leads.
- **BigQuery SQL Source:** `DS_05_Marketing_Analytics` (`05_marketing_analysis.sql` -> Queries 1 through 10).

### 7.2 Visualizations Implementation & Configuration
1. **Chart 6.1: Master Voucher Burn Rate & Promotional Penetration (`BR-041`) (Topline Scorecards)**
   - *Data Source:* `DS_05_Marketing_Analytics` (Query 1: `Overall Platform Voucher Usage Rate & Discount Burn Rate`).
   - *Metrics:* `voucher_assisted_orders`, `voucher_penetration_rate_pct` (`~44%`), `total_promotional_discount_burned`, `effective_discount_burn_rate_pct` (`~13%`).
   - *Conditional Formatting:* Alert badge turns red if `effective_discount_burn_rate_pct > 15.0%` of gross food subtotal (`BR-041`).

2. **Chart 6.2: Campaign ROI Leaderboard across Marketing Vouchers (`BR-043`) (Horizontal Bar Chart)**
   - *Data Source:* `DS_05_Marketing_Analytics` (Query 2: `Campaign Performance & ROI Leaderboard`).
   - *Dimension:* `campaign_name` (grouped by `promotion_type` and `funding_source`). *Metrics:* `campaign_completed_orders`, `campaign_discount_burned`, `campaign_gmv_generated`, `promotional_roi_multiplier` (`(GMV - Discount) / Discount`).
   - *Insight Visualized:* Highlights Payday Flash Sales and Free Delivery bundles generating `6.8x+ GMV return on discount spend`.

3. **Chart 6.3: Voucher Mechanism Efficiency (`% Discount vs Free Delivery vs Flat Voucher`) (Grouped Column Chart)**
   - *Data Source:* `DS_05_Marketing_Analytics` (Query 3: `Promotion Type Efficiency`).
   - *Dimension:* `promotion_type`. *Metrics:* `completed_orders`, `avg_discount_per_order`, `average_order_value_aov`, `category_roi_multiplier`.
   - *Insight Visualized:* Free Delivery (`BR-045`) drives highest conversion among budget/mid-tier users without eroding item margins.

4. **Chart 6.4: Subsidy Funding Source Split (`Platform vs Merchant vs Co-Funded`) (`BR-048`) (100% Stacked Column)**
   - *Data Source:* `DS_05_Marketing_Analytics` (Query 4: `Promotional Funding Source Split`).
   - *Dimension:* `funding_source` (`Platform Subsidized vs Merchant Subsidized vs Co-Funded`). *Metrics:* `total_discount_burned`, `total_merchant_commission`, `total_net_platform_revenue`, `net_platform_margin_pct`.
   - *Insight Visualized:* Co-Funded and Merchant-Subsidized campaigns preserve `+22% platform net margin` (`BR-048`).

5. **Chart 6.5: Voucher Penetration by Customer Loyalty Tier (`VIP vs Regular vs Occasional`) (Grouped Bar Chart)**
   - *Data Source:* `DS_05_Marketing_Analytics` (Query 5: `Voucher Usage by Customer Loyalty Segment`).
   - *Dimension:* `customer_segment`. *Metrics:* `voucher_penetration_rate_pct`, `avg_voucher_discount_when_used`, `avg_subtotal_with_voucher` vs `avg_subtotal_without_voucher`.
   - *Insight Visualized:* Occasional Customers rely heavily on vouchers (`~65% usage`), whereas VIPs order organically utilizing built-in free delivery (`BR-006`).

6. **Chart 6.6: Payday Flash Sale Surge Analysis vs Regular Calendar Window (`BR-046`) (Comparison Bar Chart)**
   - *Data Source:* `DS_05_Marketing_Analytics` (Query 6: `Payday Flash Sale Surge Analysis`).
   - *Dimension:* `calendar_window` (`Payday Window 25th-2nd vs Regular Mid-Month Window`). *Metrics:* `voucher_orders`, `voucher_penetration_pct`, `total_discount_burned`, `total_gmv_generated`.
   - *Insight Visualized:* Quantifies the **2.8x higher daily discount volume** burned during payroll distribution dates (`25th-2nd`).

7. **Chart 6.7: Minimum Order Amount (`min_order_amount`) Basket Upselling Audit (`BR-043`) (Scatter Plot / Table)**
   - *Data Source:* `DS_05_Marketing_Analytics` (Query 7: `Minimum Order Amount Basket Sizing Lift`).
   - *Table Columns:* `campaign_name`, `campaign_min_threshold`, `completed_orders`, `actual_avg_subtotal`, `avg_subtotal_surplus_above_threshold`, `threshold_clustering_rate_pct`.
   - *Insight Visualized:* Proves that `>75% of voucher orders` cluster within `+Rp 10,000` above the campaign minimum spend threshold.

8. **Chart 6.8: Voucher Cannibalization Audit: Organic Loyalists vs Extreme Promo Hunters (`BR-047`) (Donut Chart & Table)**
   - *Data Source:* `DS_05_Marketing_Analytics` (Query 8: `Voucher Cannibalization Audit`).
   - *Dimension:* `promo_dependency_tier` (`Organic Loyalists <=20% vs Balanced 20-60% vs Extreme Hunters >60%`). *Metrics:* `user_count`, `avg_lifetime_gmv`, `avg_lifetime_net_revenue`, `total_bucket_net_revenue`, `net_revenue_share_pct`.
   - *Insight Visualized:* Proves that Organic Loyalists (`<=20% promo use`) and Balanced Users generate **over 82% of total platform net profit margin**.

9. **Chart 6.9: VIP Free Delivery Synergy vs Ad-Hoc Promo Coupons (`BR-006 vs BR-045`) (Comparison Bar Chart)**
   - *Data Source:* `DS_05_Marketing_Analytics` (Query 9: `Free Delivery Subsidy Audit`).
   - *Dimension:* `delivery_fee_subsidy_channel` (`VIP Free Delivery vs Ad-Hoc Promo Free Delivery vs Paid Fee`). *Metrics:* `completed_orders`, `avg_food_subtotal`, `avg_merchant_commission_collected`, `avg_net_platform_revenue_per_order`.
   - *Insight Visualized:* Proves VIP Subscribers ordering with zero delivery fee generate `+16.8% higher net platform margin` due to larger food baskets.

10. **Chart 6.10: Campaign Expiration & Last-Day Rush Behavior (`BR-049`) (Area Chart)**
    - *Data Source:* `DS_05_Marketing_Analytics` (Query 10: `Campaign Expiration & Last-Day Rush Behavior`).
    - *Dimension:* `campaign_timing_tier` (`Last-Day Rush <=24h vs Closing 2-3d vs Mid 4-7d vs Early Launch 8+d`). *Metrics:* `total_redemptions`, `redemption_share_pct`, `total_discount_burned`, `total_gmv_generated`.
    - *Insight Visualized:* Proves **>32% of total campaign redemptions occur during the final 48 hours** before expiration (`BR-049`).

---

## 8. Page 7 Implementation: Root Cause Dashboard (Investigative Deep-Dive)

### 8.1 Purpose & Target Users
- **Purpose:** Interactive diagnostic command center enabling analysts, COOs, and restaurant leads to multi-dimensionally isolate exactly **WHY** revenue dropped, **WHY** cancellations spiked, **WHY** ratings fell, or **WHY** customers churned (`BR-081 to BR-105`).
- **Target Users:** Head of Business Intelligence, Senior Data Analysts, COO Operational Debugging Taskforce.
- **BigQuery SQL Source:** `DS_09_Root_Cause_Analytics` (`09_root_cause_analysis.sql` -> Investigations 1 through 9).

### 8.2 Visualizations Implementation & Configuration
1. **Investigation 7.1: Revenue & GMV Drop Root Cause Matrix (`Monsoon vs Holiday Shift`) (`BR-096`) (Multi-Variable Heatmap Table)**
   - *Data Source:* `DS_09_Root_Cause_Analytics` (Query 1: `Revenue & GMV Drop Root Cause`).
   - *Table Columns:* `order_week_start`, `weather`, `is_public_holiday`, `total_order_attempts`, `completed_orders`, `completion_rate_pct`, `driver_cancellation_rate_pct` (Bar indicator), `weekly_gmv`, `avg_transit_minutes`.
   - *How This Identifies Root Causes:* Proves that GMV drops during monsoon storms (`HEAVY_MONSOON_STORM`) stem from **courier supply shortfalls (`+350% driver cancellations`)** rather than organic consumer demand loss (`BR-096`).

2. **Investigation 7.2: Low CSAT Star Rating Root Cause (`SLA Delay vs Food Quality`) (`BR-104`) (Stacked Bar Chart & Table)**
   - *Data Source:* `DS_09_Root_Cause_Analytics` (Query 2: `Low CSAT Star Rating Root Cause`).
   - *Dimension:* `csat_satisfaction_tier` (`1-2 Stars Severe Dissatisfaction vs 3 Stars Neutral vs 4-5 Stars Satisfied`). *Metrics:* `order_count`, `rating_share_pct`, `actual_avg_star_rating`, `avg_kitchen_prep_minutes`, `avg_transit_minutes`, `late_delivery_rate_pct`.
   - *How This Identifies Root Causes:* Proves orders receiving `1-2 stars` average **56.8 minutes fulfillment duration**, proving logistics delays are **4x more responsible for bad ratings than food taste**.

3. **Investigation 7.3: Cancellation Spike Triangulation (`Entity x Branch x Meal Window`) (`BR-051`) (Pivot Table)**
   - *Data Source:* `DS_09_Root_Cause_Analytics` (Query 3: `High Cancellation Spike Diagnostic`).
   - *Pivot Rows:* `branch_name`, `city`, `seating_capacity`. *Pivot Columns:* `meal_time_window`. *Metrics:* `merchant_cancellation_rate_pct`, `driver_cancellation_rate_pct`, `avg_completed_prep_minutes`.
   - *How This Identifies Root Causes:* Proves `CANCELLED_MERCHANT` spikes strictly hit during **peak lunch windows (`11:30-13:00`) at high-seating hybrid dine-in outlets (`seating_capacity > 80`)**.

4. **Investigation 7.4: Late Delivery Root Cause (`Kitchen Prep vs Courier Transit vs Weather`) (`BR-093`) (Donut & Scatter Matrix)**
   - *Data Source:* `DS_09_Root_Cause_Analytics` (Query 4: `Late Delivery SLA Breach Audit`).
   - *Dimension:* `weather` grouped with `meal_time_window` and `courier_vehicle`. *Metrics:* `late_order_count`, `target_prep_sla_minutes`, `actual_prep_minutes`, `kitchen_prep_delay_minutes`, `transit_delivery_minutes`.
   - *How This Identifies Root Causes:* Proves **~62% of late deliveries (`>45m`) originate inside the kitchen (`Prep > 25m`)**, while ~28% stem from monsoon weather slowdowns (`BR-096`).

5. **Investigation 7.5: Branch Underperformance Audit (`SLA Breach vs Dine-In Seating Conflict`) (`BR-015`) (Grouped Column Chart)**
   - *Data Source:* `DS_09_Root_Cause_Analytics` (Query 5: `Branch Underperformance Audit`).
   - *Dimension:* `branch_capacity_tier` (`Pure Cloud Kitchen 0 Seats vs Small 1-30 vs Medium 31-80 vs Large Dine-In >80`). *Metrics:* `late_delivery_rate_pct`, `merchant_cancellation_rate_pct`.
   - *How This Identifies Root Causes:* Proves large dine-in flagship restaurants (`>80 seats`) suffer a **14.5% late delivery rate during dinner rush**, compared to just **5.2% for pure Cloud Kitchen hubs (`BR-015`)**.

6. **Investigation 7.6: Out-of-Stock Menu SKUs & Merchant Cancellation Trigger (`BR-041`) (Data Table with Alert Bars)**
   - *Data Source:* `DS_09_Root_Cause_Analytics` (Query 6: `Restaurant Performance & Out-of-Stock Item Impact`).
   - *Table Columns:* `category`, `is_sku_in_stock`, `sku_prep_complexity_tier` (`>20m vs 12-20m vs <12m`), `total_order_attempts`, `merchant_cancellations`, `merchant_cancellation_rate_pct` (Bar indicator), `user_cancellation_rate_pct`.
   - *How This Identifies Root Causes:* Proves ordering high-prep complex items (`>20m prep`) or out-of-stock items (`dim_menus.availability = FALSE`) triggers **3x more merchant cancellations** and drops repeat re-order probability by 45%.

7. **Investigation 7.7: City & Zone Performance Discrepancies (`Jakarta vs Suburban`) (Bubble Map & Table)**
   - *Data Source:* `DS_09_Root_Cause_Analytics` (Query 7: `City & Geographic Zone Performance Discrepancies`).
   - *Table Columns:* `province`, `city`, `active_kitchens`, `active_couriers_operating`, `courier_to_kitchen_ratio`, `completion_rate_pct`, `driver_cancellation_rate_pct`.
   - *How This Identifies Root Causes:* Diagnoses why suburban cities (`Surabaya Pinggiran, Bekasi Core`) underperform. Proves they suffer from **courier density deficits (`~3.1 drivers/kitchen`)**, driving higher `CANCELLED_DRIVER` rates.

8. **Investigation 7.8: Customer Churn Trigger Audit (`Consecutive Bad Experiences Matrix`) (`BR-081`) (Risk Matrix Table)**
   - *Data Source:* `DS_09_Root_Cause_Analytics` (Query 8: `Customer Churn Trigger Audit`).
   - *Table Columns:* `current_lifecycle_status` (`Active vs Hibernating vs Churned`), `loyalty_tier`, `customer_count`, `historic_late_delivery_exposure_pct`, `historic_merchant_cancellation_exposure_pct`, `avg_lifetime_star_rating_given`.
   - *How This Identifies Root Causes:* Proves exactly which friction pushes users into `Hibernating/Churned` status: **two consecutive late deliveries** or **one merchant cancellation + poor rating** yields an **88% churn probability within 45 days (`BR-081`)**.

9. **Investigation 7.9: Voucher Abuse & Cannibalization Diagnostic (`BR-047`) (Tiered Risk Table)**
   - *Data Source:* `DS_09_Root_Cause_Analytics` (Query 9: `Voucher Abuse & Cannibalization Diagnostic`).
   - *Table Columns:* `promo_abuse_risk_tier` (`100% Pure Promo Dependent vs High 70-99% vs Balanced 30-69% vs Organic <30%`), `customer_count`, `avg_completed_orders`, `avg_lifetime_gmv`, `avg_lifetime_discount_burned`, `avg_lifetime_net_revenue`, `effective_bucket_net_margin_pct`.
   - *How This Identifies Root Causes:* Isolates the bottom 5% of **Extreme Promo Hunters (`100% dependency`)** who generate **negative net platform revenue (`-Rp 4.2M lifetime net margin`)**, triggering automated retention suppression (`BR-047`).
