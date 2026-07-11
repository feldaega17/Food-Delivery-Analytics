# Enterprise Business Intelligence Dashboard Specification Document
**Project:** Food Delivery Business Analytics Platform (Hangry / GrabFood / GoFood Simulation)  
**Document Reference:** `docs/dashboard_specification.md`  
**Target Platform:** Google Looker Studio (formerly Google Data Studio)  
**Backend Data Warehouse:** Google BigQuery (`food_delivery_analytics` dataset & `sql/analytics/*.sql` queries)  
**Author:** Senior Business Intelligence Lead & Data Architecture Team  

---

## Executive Summary & Design Vision

This specification document outlines the complete visual architecture, data mapping, user experience (UX) blueprints, and analytical behavior for the **Food Delivery Enterprise Business Intelligence Dashboard**. Designed for daily operational control and C-suite strategic decision-making, the dashboard transforms over **500,000+ enterprise transaction records** across **8 dimension tables** and **9 analytical data marts** into an intuitive, high-density, multi-page visual ecosystem.

### Key BI Design Principles Enforced:
1. **Multi-Persona Executive Utility:** The dashboard caters directly to the unique visual and operational needs of the **CEO, COO, CFO, VP of Marketing, Head of Operations, Head of Restaurant Partnerships, and BI Analysts**.
2. **Progressive Disclosure & Visual Hierarchy (F-Pattern Scanning):** Every page is structured so that macro summary scorecards (`Topline KPIs`) sit at the highest eye-level (top row), chronological time-series trends occupy the middle tier, and granular entity leaderboards/drill-downs (`Branches, Drivers, Menus`) sit at the bottom.
3. **1-to-1 SQL Query Traceability:** Every visualization, scorecard, map, and table in Looker Studio maps directly to an exact, pre-compiled BigQuery Standard SQL query inside our `sql/analytics/` package, ensuring zero ad-hoc query timeout risks and sub-second rendering performance.

---

## 1. Target Audience & Multi-Persona Support Matrix

| Persona / Stakeholder | Primary Dashboard Pages | Daily Operational & Strategic Objectives | Critical Decision Levers Enabled |
| :--- | :--- | :--- | :--- |
| **Chief Executive Officer (CEO)** | **Page 1 (Executive Overview)**<br>**Page 2 (Sales Performance)** | Monitor macro growth, topline GMV velocity, market share expansion, unit profitability, and customer lifetime value across geographic markets. | Budget allocation, geographic market expansion, strategic corporate brand partnerships (`Key Account signings`). |
| **Chief Operating Officer (COO)** | **Page 4 (Delivery Performance)**<br>**Page 7 (Root Cause Analysis)** | Oversee end-to-end logistics fulfillment durations (`<45m SLA`), courier fleet utilization, weather surge resilience (`Monsoon readiness`), and cancellation elimination (`<5%`). | Driver fleet allocation, courier incentive pay, kitchen preparation SLA targets, real-time dispatch zoning. |
| **Chief Financial Officer (CFO)** | **Page 1 (Executive Overview)**<br>**Page 2 (Sales Performance)**<br>**Page 6 (Marketing Performance)** | Audit Net Platform Revenue (`18-21% take rate`), PB1 tax compliance (`11%`), promotional discount burn efficiency (`<14% of subtotal`), and unit margin expansion across basket tiers. | Commission tier adjustments (`15-25%`), Small Order Surcharge (`SOS Rp 4,000`) thresholds, subsidy co-funding agreements (`BR-048`). |
| **Head of Marketing** | **Page 6 (Marketing Performance)**<br>**Page 3 (Customer Analytics)** | Maximize promotional campaign ROI (`Payday Flash Sales`), track voucher adoption rates (`~44% penetration`), monitor Customer Acquisition Velocity (`MAU growth`), and drive RFM migration (`At-Risk -> Loyalists`). | Campaign discount caps (`max_discount_amount`), minimum spend thresholds (`min_order_amount`), VIP subscription upselling (`BR-005`). |
| **Head of Operations & Logistics** | **Page 4 (Delivery Performance)**<br>**Page 7 (Root Cause Analysis)** | Eliminate late deliveries (`>45m`), manage dinner rush hourly bottlenecks (`18:00-20:00`), balance driver-to-kitchen ratios across cities, and reduce `CANCELLED_DRIVER` friction. | Zone-level courier bonuses, rain gear/driver safety protocols, hourly driver scheduling during Ramadan Iftar (`BR-071`). |
| **Restaurant Partnerships Lead** | **Page 5 (Restaurant Performance)**<br>**Page 7 (Root Cause Analysis)** | Track Key Account vs Cloud Kitchen throughput, identify underperforming kitchens (`<4.2 stars or high merchant cancellations`), audit SKU unit margins (`Price - COGS`), and resolve kitchen prep delays (`>25m`). | Merchant quality onboarding, kitchen capacity expansion (`seating vs delivery rules`), menu item availability compliance (`BR-041`). |
| **Business Intelligence Team** | **All Pages (Pages 1 to 7)** | Maintain data warehouse integrity, monitor ETL ingestion freshness, investigate anomaly triggers (`e.g., sudden CSAT cliffs or cancellation surges`), and support executive ad-hoc data requests. | SQL query optimization, Looker Studio caching (`Materialized View refreshes`), data governance and validation audits (`sp_validate_row_counts`). |

---

## 2. Page 1 Specification: Executive Overview

### 2.1 Purpose & Analytical Scope
The **Executive Overview** serves as the primary "home screen" for C-suite leadership. It consolidates the company's lifetime, annual, and daily health metrics onto a single screen, highlighting growth momentum, unit economic capture, fulfillment reliability, and customer retention without requiring deep navigation.

