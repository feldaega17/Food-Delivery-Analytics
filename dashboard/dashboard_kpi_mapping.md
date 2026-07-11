# Master KPI & Metrics Dictionary for Looker Studio Implementation
**Project:** Food Delivery Business Analytics Platform (Hangry / GrabFood / GoFood Simulation)  
**Document Reference:** `dashboard/dashboard_kpi_mapping.md`  
**Target Platform:** Google Looker Studio & Google BigQuery (`food_delivery_analytics` dataset)  
**Author:** Senior Business Intelligence Developer & BI Engineering Team  

---

## 1. Topline Executive Overview KPIs (`Page 1 - Executive Dashboard`)

| KPI Name (`Looker Studio Title`) | Exact BigQuery SQL Formula / Calculation | Aggregation Type | Looker Studio Data & Number Formatting | Business SLA Target & Benchmark | Primary SQL Source Mapping |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Gross GMV** | `SUM(final_amount) WHERE order_status = 'COMPLETED'` | `SUM` | Currency (`Rp Billions/Millions`), Compact numbers (`Rp 37.47 B`) | Growth Target: `+10.0% MoM` | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Net Platform Revenue** | `SUM(net_platform_revenue) WHERE order_status = 'COMPLETED'` | `SUM` | Currency (`Rp Billions/Millions`), Compact numbers (`Rp 6.82 B`) | Net Margin Target: `18.0% - 21.0%` of GMV (`BR-021`) | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Total Orders Placed** | `COUNT(order_id)` across all transaction states | `SUM` | Integer (`Formatted with commas: 500,000`) | Volume Target: `+8.5% MoM` | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Total Completed Orders** | `COUNTIF(order_status = 'COMPLETED')` | `SUM` | Integer (`Formatted with commas: 469,000`) | Completion Target: `>= 92.0%` | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Total Cancelled Orders** | `COUNTIF(order_status != 'COMPLETED')` | `SUM` | Integer (`Formatted with commas: 31,000`) | Cancellation Ceiling: `<= 6.0%` (`BR-051`) | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Active Customers** | `COUNT(DISTINCT customer_id)` across completed orders | `SUM` / `MAX` | Integer (`Formatted with commas: 50,000`) | MAU Growth Target: `+7.0% MoM` | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Active Brands** | `COUNT(DISTINCT restaurant_id)` across completed orders | `MAX` | Integer (`120`) | Brand Retention: `> 98.0%` | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Active Outlets** | `COUNT(DISTINCT branch_id)` across completed orders | `MAX` | Integer (`350`) | Kitchen Uptime: `> 99.5%` | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Average Order Value (AOV)** | `SUM(final_amount) / COUNTIF(order_status = 'COMPLETED')` | `AVG` | Currency (`Rp 81,450`), No decimals | Basket Sizing Target: `Rp 75,000 - Rp 85,000` | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Completion Rate** | `SAFE_DIVIDE(COUNTIF(order_status = 'COMPLETED'), COUNT(order_id)) * 100.0` | `AVG` | Percentage (`93.8%`), 1 decimal place | **Green if `>= 92.0%`, Red if `< 88.0%`** (`BR-051`) | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Cancellation Rate** | `SAFE_DIVIDE(COUNTIF(order_status != 'COMPLETED'), COUNT(order_id)) * 100.0` | `AVG` | Percentage (`6.2%`), 1 decimal place | **Red if `> 8.0%`, Green if `<= 6.0%`** (`BR-051`) | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Average Delivery Time** | `AVG(total_fulfillment_duration_minutes)` on completed orders | `AVG` | Duration (`31.4m`), Suffix `m` | **Green if `<= 35.0m`, Red if `> 45.0m`** (`BR-098`) | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Average Star Rating** | `AVG(customer_rating)` across completed orders | `AVG` | Decimal (`4.58 ★`), Suffix `★` | **Amber if `>= 4.5`, Red if `< 4.2`** (`BR-101`) | `sql/analytics/08_executive_dashboard.sql` -> Query 1 & Query 2 |
| **Repeat Customer Rate** | `SAFE_DIVIDE(COUNTIF(completed_orders > 1), COUNT(customer_id)) * 100.0` | `AVG` | Percentage (`81.2%`), 1 decimal place | **Green if `>= 75.0%`, Amber if `< 70.0%`** (`BR-086`) | `sql/analytics/02_customer_analysis.sql` -> Query 1 & Query 2 |

---

## 2. Sales Performance KPIs (`Page 2 - Sales Dashboard`)