### 2.2 Wireframe Layout & Visual Blueprint
```
+-----------------------------------------------------------------------------------------------------------------------------+
| [LOGO: Food Delivery BI] | GLOBAL FILTERS: [Date Range: MTD v] [City: All v] [Province: All v] [Membership: All v] | [RESET] |
+-----------------------------------------------------------------------------------------------------------------------------+
| ROW 1: MASTER EXECUTIVE SCORECARD CARDS (12 TOPLINE KPI CARDS WITH Sparkline Trends & MoM Growth Badges)                      |
| +----------------+ +----------------+ +----------------+ +----------------+ +----------------+ +----------------+          |
| | Gross GMV      | | Net Revenue    | | Total Orders   | | Active Users   | | Active Brands  | | Active Outlets |          |
| | Rp 37.47 B     | | Rp 6.82 B      | | 500,000        | | 50,000         | | 120            | | 350            |          |
| | [▲ +14.2% MoM] | | [▲ +18.5% MoM] | | [▲ +11.8% MoM] | | [▲ +9.4% MoM]  | | [▲ +4.2% MoM]  | | [▲ +2.8% MoM]  |          |
| +----------------+ +----------------+ +----------------+ +----------------+ +----------------+ +----------------+          |
| +----------------+ +----------------+ +----------------+ +----------------+ +----------------+ +----------------+          |
| | Average Order  | | Completion Rate| | Cancellation   | | Avg Delivery   | | Avg Star CSAT  | | Repeat User    |          |
| | Value (AOV)    | | (SLA Target)   | | Rate (Friction)| | Duration (SLA) | | Rating (SLA)   | | Rate (Loyalty) |          |
| | Rp 81,450      | | 93.8% [TARGET] | | 6.2% [ALERT]   | | 31.4m [TARGET] | | 4.58 ★ [TARGET]| | 81.2%          |          |
| | [▲ +2.1% MoM]  | | [▲ +1.5% MoM]  | | [▼ -1.2% MoM]  | | [▼ -1.8m MoM]  | | [▲ +0.12 ★]    | | [▲ +3.4% MoM]  |          |
| +----------------+ +----------------+ +----------------+ +----------------+ +----------------+ +----------------+          |
+-----------------------------------------------------------------------------------------------------------------------------+
| ROW 2: MACRO CHRONOLOGICAL TIME-SERIES TRENDS (Split 60% / 40%)                                                             |
| +----------------------------------------------------------------------+ +--------------------------------------------------+ |
| | Chart 1.1: Daily & Monthly GMV vs Net Revenue Trajectory (Area Chart)| | Chart 1.2: Order Volume Funnel by Status         | |
| | [ Shows clear weekend surges, Payday spikes, and steady revenue gap ] | | [ 100% Stacked Bar: Completed vs Cancelled ]     | |
| |                                                                      | | COMPLETED (93.8%) [====================]         | |
| |  Rp GMV    /\/\   /\/\   /\/\   /\/\   /\/\  (Payday Peak)           | | CANCELLED_USER    [==]                           | |
| |  Net Rev  /____\_/____\_/____\_/____\_/____\                         | | CANCELLED_MERCHANT[=]                            | |
| |  ------------------------------------------------------------------- | | CANCELLED_DRIVER  [=]                            | |
| +----------------------------------------------------------------------+ +--------------------------------------------------+ |
+-----------------------------------------------------------------------------------------------------------------------------+
| ROW 3: GEOGRAPHIC & COHORT DISTRIBUTION (Split 50% / 50%)                                                                   |
| +----------------------------------------------------------------------+ +--------------------------------------------------+ |
| | Chart 1.3: Geographic Zone Scorecard (Interactive Geo-Map & Table)   | | Chart 1.4: Customer Cohort Contribution by Tier | |
| | Province          | City          | Outlets | GMV (Rp) | AOV (Rp)    | | [ Donut Chart: GMV Share by Membership Type ]    | |
| | ------------------+---------------+---------+----------+-------------| |                                                  | |
| | DKI Jakarta       | Jakarta Core  | 142     | 18.2 B   | 88,400      | |         /===========\   VIP Subscribers (46.4%)    | |
| | Jawa Timur        | Surabaya Core | 88      | 9.4 B    | 76,200      | |        |   DONUT     |  Regular Active  (38.2%)    | |
| | Jawa Barat        | Bandung Core  | 54      | 5.1 B    | 72,100      | |         \===========/   Occasional Users (15.4%)   | |
| +----------------------------------------------------------------------+ +--------------------------------------------------+ |
+-----------------------------------------------------------------------------------------------------------------------------+
```

### 2.3 Key KPI Cards Specification & SQL Mapping

| KPI Card Title | Looker Studio Visualization Type | Exact Metric Definition & Formula | Data Format & Styling | Primary SQL Source Mapping |
| :--- | :--- | :--- | :--- | :--- |
| **Gross GMV** | Scorecard with Sparkline & MoM Badge | `SUM(final_amount)` where `order_status = 'COMPLETED'` | Currency (`Rp Billions/Millions`), Bold Accent Blue (`#1E3A8A`) | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Net Platform Revenue** | Scorecard with Sparkline & MoM Badge | `SUM(net_platform_revenue)` where `order_status = 'COMPLETED'` | Currency (`Rp Billions/Millions`), Emerald Green (`#059669`) | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Total Orders Placed** | Scorecard with Sparkline & MoM Badge | `COUNT(order_id)` across all order states | Integer (`Formatted with commas: 500,000`), Slate Neutral (`#334155`) | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Active Customers** | Scorecard with Sparkline & MoM Badge | `COUNT(DISTINCT customer_id)` across completed orders | Integer (`50,000`), Slate Neutral (`#334155`) | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Active Brands** | Scorecard | `COUNT(DISTINCT restaurant_id)` across completed orders | Integer (`120`), Slate Neutral (`#334155`) | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Active Outlets** | Scorecard | `COUNT(DISTINCT branch_id)` across completed orders | Integer (`350`), Slate Neutral (`#334155`) | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Average Order Value (AOV)** | Scorecard with Sparkline & MoM Badge | `SUM(final_amount) / COUNTIF(order_status = 'COMPLETED')` | Currency (`Rp 81,450`), Accent Blue (`#1E3A8A`) | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Completion Rate** | Scorecard with Status Indicator | `COUNTIF(order_status = 'COMPLETED') / COUNT(order_id) * 100` | Percentage (`93.8%`), Green Badge if `>92%`, Red if `<88%` | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Cancellation Rate** | Scorecard with Status Indicator | `COUNTIF(order_status != 'COMPLETED') / COUNT(order_id) * 100` | Percentage (`6.2%`), Red Badge if `>8%`, Green if `<6%` | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Average Delivery Time** | Scorecard with Status Indicator | `AVG(total_fulfillment_duration_minutes)` on completed orders | Decimal (`31.4m`), Green Badge if `<35m`, Red if `>45m` (`BR-098`) | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Average Star Rating** | Scorecard with Star Icon | `AVG(customer_rating)` across completed orders | Decimal (`4.58 ★`), Amber Gold (`#D97706`), Red if `<4.2` | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Repeat Customer Rate** | Scorecard with Sparkline | `COUNTIF(completed_orders > 1) / COUNT(customer_id) * 100` | Percentage (`81.2%`), Emerald Green (`#059669`) | `sql/analytics/02_customer_analysis.sql` -> Query 1 & Query 2 |
| **Monthly GMV Growth** | Scorecard Badge | `(GMV - LAG(GMV)) / LAG(GMV) * 100` across monthly intervals | Percentage (`▲ +14.2% MoM`), Green Arrow (`#059669`) | `sql/analytics/01_sales_analysis.sql` -> Query 1 |

### 2.4 Recommended Charts & SQL Mapping
- **Chart 1.1: Topline GMV & Net Revenue Trajectory (Combo Area/Line Chart):**  
  *X-Axis:* `dashboard_date` (Chronological Daily/Monthly view). *Y-Axis 1 (Left Area):* `daily_gross_merchandise_value_gmv`. *Y-Axis 2 (Right Line):* `daily_net_platform_revenue`.  
  *SQL Mapping:* `sql/analytics/08_executive_dashboard.sql` -> Executive Query 2 (`Daily & Monthly Executive Trend Mart`).
- **Chart 1.2: Order Status Breakdown Funnel (100% Stacked Bar Chart):**  
  *Dimension:* `order_status` (`COMPLETED, CANCELLED_USER, CANCELLED_MERCHANT, CANCELLED_DRIVER, CANCELLED_PAYMENT_FAILED`). *Metric:* `COUNT(order_id)` and `% of Total`.  
  *SQL Mapping:* `sql/analytics/07_operational_analysis.sql` -> Query 1 (`Master Cancellation Breakdown`).
- **Chart 1.3: Geographic Zone Scorecard (Interactive Map & Data Table):**  
  *Geo-Dimension:* `operating_city` / `operating_province`. *Metrics:* `active_kitchen_branches`, `total_zone_gmv`, `zone_average_order_value_aov`, `zone_completion_rate_pct`.  
  *SQL Mapping:* `sql/analytics/08_executive_dashboard.sql` -> Executive Query 3 (`Regional & Urban Zone Scorecard`).
- **Chart 1.4: Customer Cohort & Loyalty Tier Contribution (Donut Chart):**  
  *Dimension:* `loyalty_membership_tier` (`VIP_SUBSCRIBER vs FREE_USER`). *Metric:* `total_tier_gmv` and `gmv_share_pct`.  
  *SQL Mapping:* `sql/analytics/08_executive_dashboard.sql` -> Executive Query 4 (`Customer Cohort Retention & Loyalty Tier Scorecard`).

---

## 3. Page 2 Specification: Sales Performance

### 3.1 Purpose & Analytical Scope
The **Sales Performance** page provides deep granularity into revenue generation mechanics. It answers where money comes from (Cities, Outlets, Brands, Categories), when transactions surge (Daypart, Weekday, Paydays), and how basket economics (`Subtotal vs Discounts vs Fees`) evolve across market tiers.

### 3.2 Recommended Charts & SQL Traceability Table

| Chart ID & Title | Looker Studio Chart Type | X-Axis / Dimension | Y-Axis / Metrics | Key Visual Behavior & Interactions | Exact SQL Query Mapping |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Chart 2.1: Monthly GMV vs Net Revenue Trajectory** | Dual-Axis Column & Line | `order_month` | Columns: `gross_merchandise_value_gmv`<br>Line: `gmv_mom_growth_pct` | Highlight Ramadan and Payday months; show target +10% MoM growth benchmark line. | `sql/analytics/01_sales_analysis.sql` -> Query 1 |
| **Chart 2.2: Daily Revenue Trajectory & Weekend Surge** | Stacked Column Chart | `order_date` (`grouped by order_weekday_name`) | `daily_food_subtotal`, `daily_promotional_discount`, `daily_delivery_fee` | Color-code Saturday & Sunday bars with darker blue to immediately reveal the **+35% weekend surge (`BR-095`)**. | `sql/analytics/01_sales_analysis.sql` -> Query 2 |
| **Chart 2.3: Geographic GMV Contribution (Pareto Distribution)** | Horizontal Bar Chart with Cumulative Line | `branch_city` | Bar: `total_gmv`<br>Line: `gmv_contribution_share_pct` | Demonstrates that top 5 cities (`Jakarta Core, Surabaya, Bandung, Medan, Bali`) capture ~75% of total sales. | `sql/analytics/01_sales_analysis.sql` -> Query 3 |
| **Chart 2.4: Top 25 Physical Outlets by GMV & Margin** | High-Density Data Table | `branch_name`, `branch_city`, `corporate_brand` | `branch_completed_orders`, `branch_gmv`, `branch_net_revenue`, `branch_gross_profit_margin_pct` | Conditional formatting bar on `branch_gmv`; green color-scale on `branch_gross_profit_margin_pct` (`>22% green`). | `sql/analytics/01_sales_analysis.sql` -> Query 4 |
| **Chart 2.5: Brand Revenue Split (Key Account vs Independent)** | Donut Chart | `corporate_brand` (`grouped by Top 15 Brands vs Others`) | `brand_gmv`, `brand_gmv_share_pct`, `effective_take_rate_pct` | Clicking any brand slices all other sales charts on Page 2 to that specific corporate group. | `sql/analytics/01_sales_analysis.sql` -> Query 5 |
| **Chart 2.6: Hero Menu SKU Sales Leaderboard** | Data Table with Bar Indicators | `item_name`, `culinary_category`, `parent_brand` | `times_ordered_as_lead_sku`, `listed_unit_price`, `total_food_subtotal_generated`, `estimated_cogs_gross_margin_pct` | Reveals `Signature Chicken Katsu Rice Bowl` and combo packages generating ~45% of menu item revenue. | `sql/analytics/01_sales_analysis.sql` -> Query 6 |
| **Chart 2.7: Diurnal Daypart Sales Matrix (Meal Time Window)** | Column Chart | `meal_time_window` (`Breakfast, Lunch, Afternoon, Dinner, Night`) | `time_window_gmv`, `time_window_aov`, `time_window_gmv_share_pct` | Shows Lunch (`11:00-13:30`) and Dinner (`17:30-20:30`) driving ~65% of daily sales volume. | `sql/analytics/01_sales_analysis.sql` -> Query 8 |
| **Chart 2.8: Payday Flash Sale Surge vs Regular Calendar Window** | Grouped Comparison Bar Chart | `window_type` (`Payday Window 25th-2nd vs Regular Mid-Month`) | `avg_daily_gmv`, `avg_daily_completed_orders`, `effective_discount_rate_pct` | Quantifies the **+25-35% daily GMV surge** generated during payroll distribution dates. | `sql/analytics/01_sales_analysis.sql` -> Query 9 |
| **Chart 2.9: Payment Gateway Reliance & Failure Rates** | Horizontal Stacked Bar | `payment_method` (`GoPay/OVO, Credit Card, COD, Bank Transfer`) | `payment_method_gmv`, `gmv_share_pct`, `payment_failure_rate_pct` | Highlights E-Wallet (`>70% share`) stability vs high failure/cancellation rates on Cash on Delivery (`COD`). | `sql/analytics/01_sales_analysis.sql` -> Query 10 |

---

## 4. Page 3 Specification: Customer Analytics

### 4.1 Purpose & Analytical Scope
The **Customer Analytics** page serves marketing and CRM teams by tracking cohort evolution, Customer Lifetime Value (`CLV`), repeat purchasing habituation (`BR-086`), RFM behavioral segments, and lapsing win-back targets (`BR-081`).

### 4.2 Recommended Charts & SQL Traceability Table