| KPI Name | Exact BigQuery SQL Formula / Calculation | Aggregation Type | Looker Studio Formatting | Business SLA Target & Benchmark | Primary SQL Source Mapping |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Monthly GMV Growth %** | `(monthly_gmv - LAG(monthly_gmv)) / LAG(monthly_gmv) * 100.0` | `AVG` | Percentage (`+14.2%`), 1 decimal place | Target: `+10.0% MoM` | `sql/analytics/01_sales_analysis.sql` -> Query 1 |
| **Gross Food Subtotal** | `SUM(subtotal) WHERE order_status = 'COMPLETED'` | `SUM` | Currency (`Rp Billions/Millions`) | Baseline Food Volume | `sql/analytics/01_sales_analysis.sql` -> Query 1 |
| **Gross Delivery Fees** | `SUM(delivery_fee) WHERE order_status = 'COMPLETED'` | `SUM` | Currency (`Rp Billions/Millions`) | Logistics Cost Capture | `sql/analytics/01_sales_analysis.sql` -> Query 1 |
| **Government Tax (`PB1`)** | `SUM(tax) WHERE order_status = 'COMPLETED'` | `SUM` | Currency (`Rp Billions/Millions`) | Must equal exactly `11.0% of subtotal` (`BR-024`) | `sql/analytics/06_financial_analysis.sql` -> Query 7 |
| **Promotional Discounts Burned** | `SUM(discount) WHERE order_status = 'COMPLETED'` | `SUM` | Currency (`Rp Billions/Millions`) | Subsidy Ceiling: `<= 14.0% of subtotal` (`BR-041`) | `sql/analytics/01_sales_analysis.sql` -> Query 1 |
| **Merchant Commission Capture** | `SUM(merchant_commission_amount) WHERE order_status = 'COMPLETED'` | `SUM` | Currency (`Rp Billions/Millions`) | Take Rate Target: `15% - 25%` (`BR-027`) | `sql/analytics/01_sales_analysis.sql` -> Query 5 |
| **Effective Net Take Rate %** | `SAFE_DIVIDE(SUM(net_platform_revenue), SUM(final_amount)) * 100.0` | `AVG` | Percentage (`18.2%`), 1 decimal place | Net Margin Target: `18.0% - 21.0%` (`BR-021`) | `sql/analytics/06_financial_analysis.sql` -> Query 1 |
| **Weekend Sales Surge %** | `SAFE_DIVIDE(avg_weekend_daily_gmv - avg_weekday_daily_gmv, avg_weekday_daily_gmv) * 100.0` | `AVG` | Percentage (`+38.5%`), 1 decimal place | Benchmark: `+35.0% to +45.0%` (`BR-095`) | `sql/analytics/01_sales_analysis.sql` -> Query 2 |
| **Payday Flash Sale Lift %** | `SAFE_DIVIDE(avg_payday_daily_gmv - avg_regular_daily_gmv, avg_regular_daily_gmv) * 100.0` | `AVG` | Percentage (`+28.4%`), 1 decimal place | Benchmark: `+25.0% to +35.0%` (`BR-046`) | `sql/analytics/01_sales_analysis.sql` -> Query 9 |

---

## 3. Customer Analytics KPIs (`Page 3 - Customer Dashboard`)