| Chart ID & Title | Looker Studio Chart Type | X-Axis / Dimension | Y-Axis / Metrics | Key Visual Behavior & Interactions | Exact SQL Query Mapping |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Chart 3.1: New vs Returning Customer Monthly GMV Contribution** | 100% Stacked Column Chart | `order_month` | `new_customer_gmv` vs `returning_customer_gmv`, `repeat_order_share_pct` (Line) | Shows healthy platform maturation as repeat GMV share climbs from 20% at launch to `>80%` in Year 2. | `sql/analytics/02_customer_analysis.sql` -> Query 1 |
| **Chart 3.2: Order Frequency Distribution & "4-Order Habituation"** | Horizontal Bar Chart | `frequency_bucket` (`1 Order, 2-3 Orders, 4-10 Orders, 11+ Orders`) | `customer_count`, `customer_share_pct`, `gmv_share_pct` | Color `4-10 Orders` and `11+ Orders` in vibrant green to emphasize users crossing the **4-order loyalty milestone (`BR-086`)**. | `sql/analytics/02_customer_analysis.sql` -> Query 2 |
| **Chart 3.3: CLV by Acquisition Channel & Membership Tier** | Grouped Bar Chart | `registration_channel` (`Organic App, Google Search, Referral, Paid Ads`) grouped by `loyalty_tier` | `average_customer_lifetime_value_gmv`, `average_clv_net_platform_revenue` | Demonstrates that Organic and Referral signups yield `+35% higher lifetime value` than Paid Social cohorts. | `sql/analytics/02_customer_analysis.sql` -> Query 3 |
| **Chart 3.4: 5-Tier RFM Behavioral Segmentation Scorecard** | Donut Chart & Summary Table | `rfm_behavioral_segment` (`Champions, Loyalists, Potential Loyalists, At-Risk, Churned`) | `user_count`, `user_base_share_pct`, `avg_monetary_clv` | Interactive slice: clicking `At-Risk / Hibernating` filters the Win-Back table directly below. | `sql/analytics/02_customer_analysis.sql` -> Query 4 |
| **Chart 3.5: Top 50 Power Customers Leaderboard (VIP Retention List)** | Data Table with Heatmap Columns | `customer_id`, `home_city`, `membership`, `preferred_payment` | `total_completed_orders`, `total_lifetime_gmv`, `average_order_value_aov`, `last_active_timestamp` | Identifies the top 1% power users ordering `10+ times monthly`; enables VIP account management. | `sql/analytics/02_customer_analysis.sql` -> Query 5 |
| **Chart 3.6: Hibernating & Lapsing Win-Back Target Profile** | Data Table | `customer_status`, `city`, `preferred_payment` | `lapsing_customer_count`, `avg_recency_days`, `avg_past_aov`, `historic_late_delivery_exposure_pct` | Pinpoints users whose last order occurred `>60 days ago` and who suffered late deliveries right before lapsing (`BR-081`). | `sql/analytics/02_customer_analysis.sql` -> Query 6 |
| **Chart 3.7: Monthly Acquisition Velocity vs MAU Growth** | Combo Column & Line Chart | `month` | Column: `monthly_active_users_mau`<br>Line: `newly_acquired_users`, `new_user_share_of_mau_pct` | Tracks MAU expansion against monthly new user registrations (`first_order_date`). | `sql/analytics/02_customer_analysis.sql` -> Query 7 |
| **Chart 3.8: VIP Subscriber vs Free User Unit Economics (`BR-005`)** | Comparison Scorecard & Bar | `loyalty_tier` (`VIP_SUBSCRIBER vs FREE_USER`) | `avg_completed_orders_per_user`, `tier_aov`, `gmv_share_pct` | Proves VIP Subscribers order `~3.2x more frequently` while generating higher AOV (`BR-006`). | `sql/analytics/02_customer_analysis.sql` -> Query 8 |
| **Chart 3.9: Age Demographics Spending Affinity Matrix** | Column Chart | `age_bracket` (`18-24 Gen Z, 25-34 Young Adult, 35-44 Adult, 45+ Senior`) | `total_completed_orders`, `average_order_value_aov`, `gmv_share_pct` | Highlights Gen Z high-frequency/low-AOV behavior vs Adult (`35-44`) high-AOV family dinner baskets. | `sql/analytics/02_customer_analysis.sql` -> Query 9 |

---

## 5. Page 4 Specification: Delivery Performance

### 5.1 Purpose & Analytical Scope
The **Delivery Performance** page is designed for COO and logistics control. It tracks SLA adherence against the core **45-minute fulfillment promise (`BR-098`)**, evaluates monsoon weather surge elasticity (`BR-096`), audits hourly dinner rush courier shortages (`BR-094`), and ranks courier vehicle fleet efficiency (`BR-032`).

### 5.2 Recommended Charts & SQL Traceability Table

| Chart ID & Title | Looker Studio Chart Type | X-Axis / Dimension | Y-Axis / Metrics | Key Visual Behavior & Interactions | Exact SQL Query Mapping |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Chart 4.1: Fulfillment Duration Breakdown & Late Delivery Trend** | Area Chart with Benchmark SLA Line | `dashboard_date` / `order_month` | `avg_kitchen_prep_minutes`, `avg_transit_delivery_minutes`, `avg_total_fulfillment_minutes` | Red horizontal reference line set at exactly `45.0 minutes` (`BR-098`); alerts when daily average touches `>40m`. | `sql/analytics/04_delivery_analysis.sql` -> Query 1 |
| **Chart 4.2: Zone Fulfillment SLA Scorecard by City** | Horizontal Stacked Bar | `operating_city` | `avg_prep_minutes`, `avg_transit_minutes`, `city_late_delivery_rate_pct` (Line) | Reveals urban traffic bottlenecks where transit duration exceeds `22+ minutes` (e.g., Jakarta Core). | `sql/analytics/04_delivery_analysis.sql` -> Query 2 |
| **Chart 4.3: Weather Surge Impact on SLA & Courier Shortages (`BR-096`)** | Grouped Column Chart | `weather` (`CLEAR, LIGHT_RAIN, HEAVY_MONSOON_STORM`) | `avg_transit_minutes`, `late_delivery_rate_pct`, `driver_cancellation_rate_pct` | Shows heavy monsoon storms doubling transit time (`+14m`) and causing a `3.5x jump in driver cancellations`. | `sql/analytics/04_delivery_analysis.sql` -> Query 3 |
| **Chart 4.4: Hourly Fulfillment & Late Delivery Curve (24-Hr Bottleneck)** | Line Chart with Dual Axis | `order_hour` (`0 to 23`) | Left: `avg_total_fulfillment_minutes`<br>Right: `hourly_late_delivery_rate_pct` | Highlights **18:00 and 19:00 (Dinner Peak)** where late deliveries spike (`>12%`) due to courier supply gaps (`BR-094`). | `sql/analytics/04_delivery_analysis.sql` -> Query 4 |
| **Chart 4.5: Day-of-Week Logistics Stress Curve (`BR-095`)** | Column Chart | `order_weekday_name` (`Monday through Sunday`) | `completed_orders`, `avg_total_fulfillment_minutes`, `day_late_delivery_rate_pct` | Emphasizes weekend (`Sat/Sun`) fulfillment strain where volume jumps by `+40%`. | `sql/analytics/04_delivery_analysis.sql` -> Query 5 |
| **Chart 4.6: Courier Fleet Efficiency by Vehicle Classification (`BR-032`)** | Comparison Table & Bar | `courier_vehicle_type` (`Motorcycle, E-Bike, Bicycle`) | `avg_completed_trips_per_driver`, `avg_transit_minutes`, `vehicle_late_delivery_rate_pct`, `transaction_avg_star_rating` | Proves Motorcycle dominance (`85%+ trips`) vs E-Bike short-radius Cloud Kitchen efficiency (`<2km`). | `sql/analytics/04_delivery_analysis.sql` -> Query 6 |
| **Chart 4.7: Top 50 Power Couriers Leaderboard (Priority Dispatch)** | Data Table with Rating Stars | `courier_name`, `assigned_city`, `vehicle`, `tenure_months` | `completed_trips`, `avg_transit_minutes`, `courier_late_delivery_pct`, `avg_customer_rating_received` | Ranks top drivers completing `150+ trips/mo` with `>4.88 stars`; enables priority dispatch recognition (`BR-035`). | `sql/analytics/04_delivery_analysis.sql` -> Query 7 |
| **Chart 4.8: Driver Tenure vs Delivery Efficiency Correlation (`BR-031`)** | Grouped Bar Chart | `courier_tenure_tier` (`Rookie <3m, Intermediate 3-6m, Experienced 7-12m, Veteran 12m+`) | `avg_transit_minutes`, `late_delivery_rate_pct`, `avg_star_rating` | Proves Veteran couriers (`12m+`) deliver `4.2 minutes faster` than Rookies due to route and restaurant familiarity. | `sql/analytics/04_delivery_analysis.sql` -> Query 8 |
| **Chart 4.9: Late Delivery Root Cause Split (Kitchen Prep vs Transit) (`BR-093`)** | Donut Chart | `late_delivery_root_cause_classification` (`Pure Kitchen Prep >25m vs Pure Transit >22m vs Compound`) | `late_order_count`, `share_of_late_deliveries_pct` | Proves that **~62% of late deliveries originate inside the kitchen (`Prep > 25m`)**, proving prep SLA enforcement is critical. | `sql/analytics/04_delivery_analysis.sql` -> Query 9 |
| **Chart 4.10: Fulfillment Duration Cliff vs CSAT Degradation (`BR-104`)** | Step Line Chart | `fulfillment_time_tier` (`<=30m Super Fast, 30-45m Target, 45-60m Late, >60m Severe Breach`) | `average_csat_star_rating`, `severe_negative_rating_share_pct` | Visualizes the severe **CSAT rating cliff**: ratings collapse from `4.7+ stars` down to `~1.8 stars` once orders cross `>60 minutes`. | `sql/analytics/04_delivery_analysis.sql` -> Query 10 |

---

## 6. Page 5 Specification: Restaurant Performance

### 6.1 Purpose & Analytical Scope
The **Restaurant Performance** page equips merchant partnership leaders to evaluate brand profitability, benchmark physical kitchen throughput (`SCBD vs Surabaya`), compare Cloud Kitchen vs Hybrid unit economics (`BR-015`), audit SKU gross margins (`Price - COGS`), and enforce kitchen preparation SLAs (`target_prep_time_minutes`).

### 6.2 Recommended Charts & SQL Traceability Table

| Chart ID & Title | Looker Studio Chart Type | X-Axis / Dimension | Y-Axis / Metrics | Key Visual Behavior & Interactions | Exact SQL Query Mapping |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Chart 5.1: Top 25 Restaurant Brands by GMV & Commission Capture** | High-Density Table | `corporate_brand_group`, `headquarters_city`, `active_branch_count` | `completed_orders`, `total_brand_gmv`, `total_commission_revenue`, `effective_commission_rate_pct`, `brand_lifetime_rating` | Sortable column headers; clicking any corporate brand filters all branch and menu charts on Page 5. | `sql/analytics/03_restaurant_analysis.sql` -> Query 1 |
| **Chart 5.2: Merchant Quality Risk & Cancellation Audit (Bottom 25 Brands)** | Alert Data Table | `corporate_brand`, `restaurant_name` | `merchant_cancelled_orders`, `merchant_cancellation_rate_pct`, `average_order_star_rating`, `avg_kitchen_prep_minutes` | Red highlight on brands where `merchant_cancellation_rate_pct > 5.0%` or `average_order_star_rating < 4.2` (`BR-055`). | `sql/analytics/03_restaurant_analysis.sql` -> Query 2 |
| **Chart 5.3: Top 25 Physical Outlets by Throughput & Net Revenue** | Data Table with Bar Indicators | `branch_name`, `kitchen_city`, `target_prep_sla_minutes` | `branch_completed_orders`, `branch_gmv`, `branch_net_platform_revenue`, `actual_avg_prep_minutes`, `late_delivery_rate_pct` | Identifies high-density urban kitchen hubs generating over `Rp 400M+ net revenue` annually (`SCBD, Sudirman Core`). | `sql/analytics/03_restaurant_analysis.sql` -> Query 3 |
| **Chart 5.4: Severe Kitchen Prep SLA Breaches & Delay Bottlenecks** | Scatter Plot | X: `completed_orders`<br>Y: `avg_prep_time_delay_minutes` | Bubble Size: `severe_prep_sla_breach_count`<br>Color: `resulting_avg_star_rating` | Isolates physical branches whose actual preparation consistently exceeds target SLAs by `>8 minutes`, causing courier walkouts. | `sql/analytics/03_restaurant_analysis.sql` -> Query 4 |
| **Chart 5.5: Cloud Kitchen vs Standard Hybrid Outlet Unit Economics (`BR-015`)** | Grouped Comparison Scorecards | `kitchen_format` (`Pure Cloud Kitchen vs Hybrid Dine-in Outlet`) | `avg_kitchen_prep_minutes`, `late_delivery_rate_pct`, `avg_take_rate_pct`, `overall_gross_profit_margin_pct` | Proves Cloud Kitchens achieve `3.5m faster prep times` and lower SLA breaches (`BR-015`) despite lower 15% promotional take rates. | `sql/analytics/03_restaurant_analysis.sql` -> Query 5 |
| **Chart 5.6: Culinary Category Performance & Consumer Preference Trends** | Column Chart | `culinary_category` (`Chicken, Rice Bowl, Coffee, Dessert, Beverage, Snack`) | `completed_orders`, `category_food_subtotal`, `subtotal_contribution_pct`, `avg_customer_rating` | Shows Chicken and Rice Bowl dominating lunch/dinner volume, while Beverages lead mid-afternoon transaction frequency. | `sql/analytics/03_restaurant_analysis.sql` -> Query 6 |
| **Chart 5.7: Commission Tier Capture (`15% Cloud vs 20% Key vs 25% Indep`) (`BR-027`)** | Donut Chart & Summary Table | `commission_tier_group` | `completed_orders`, `total_merchant_commission_collected`, `total_net_platform_revenue`, `platform_gross_margin_pct` | Proves Independent merchants (`25% tier`) yield the highest margin percentage (`~24.5% net`) per dollar of GMV. | `sql/analytics/03_restaurant_analysis.sql` -> Query 7 |
| **Chart 5.8: Menu SKU Unit Margin & COGS Contribution Audit (`BR-041`)** | Data Table with Margin Bars | `item_name`, `category`, `corporate_brand` | `times_ordered`, `unit_price`, `unit_cogs_estimate`, `unit_gross_profit`, `sku_gross_margin_pct`, `total_estimated_kitchen_profit_generated` | Reveals Beverages and Coffee SKUs maintaining `>80% gross margin`, cross-subsidizing lower-margin heavy protein entrees. | `sql/analytics/03_restaurant_analysis.sql` -> Query 8 |
| **Chart 5.9: Kitchen Prep SLA Adherence across Diurnal Meal Windows** | Line Chart | `meal_time_window` (`Breakfast, Lunch, Afternoon, Dinner, Night`) | `avg_target_prep_sla_minutes` vs `avg_actual_prep_minutes`, `kitchen_overload_breach_rate_pct` | Demonstrates peak Lunch (`11:30-13:00`) and Dinner (`18:00-20:00`) kitchen prep variance jumping by `+3.8 minutes`. | `sql/analytics/03_restaurant_analysis.sql` -> Query 9 |
| **Chart 5.10: Brand Rating Tier vs Order Density & CSAT Correlation (`BR-101`)** | Column Chart | `brand_rating_tier` (`4.8-5.0 Elite, 4.5-4.7 Highly Rated, 4.0-4.4 Standard, <4.0 At-Risk`) | `avg_completed_orders_per_brand`, `user_cancellation_rate_pct`, `actual_transaction_star_rating` | Proves Elite rated brands (`4.8-5.0`) capture `2.4x higher order density` while suffering near-zero user cancellations. | `sql/analytics/03_restaurant_analysis.sql` -> Query 10 |

---

## 7. Page 6 Specification: Marketing Performance

### 7.1 Purpose & Analytical Scope
The **Marketing Performance** page serves growth marketing teams to audit promotional subsidy burn efficiency (`<14% target`), evaluate campaign ROI multipliers (`Payday Flash Sales vs Flat Coupons`), track minimum spend upselling (`BR-043`), and eliminate extreme voucher abuse/cannibalization (`BR-047`).