| KPI Name | Exact BigQuery SQL Formula / Calculation | Aggregation Type | Looker Studio Formatting | Business SLA Target & Benchmark | Primary SQL Source Mapping |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **New Customer Orders Share %** | `SAFE_DIVIDE(COUNTIF(order_month = acquisition_month), COUNT(order_id)) * 100.0` | `AVG` | Percentage (`18.8%`), 1 decimal place | Target: `15.0% - 22.0%` | `sql/analytics/02_customer_analysis.sql` -> Query 1 |
| **Returning Orders Share %** | `SAFE_DIVIDE(COUNTIF(order_month > acquisition_month), COUNT(order_id)) * 100.0` | `AVG` | Percentage (`81.2%`), 1 decimal place | Target: `>= 80.0%` | `sql/analytics/02_customer_analysis.sql` -> Query 1 |
| **4-Order Habituation Share %** | `SAFE_DIVIDE(COUNTIF(total_completed_orders >= 4), COUNT(customer_id)) * 100.0` | `AVG` | Percentage (`64.5%`), 1 decimal place | Milestone Target: `>= 60.0%` (`BR-086`) | `sql/analytics/02_customer_analysis.sql` -> Query 2 |
| **Average Customer Lifetime Value (CLV)** | `AVG(lifetime_gmv)` across all active customers | `AVG` | Currency (`Rp 749,400`), No decimals | Target: `>= Rp 650,000` | `sql/analytics/02_customer_analysis.sql` -> Query 3 |
| **Average Lifetime Net Revenue CLV** | `AVG(lifetime_net_revenue)` across all active customers | `AVG` | Currency (`Rp 136,400`), No decimals | Target: `>= Rp 120,000` | `sql/analytics/02_customer_analysis.sql` -> Query 3 |
| **Champions & Loyalists Share %** | `SAFE_DIVIDE(COUNTIF(rfm_segment IN ('Champions', 'Loyal Users')), COUNT(customer_id)) * 100.0` | `AVG` | Percentage (`48.4%`), 1 decimal place | CRM Target: `>= 45.0%` (`BR-003`) | `sql/analytics/02_customer_analysis.sql` -> Query 4 |
| **At-Risk & Hibernating Share %** | `SAFE_DIVIDE(COUNTIF(rfm_segment IN ('At-Risk', 'Hibernating')), COUNT(customer_id)) * 100.0` | `AVG` | Percentage (`21.2%`), 1 decimal place | Win-Back Ceiling: `<= 25.0%` (`BR-081`) | `sql/analytics/02_customer_analysis.sql` -> Query 4 & Query 6 |
| **VIP Subscriber Order Velocity** | `SAFE_DIVIDE(COUNTIF(membership = 'VIP_SUBSCRIBER' AND order_status = 'COMPLETED'), COUNT(DISTINCT vip_customer_id))` | `AVG` | Decimal (`12.4 orders/user`), Suffix `orders` | Benchmark: `~3.2x higher than Free Users` (`BR-005`) | `sql/analytics/02_customer_analysis.sql` -> Query 8 |

---

## 4. Delivery Performance KPIs (`Page 4 - Delivery Dashboard`)

| KPI Name | Exact BigQuery SQL Formula / Calculation | Aggregation Type | Looker Studio Formatting | Business SLA Target & Benchmark | Primary SQL Source Mapping |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Average Kitchen Prep Duration** | `AVG(preparation_duration_minutes)` on completed orders | `AVG` | Duration (`14.8m`), Suffix `m` | Target: `<= 15.0 minutes` (`BR-091`) | `sql/analytics/04_delivery_analysis.sql` -> Query 1 |
| **Average Transit Delivery Duration** | `AVG(delivery_duration_minutes)` on completed orders | `AVG` | Duration (`16.6m`), Suffix `m` | Target: `<= 18.0 minutes` | `sql/analytics/04_delivery_analysis.sql` -> Query 1 |
| **Total Fulfillment Duration** | `AVG(total_fulfillment_duration_minutes)` on completed orders | `AVG` | Duration (`31.4m`), Suffix `m` | Target: `<= 35.0 minutes` (`BR-098`) | `sql/analytics/04_delivery_analysis.sql` -> Query 1 |
| **Late Delivery Rate % (`> 45m`)** | `SAFE_DIVIDE(COUNTIF(is_late_delivery = TRUE), COUNTIF(order_status = 'COMPLETED')) * 100.0` | `AVG` | Percentage (`6.4%`), 1 decimal place | **Red if `> 8.0%`, Green if `<= 6.0%`** (`BR-098`) | `sql/analytics/04_delivery_analysis.sql` -> Query 1 |
| **Monsoon Transit Surge Delay** | `avg_monsoon_transit_minutes - avg_clear_transit_minutes` | `AVG` | Duration (`+14.2m`), Suffix `m` | Benchmark: `+12m to +16m during heavy rain` (`BR-096`) | `sql/analytics/04_delivery_analysis.sql` -> Query 3 |
| **Driver Cancellation Rate %** | `SAFE_DIVIDE(COUNTIF(order_status = 'CANCELLED_DRIVER'), COUNT(order_id)) * 100.0` | `AVG` | Percentage (`1.2%`), 1 decimal place | Ceiling: `<= 1.5%` (`BR-053`) | `sql/analytics/07_operational_analysis.sql` -> Query 1 & Query 8 |
| **Kitchen Prep Bottleneck Share %** | `SAFE_DIVIDE(COUNTIF(preparation_duration_minutes >= 25.0 AND is_late_delivery = TRUE), COUNTIF(is_late_delivery = TRUE)) * 100.0` | `AVG` | Percentage (`62.4%`), 1 decimal place | Root Cause Accountability: Kitchen prep (`BR-093`) | `sql/analytics/04_delivery_analysis.sql` -> Query 9 |
| **Severe CSAT Degradation Rate % (`> 60m`)** | `SAFE_DIVIDE(COUNTIF(total_fulfillment_duration_minutes > 60.0 AND customer_rating <= 2.0), COUNTIF(total_fulfillment_duration_minutes > 60.0)) * 100.0` | `AVG` | Percentage (`84.2%`), 1 decimal place | Proves CSAT collapses when fulfillment cross `60m` (`BR-104`) | `sql/analytics/04_delivery_analysis.sql` -> Query 10 |