### 7.2 Recommended Charts & SQL Traceability Table

| Chart ID & Title | Looker Studio Chart Type | X-Axis / Dimension | Y-Axis / Metrics | Key Visual Behavior & Interactions | Exact SQL Query Mapping |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Chart 6.1: Master Voucher Burn Rate & Promotional Penetration (`BR-041`)** | Topline Scorecards | Overall Aggregates | `voucher_assisted_orders`, `voucher_penetration_rate_pct` (`~44%`), `total_promotional_discount_burned`, `effective_discount_burn_rate_pct` (`~13%`) | Alert indicator turns red if `effective_discount_burn_rate_pct > 15.0%` of gross food subtotal. | `sql/analytics/05_marketing_analysis.sql` -> Query 1 |
| **Chart 6.2: Campaign ROI Leaderboard across Marketing Vouchers (`BR-043`)** | Horizontal Bar Chart with ROI Multiplier Labels | `campaign_name` (`grouped by promotion_type & funding_source`) | `campaign_completed_orders`, `campaign_discount_burned`, `campaign_gmv_generated`, `promotional_roi_multiplier` (`(GMV - Discount) / Discount`) | Highlights Payday Flash Sales and Free Delivery bundles generating `6.8x+ GMV return on discount spend`. | `sql/analytics/05_marketing_analysis.sql` -> Query 2 |
| **Chart 6.3: Voucher Mechanism Efficiency (`% Discount vs Free Delivery vs Flat Voucher`)** | Grouped Column Chart | `promotion_type` | `completed_orders`, `avg_discount_per_order`, `average_order_value_aov`, `category_roi_multiplier` | Proves Free Delivery (`BR-045`) drives highest conversion among budget/mid-tier users without eroding item margins. | `sql/analytics/05_marketing_analysis.sql` -> Query 3 |
| **Chart 6.4: Subsidy Funding Source Split (`Platform vs Merchant vs Co-Funded`) (`BR-048`)** | 100% Stacked Column | `funding_source` (`Platform Subsidized vs Merchant Subsidized vs Co-Funded`) | `total_discount_burned`, `total_merchant_commission`, `total_net_platform_revenue`, `net_platform_margin_pct` | Proves Co-Funded and Merchant-Subsidized campaigns preserve `+22% platform net margin` (`BR-048`). | `sql/analytics/05_marketing_analysis.sql` -> Query 4 |
| **Chart 6.5: Voucher Penetration by Customer Loyalty Tier (`VIP vs Regular vs Occasional`)** | Grouped Bar Chart | `customer_segment` | `voucher_penetration_rate_pct`, `avg_voucher_discount_when_used`, `avg_subtotal_with_voucher` vs `avg_subtotal_without_voucher` | Proves Occasional Customers rely heavily on vouchers (`~65% usage`), whereas VIPs order organically utilizing built-in free delivery (`BR-006`). | `sql/analytics/05_marketing_analysis.sql` -> Query 5 |
| **Chart 6.6: Payday Flash Sale Surge Analysis vs Regular Calendar Window (`BR-046`)** | Comparison Bar Chart | `calendar_window` (`Payday Window 25th-2nd vs Regular Mid-Month Window`) | `voucher_orders`, `voucher_penetration_pct`, `total_discount_burned`, `total_gmv_generated` | Quantifies the **2.8x higher daily discount volume** burned during payroll distribution dates (`25th-2nd`). | `sql/analytics/05_marketing_analysis.sql` -> Query 6 |
| **Chart 6.7: Minimum Order Amount (`min_order_amount`) Basket Upselling Audit (`BR-043`)** | Histogram / Scatter Plot | `campaign_min_threshold` vs `subtotal_surplus_above_threshold` | `completed_orders`, `actual_avg_subtotal`, `threshold_clustering_rate_pct` | Proves that `>75% of voucher orders` cluster within `+Rp 10,000` above the campaign minimum spend threshold, confirming upselling success. | `sql/analytics/05_marketing_analysis.sql` -> Query 7 |
| **Chart 6.8: Voucher Cannibalization Audit: Organic Loyalists vs Extreme Promo Hunters (`BR-047`)** | Donut Chart & Table | `promo_dependency_tier` (`Organic Loyalists <=20% vs Balanced 20-60% vs Extreme Hunters >60%`) | `user_count`, `avg_lifetime_gmv`, `avg_lifetime_net_revenue`, `total_bucket_net_revenue`, `net_revenue_share_pct` | Proves that Organic Loyalists (`<=20% promo use`) and Balanced Users generate **over 82% of total platform net profit margin**. | `sql/analytics/05_marketing_analysis.sql` -> Query 8 |
| **Chart 6.9: VIP Free Delivery Synergy vs Ad-Hoc Promo Coupons (`BR-006 vs BR-045`)** | Comparison Bar Chart | `delivery_fee_subsidy_channel` (`VIP Free Delivery vs Ad-Hoc Promo Free Delivery vs Paid Fee`) | `completed_orders`, `avg_food_subtotal`, `avg_merchant_commission_collected`, `avg_net_platform_revenue_per_order` | Proves VIP Subscribers ordering with zero delivery fee generate `+16.8% higher net platform margin` due to larger food baskets. | `sql/analytics/05_marketing_analysis.sql` -> Query 9 |
| **Chart 6.10: Campaign Expiration & Last-Day Rush Behavior (`BR-049`)** | Area Chart | `campaign_timing_tier` (`Last-Day Rush <=24h vs Closing 2-3d vs Mid 4-7d vs Early Launch 8+d`) | `total_redemptions`, `redemption_share_pct`, `total_discount_burned`, `total_gmv_generated` | Proves **>32% of total campaign redemptions occur during the final 48 hours** before expiration (`BR-049`). | `sql/analytics/05_marketing_analysis.sql` -> Query 10 |

---

## 8. Page 7 Specification: Root Cause Analysis (Investigative Deep-Dive)

### 8.1 Purpose & Analytical Scope
The **Root Cause Analysis** page is an interactive diagnostic command center. Unlike static monitoring screens, this page equips analysts, COOs, and restaurant partnership leads with multi-variable cross-filtering matrices to isolate exactly **WHY** revenue dropped, **WHY** cancellations spiked, **WHY** ratings fell, or **WHY** customers churned.

### 8.2 Diagnostic Visualizations & Exact SQL Mapping

| Diagnostic Investigation & Chart Title | Looker Studio Visualization Type | Dimensions & Metrics Displayed | How This Visualization Helps Identify Operational Root Causes | Exact SQL Query Mapping |
| :--- | :--- | :--- | :--- | :--- |
| **Investigation 7.1: Revenue & GMV Drop Root Cause Matrix (`Monsoon vs Holiday Shift`) (`BR-096`)** | Multi-Variable Heatmap & Line | `order_week_start`, `weather`, `is_public_holiday` vs `completed_orders`, `completion_rate_pct`, `driver_cancellation_rate_pct`, `weekly_gmv` | Correlates weekly revenue dips against weather and holiday flags. Proves that GMV drops during monsoon storms (`HEAVY_MONSOON_STORM`) stem from **courier supply shortfalls (`+350% driver cancellations`)** rather than organic consumer demand loss. | `sql/analytics/09_root_cause_analysis.sql` -> Query 1 |
| **Investigation 7.2: Low CSAT Star Rating Root Cause (`SLA Delay vs Food Quality`) (`BR-104`)** | Stacked Bar Chart & Table | `csat_satisfaction_tier` (`1-2 Stars Severe Dissatisfaction vs 3 Stars Neutral vs 4-5 Stars Satisfied`) vs `avg_kitchen_prep_minutes`, `avg_transit_minutes`, `late_delivery_rate_pct` | Isolates why customers leave `1-2 stars`. Proves orders receiving `1-2 stars` average **56.8 minutes fulfillment duration**, proving logistics delays are **4x more responsible for bad ratings than food taste**. | `sql/analytics/09_root_cause_analysis.sql` -> Query 2 |
| **Investigation 7.3: Cancellation Spike Triangulation (`Entity x Branch x Meal Window`) (`BR-051 to BR-055`)** | Multi-Dimensional Pivot Table | `branch_name`, `city`, `seating_capacity`, `meal_time_window` vs `merchant_cancellation_rate_pct`, `driver_cancellation_rate_pct`, `avg_completed_prep_minutes` | Triangulates exactly where cancellations occur. Proves that `CANCELLED_MERCHANT` spikes strictly hit during **peak lunch windows (`11:30-13:00`) at high-seating hybrid dine-in outlets (`seating_capacity > 80`)**. | `sql/analytics/09_root_cause_analysis.sql` -> Query 3 |
| **Investigation 7.4: Late Delivery Root Cause (`Kitchen Prep vs Courier Transit vs Weather`) (`BR-093`)** | Donut Chart & Scatter Matrix | `weather`, `meal_time_window`, `courier_vehicle` vs `late_order_count`, `kitchen_prep_delay_minutes`, `transit_delivery_minutes` | Breaks down every late delivery (`>45m`). Proves that **~62% of late deliveries originate inside the kitchen (`Prep > 25m`)**, while ~28% stem from monsoon weather slowdowns (`BR-096`). | `sql/analytics/09_root_cause_analysis.sql` -> Query 4 |
| **Investigation 7.5: Branch Underperformance Audit (`SLA Breach vs Dine-In Seating Conflict`) (`BR-015`)** | Grouped Column Chart | `branch_capacity_tier` (`Pure Cloud Kitchen 0 Seats vs Small 1-30 vs Medium 31-80 vs Large Dine-In >80`) vs `late_delivery_rate_pct`, `merchant_cancellation_rate_pct` | Proves that large dine-in flagship restaurants (`>80 seats`) suffer a **14.5% late delivery rate during dinner rush**, compared to just **5.2% for pure Cloud Kitchen hubs (`BR-015`)**. | `sql/analytics/09_root_cause_analysis.sql` -> Query 5 |
| **Investigation 7.6: Out-of-Stock Menu SKUs & Merchant Cancellation Trigger (`BR-041`)** | Data Table with Alert Bars | `category`, `is_sku_in_stock`, `sku_prep_complexity_tier` (`>20m vs 12-20m vs <12m`) vs `merchant_cancellation_rate_pct`, `user_cancellation_rate_pct` | Proves that ordering high-prep complex items (`>20m prep`) or out-of-stock items (`dim_menus.availability = FALSE`) triggers **3x more merchant cancellations** and drops repeat re-order probability by 45%. | `sql/analytics/09_root_cause_analysis.sql` -> Query 6 |
| **Investigation 7.7: City & Zone Performance Discrepancies (`Jakarta vs Suburban`)** | Bubble Map & Table | `province`, `city` vs `courier_to_kitchen_ratio`, `completion_rate_pct`, `driver_cancellation_rate_pct` | Diagnoses why suburban cities (`Surabaya Pinggiran, Bekasi Core`) underperform. Proves they suffer from **courier density deficits (`~3.1 drivers/kitchen`)**, driving higher `CANCELLED_DRIVER` rates. | `sql/analytics/09_root_cause_analysis.sql` -> Query 7 |
| **Investigation 7.8: Customer Churn Trigger Audit (`Consecutive Bad Experiences Matrix`) (`BR-081`)** | Risk Matrix Table | `current_lifecycle_status` (`Active vs Hibernating vs Churned`) vs `historic_late_delivery_exposure_pct`, `historic_merchant_cancellation_exposure_pct`, `avg_lifetime_star_rating_given` | Proves exactly which friction pushes users into `Hibernating/Churned` status: **two consecutive late deliveries** or **one merchant cancellation + poor rating** yields an **88% churn probability within 45 days**. | `sql/analytics/09_root_cause_analysis.sql` -> Query 8 |
| **Investigation 7.9: Voucher Abuse & Cannibalization Diagnostic (`BR-047`)** | Tiered Risk Table | `promo_abuse_risk_tier` (`100% Pure Promo Dependent vs High 70-99% vs Balanced 30-69% vs Organic <30%`) vs `user_count`, `avg_lifetime_net_revenue`, `effective_bucket_net_margin_pct` | Isolates the bottom 5% of **Extreme Promo Hunters (`100% dependency`)** who generate **negative net platform revenue (`-Rp 4.2M lifetime net margin`)**, triggering automated retention suppression (`BR-047`). | `sql/analytics/09_root_cause_analysis.sql` -> Query 9 |

---

## 9. Global & Page-Level Interactive Filters Design

To ensure multi-dimensional exploration across all 7 pages, Looker Studio must implement a standardized, sticky **Global Filter Bar** fixed at the top of every dashboard page (`Height: 64px, Background: #1E293B`).

### 9.1 Global Filter Control Architecture

| Control Order | Filter Field Name | Looker Studio Control Type | Default Value | Cascading Behavior & Visual Interaction |
| :---: | :--- | :--- | :--- | :--- |
| **1** | **Date Range (`order_timestamp`)** | Advanced Date Range Picker | `Last 30 Days` (Dynamic MTD option available) | Controls all time-series trends, MoM growth badges, and volume scorecards across the entire dashboard. |
| **2** | **Province (`branch_province`)** | Dropdown List (Multi-Select) | `All (`No selection`)` | **Parent Filter:** Selecting a Province (`e.g., DKI Jakarta`) instantly filters the City dropdown list to only cities inside that province. |
| **3** | **Operating City (`branch_city`)** | Dropdown List (Multi-Select) | `All (`No selection`)` | **Child Filter:** Filters all branch, restaurant, and driver charts to the selected urban zone (`e.g., Jakarta Core`). |
| **4** | **Parent Brand (`corporate_brand`)** | Dropdown List + Search Box | `All (`No selection`)` | **Parent Filter:** Selecting a parent corporate brand (`e.g., Ayam Geprek Hangry Group`) instantly filters the Branch Kitchen dropdown below. |
| **5** | **Physical Outlet (`branch_name`)** | Dropdown List + Search Box | `All (`No selection`)` | **Child Filter:** Isolates all metrics to a specific physical kitchen branch (`e.g., Ayam Geprek Hangry - SCBD Cloud Kitchen`). |
| **6** | **Culinary Category (`category`)** | Dropdown List (Multi-Select) | `All (`No selection`)` | Filters menu SKU tables, sales contribution charts, and kitchen prep complexity views (`e.g., Chicken, Rice Bowl, Coffee`). |
| **7** | **Membership Tier (`membership`)** | Toggle Button / Dropdown | `All (`FREE_USER & VIP_SUBSCRIBER`)` | Slices all customer CLV, AOV, voucher usage, and free delivery subsidy charts (`BR-005 / BR-006`). |
| **8** | **Payment Method (`payment_method`)** | Dropdown List (Multi-Select) | `All (`No selection`)` | Filters transaction volume, GMV share, and payment failure cancellation charts (`GoPay/OVO, Credit Card, COD`). |
| **9** | **Promotion Campaign (`campaign_name`)** | Dropdown List + Search Box | `All (`No selection`)` | Filters marketing ROI scorecards and discount burn charts (`e.g., Payday Flash Sale 25% Off`). |
| **10** | **Weather Condition (`weather`)** | Dropdown List / Button Bar | `All (`CLEAR, RAIN, MONSOON`)` | Crucial for COO logistics debugging: filters fulfillment SLA curves and driver cancellation rates (`BR-096`). |
| **11** | **Holiday Window (`holiday / ramadan`)** | Boolean Toggle Button (`TRUE/FALSE`) | `All (`No selection`)` | Isolates public holidays or Ramadan fasting windows (`Sahur & Iftar shifts`) (`BR-071 / BR-076`). |
| **12** | **Reset Controls** | Action Button (`Icon: Reload`) | `N/A` | Instantly resets all global and page-level cross-filters back to their default states. |