---

## 5. Restaurant Performance KPIs (`Page 5 - Restaurant Dashboard`)

| KPI Name | Exact BigQuery SQL Formula / Calculation | Aggregation Type | Looker Studio Formatting | Business SLA Target & Benchmark | Primary SQL Source Mapping |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Brand Average Star Rating** | `AVG(customer_rating)` grouped by `parent_brand` or `restaurant_id` | `AVG` | Decimal (`4.62 ★`), Suffix `★` | **Amber if `>= 4.5`, Red if `< 4.2`** (`BR-101`) | `sql/analytics/03_restaurant_analysis.sql` -> Query 1 |
| **Merchant Cancellation Rate %** | `SAFE_DIVIDE(COUNTIF(order_status = 'CANCELLED_MERCHANT'), COUNT(order_id)) * 100.0` | `AVG` | Percentage (`2.5%`), 1 decimal place | **Red if `> 5.0%`, Green if `<= 2.0%`** (`BR-052`) | `sql/analytics/03_restaurant_analysis.sql` -> Query 2 |
| **Kitchen Prep SLA Adherence %** | `SAFE_DIVIDE(COUNTIF(preparation_duration_minutes <= target_prep_time_minutes), COUNTIF(order_status = 'COMPLETED')) * 100.0` | `AVG` | Percentage (`82.4%`), 1 decimal place | Target: `>= 85.0%` (`BR-091`) | `sql/analytics/07_operational_analysis.sql` -> Query 5 |
| **Cloud Kitchen Prep Advantage** | `avg_hybrid_prep_minutes - avg_cloud_prep_minutes` | `AVG` | Duration (`+3.5m faster`), Suffix `m` | Cloud Kitchen thesis validation (`BR-015`) | `sql/analytics/03_restaurant_analysis.sql` -> Query 5 |
| **Menu SKU Gross Margin %** | `SAFE_DIVIDE(m.price - m.cost, m.price) * 100.0` across menu SKUs | `AVG` | Percentage (`68.5%`), 1 decimal place | Target: `>= 60.0%` (`BR-041`) | `sql/analytics/03_restaurant_analysis.sql` -> Query 8 |

---

## 6. Marketing Performance KPIs (`Page 6 - Marketing Dashboard`)

| KPI Name | Exact BigQuery SQL Formula / Calculation | Aggregation Type | Looker Studio Formatting | Business SLA Target & Benchmark | Primary SQL Source Mapping |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Voucher Penetration Rate %** | `SAFE_DIVIDE(COUNTIF(voucher_used_flag = TRUE AND order_status = 'COMPLETED'), COUNTIF(order_status = 'COMPLETED')) * 100.0` | `AVG` | Percentage (`44.2%`), 1 decimal place | Target: `40.0% - 48.0%` (`BR-041`) | `sql/analytics/05_marketing_analysis.sql` -> Query 1 |
| **Effective Discount Burn Rate %** | `SAFE_DIVIDE(SUM(discount), SUM(subtotal)) * 100.0` | `AVG` | Percentage (`13.2%`), 1 decimal place | **Red if `> 15.0%`, Green if `<= 13.5%`** (`BR-041`) | `sql/analytics/05_marketing_analysis.sql` -> Query 1 |
| **Campaign ROI Multiplier** | `SAFE_DIVIDE(SUM(final_amount), NULLIF(SUM(discount), 0))` | `AVG` | Decimal (`6.8x`), Suffix `x` | Target: `>= 5.0x` (`BR-043`) | `sql/analytics/05_marketing_analysis.sql` -> Query 2 |
| **Minimum Spend Upsell Lift %** | `SAFE_DIVIDE(COUNTIF(subtotal BETWEEN min_order_amount AND min_order_amount + 10000), COUNTIF(order_status = 'COMPLETED')) * 100.0` | `AVG` | Percentage (`76.8%`), 1 decimal place | Proves basket upselling success (`BR-043`) | `sql/analytics/05_marketing_analysis.sql` -> Query 7 |
| **Extreme Promo Hunter Share %** | `SAFE_DIVIDE(COUNTIF(promo_dependency_pct = 100.0), COUNT(DISTINCT customer_id)) * 100.0` | `AVG` | Percentage (`5.2%`), 1 decimal place | Target suppression ceiling: `<= 5.0%` (`BR-047`) | `sql/analytics/05_marketing_analysis.sql` -> Query 8 & Query 9 |