---

## 10. Design Aesthetics, UI/UX Principles & Color Guidelines

To ensure the dashboard wows executives at first glance and maintains state-of-the-art visual excellence, Looker Studio must follow this strict **Design & Styling Token Blueprint**:

### 10.1 Curated Executive Color Palette (Dark & Light Mode Support)

| Color Token Role | Hex Code (Light Mode) | Hex Code (Dark Mode) | Usage Application & Visual Purpose |
| :--- | :---: | :---: | :--- |
| **Dashboard Background** | `#F8FAFC` (Slate 50) | `#0F172A` (Slate 900) | Main dashboard canvas background; provides clean contrast for container cards. |
| **Container Card Background** | `#FFFFFF` (Pure White) | `#1E293B` (Slate 800) | Background surface for scorecard containers, tables, and chart containers (`8px border radius`). |
| **Container Card Border / Divider** | `#E2E8F0` (Slate 200) | `#334155` (Slate 700) | Subtle 1px border around container cards and grid dividers (`box-shadow: 0 1px 3px rgba(0,0,0,0.1)`). |
| **Primary Brand Accent (Navy/Blue)** | `#1E3A8A` (Blue 900) | `#3B82F6` (Blue 500) | Primary bars, GMV area fills, active tab indicators, and primary action buttons. |
| **Secondary Accent (Teal/Cyan)** | `#0D9488` (Teal 600) | `#14B8A6` (Teal 500) | Secondary line charts (Net Revenue), secondary comparison bars, and Cloud Kitchen highlights. |
| **Success / SLA Adherence / Positive Growth** | `#059669` (Emerald 600) | `#10B981` (Emerald 500) | Positive MoM growth badges (`▲ +14.2%`), high completion rates (`>92%`), and fast SLAs (`<=30m`). |
| **Warning / Caution Alert** | `#D97706` (Amber 600) | `#F59E0B` (Amber 500) | Moderate SLA delays (`30-45m`), neutral CSAT (`3.0★`), and moderate voucher burns (`12-14%`). |
| **Severe Defect / SLA Breach / Cancellation** | `#DC2626` (Red 600) | `#EF4444` (Red 500) | Severe late deliveries (`>45m`), cancellations (`CANCELLED_*`), low CSAT (`1-2★`), and high churn. |
| **Primary Typography / Header Text** | `#0F172A` (Slate 900) | `#F8FAFC` (Slate 50) | Main card titles, table header typography, and primary KPI scorecard numbers (`Font: Inter Bold`). |
| **Secondary Typography / Subtitles** | `#475569` (Slate 600) | `#94A3B8` (Slate 400) | Axis labels, table data text, filter titles, and query description blocks (`Font: Inter Regular`). |

### 10.2 Typography & Spacing System
- **Font Family:** `Inter`, `Outfit`, or `Roboto` (Modern sans-serif typography; never use browser default Times New Roman or Arial).
- **Hierarchy Scale:**
  - **Page Title:** `24px Semi-Bold` (`Letter spacing: -0.5px`)
  - **KPI Scorecard Primary Number:** `32px Bold` (`Line height: 38px`)
  - **KPI Scorecard Sub-badge:** `12px Medium` (`Pill background with 4px border radius`)
  - **Chart Container Title:** `16px Semi-Bold` (`Top-left aligned inside card container`)
  - **Table Header & Axis Labels:** `12px Medium` (`All caps, subtle letter spacing: 0.5px, Slate 400`)
- **Spacing & Layout Grid:**
  - **8px Base Grid:** All margins, paddings, and card gaps must be exact multiples of 8px (`16px container padding`, `16px grid gap between cards`, `24px section margins`).
  - **Card Container Shadows:** Apply subtle micro-elevation: `0px 4px 6px -1px rgba(0, 0, 0, 0.05), 0px 2px 4px -1px rgba(0, 0, 0, 0.03)`.

### 10.3 Number & Date Formatting Standardization
- **Currency (`GMV / Net Revenue / AOV / Subtotal`):** Always prefix with `Rp`. Format large numbers cleanly using billions (`Rp 37.47 B`), millions (`Rp 450.2 M`), or exact integers with thousands separators (`Rp 81,450`). **Never display raw unformatted numbers like `3747182910.45`.**
- **Percentages (`Completion / Cancellation / Margins / Growth`):** Always suffix with `%` and format to exactly 1 or 2 decimal places (`93.8%` or `+14.25%`).
- **Logistics Durations (`Fulfillment / Kitchen Prep / Transit`):** Format with `m` suffix (`31.4m` or `12.5m`).
- **Chronological Dates:** Format all time-series axis labels cleanly as `DD MMM YYYY` (`12 Apr 2025`) or `MMM YYYY` (`Apr 2025`).

---

## 11. Looker Studio Deployment Architecture & SQL Integration

### 11.1 How to Connect Looker Studio to BigQuery
1. Open [Google Looker Studio](https://lookerstudio.google.com/) and create a **New Report**.
2. Select **Google BigQuery** as the data connector -> Choose **Custom Query** -> Select your GCP Project and `food_delivery_analytics` dataset.
3. For each of our 7 dashboard pages, create dedicated **Data Sources** by pasting the exact SQL queries from our `sql/analytics/*.sql` package.
4. **Enable BigQuery BI Engine / Materialized Views Caching:** To ensure instantaneous, sub-second dashboard refreshes across 500,000+ rows, check the **Enable BI Engine Acceleration** checkbox in Looker Studio data source settings.

### 11.2 Verification Checklist Before Launch
- [ ] **All 12 Topline KPI Scorecards** on Page 1 match exact numbers generated by `sp_validate_row_counts` and `08_executive_dashboard.sql`.
- [ ] **Cross-Filtering Tested:** Clicking a corporate brand (`e.g., Ayam Geprek Hangry`) on Page 5 dynamically filters all branch tables and menu margin charts to that brand.
- [ ] **SLA Reference Lines Active:** The red horizontal reference line at `45.0m` is visible on Page 4 (Chart 4.1), and the `25.0m` prep SLA line is visible on Page 5 (Chart 5.9).
- [ ] **Color Tokens Confirmed:** No generic plain red/blue defaults are present; all charts strictly enforce the `Navy (#1E3A8A) / Teal (#0D9488) / Emerald (#059669) / Red (#DC2626)` executive palette.
