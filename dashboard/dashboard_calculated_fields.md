# Master Catalog of Looker Studio Calculated Fields
**Project:** Food Delivery Business Analytics Platform (Hangry / GrabFood / GoFood Simulation)  
**Document Reference:** `dashboard/dashboard_calculated_fields.md`  
**Target Platform:** Google Looker Studio (Calculated Fields / Custom Formulas)  
**Author:** Senior Business Intelligence Developer & BI Engineering Team  

---

## Overview

When building charts and scorecards in Google Looker Studio using our BigQuery data sources (`DS_01` through `DS_09`), analysts can copy and paste the exact formulas below into Looker Studio's **Add a field** window (`Resource -> Manage added data sources -> Edit -> Add a field`).

Every formula below is verified for compatibility with **Looker Studio syntax rules**, utilizing proper aggregation wrappers (`SUM(...) / SUM(...)`), `CASE WHEN ... THEN ... END` logic, and safe division handling (`IFNULL / NULLIF`).

---

## 1. Topline Financial & Profitability Formulas (`Page 1, 2 & 6`)

### 1.1 Gross Profit Margin Percentage (`gross_margin_pct`)
Calculates the effective gross profit margin percentage across completed transactions.
```sql
SUM(CASE WHEN order_status = 'COMPLETED' THEN net_platform_revenue ELSE 0 END) / 
NULLIF(SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END), 0)
```
- **Data Type:** `Numeric -> Percent`
- **Recommended Number Format:** `Percent (0.0%)`

### 1.2 Net Platform Take Rate Percentage (`platform_take_rate_pct`)
Calculates the exact platform take rate captured per dollar of GMV after deducting discount subsidies.
```sql
SUM(CASE WHEN order_status = 'COMPLETED' THEN (merchant_commission_amount + delivery_fee - discount) ELSE 0 END) / 
NULLIF(SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END), 0)
```
- **Data Type:** `Numeric -> Percent`
- **Recommended Number Format:** `Percent (0.0%)`

### 1.3 Effective Discount Burn Rate Percentage (`discount_burn_rate_pct`)
Evaluates the proportion of food subtotal consumed by promotional vouchers (`BR-041`).
```sql
SUM(CASE WHEN order_status = 'COMPLETED' THEN discount ELSE 0 END) / 
NULLIF(SUM(CASE WHEN order_status = 'COMPLETED' THEN subtotal ELSE 0 END), 0)
```
- **Data Type:** `Numeric -> Percent`
- **Recommended Number Format:** `Percent (0.0%)`

### 1.4 Promotional Campaign ROI Multiplier (`promotional_roi_multiplier`)
Calculates the exact GMV generated per dollar of promotional discount burned (`BR-043`).
```sql
SUM(CASE WHEN order_status = 'COMPLETED' THEN final_amount ELSE 0 END) / 
NULLIF(SUM(CASE WHEN order_status = 'COMPLETED' THEN discount ELSE 0 END), 0)
```
- **Data Type:** `Numeric -> Number`
- **Recommended Number Format:** `Number (0.00)` (`Suffix: x`)

---

## 2. Operational Reliability & Funnel Formulas (`Page 1, 4 & 7`)

### 2.1 Platform Completion Rate Percentage (`completion_rate_pct`)
Calculates the percentage of total order attempts that successfully reached completed status (`BR-051`).
```sql
SUM(CASE WHEN order_status = 'COMPLETED' THEN 1 ELSE 0 END) / COUNT(order_id)
```
- **Data Type:** `Numeric -> Percent`
- **Recommended Number Format:** `Percent (0.0%)`

### 2.2 Master Cancellation Rate Percentage (`cancellation_rate_pct`)
Calculates the overall cancellation rate across all failed order states (`BR-051`).
```sql
SUM(CASE WHEN order_status != 'COMPLETED' THEN 1 ELSE 0 END) / COUNT(order_id)
```
- **Data Type:** `Numeric -> Percent`
- **Recommended Number Format:** `Percent (0.0%)`

### 2.3 User-Initiated Cancellation Share Percentage (`user_cancellation_share_pct`)
Evaluates user POS abandonment (`BR-051`).
```sql
SUM(CASE WHEN order_status = 'CANCELLED_USER' THEN 1 ELSE 0 END) / COUNT(order_id)
```
- **Data Type:** `Numeric -> Percent`
- **Recommended Number Format:** `Percent (0.0%)`

### 2.4 Merchant-Initiated Cancellation Share Percentage (`merchant_cancellation_share_pct`)
Evaluates kitchen capacity overloads and out-of-stock cancellations (`BR-052`).
```sql
SUM(CASE WHEN order_status = 'CANCELLED_MERCHANT' THEN 1 ELSE 0 END) / COUNT(order_id)
```
- **Data Type:** `Numeric -> Percent`
- **Recommended Number Format:** `Percent (0.0%)`

### 2.5 Driver-Initiated Cancellation Share Percentage (`driver_cancellation_share_pct`)
Evaluates courier pickup rejections and weather friction (`BR-053`).
```sql
SUM(CASE WHEN order_status = 'CANCELLED_DRIVER' THEN 1 ELSE 0 END) / COUNT(order_id)
```
- **Data Type:** `Numeric -> Percent`
- **Recommended Number Format:** `Percent (0.0%)`

---

## 3. Logistics Fulfillment & SLA Adherence Formulas (`Page 4 & 5`)

### 3.1 Late Delivery Rate Percentage (`late_delivery_rate_pct`)
Calculates the percentage of completed orders where total fulfillment duration exceeded the `45.0m` SLA (`BR-098`).
```sql
SUM(CASE WHEN is_late_delivery = TRUE AND order_status = 'COMPLETED' THEN 1 ELSE 0 END) / 
NULLIF(SUM(CASE WHEN order_status = 'COMPLETED' THEN 1 ELSE 0 END), 0)
```
- **Data Type:** `Numeric -> Percent`
- **Recommended Number Format:** `Percent (0.0%)`

### 3.2 Kitchen Prep SLA Adherence Percentage (`kitchen_sla_adherence_pct`)
Evaluates whether a physical branch met its exact target preparation SLA (`target_prep_time_minutes`) (`BR-091`).
```sql
SUM(CASE WHEN order_status = 'COMPLETED' AND preparation_duration_minutes <= target_prep_time_minutes THEN 1 ELSE 0 END) / 
NULLIF(SUM(CASE WHEN order_status = 'COMPLETED' THEN 1 ELSE 0 END), 0)
```
- **Data Type:** `Numeric -> Percent`
- **Recommended Number Format:** `Percent (0.0%)`

### 3.3 Kitchen Prep Delay Beyond SLA (`kitchen_prep_delay_minutes`)
Calculates the average delay in minutes beyond target kitchen prep SLA across completed orders.
```sql
AVG(CASE WHEN order_status = 'COMPLETED' THEN (preparation_duration_minutes - target_prep_time_minutes) END)
```
- **Data Type:** `Numeric -> Number`
- **Recommended Number Format:** `Number (0.0)` (`Suffix: m`)

---

## 4. Categorical Segmentation & Tiering Dimensions (`For Grouping / Bar Charts`)

### 4.1 Customer Order Frequency Habituation Tier (`customer_frequency_tier`)
Groups customers into actionable loyalty tiers to monitor the **4-order habituation milestone (`BR-086`)**.
```sql
CASE
    WHEN total_completed_orders == 0 THEN '0 Orders (Inactive)'
    WHEN total_completed_orders == 1 THEN '1 Order (One-and-Done)'
    WHEN total_completed_orders BETWEEN 2 AND 3 THEN '2-3 Orders (Onboarding)'
    WHEN total_completed_orders BETWEEN 4 AND 10 THEN '4-10 Orders (Habituated)'
    ELSE '11+ Orders (Power Loyalists)'
END
```
- **Data Type:** `Text -> Dimension`

### 4.2 RFM Behavioral Marketing Segment (`rfm_behavioral_segment`)
Classifies the customer base into 5 actionable CRM segments (`BR-003`).
```sql
CASE
    WHEN frequency_orders >= 12 AND days_since_last_order <= 14 THEN '1. Champions (High Freq, Recent)'
    WHEN frequency_orders >= 6 AND days_since_last_order <= 30 THEN '2. Loyal Users (Regular Active)'
    WHEN frequency_orders >= 3 AND days_since_last_order BETWEEN 31 AND 60 THEN '3. Potential Loyalists (Needs Nudge)'
    WHEN frequency_orders >= 1 AND days_since_last_order BETWEEN 61 AND 90 THEN '4. At-Risk / Hibernating (Win-Back)'
    WHEN frequency_orders >= 1 AND days_since_last_order > 90 THEN '5. Churned / Lost Users'
    ELSE '6. Zero-Order Users'
END
```
- **Data Type:** `Text -> Dimension`

### 4.3 Kitchen Operating Format Tier (`kitchen_operating_format`)
Distinguishes pure delivery Cloud Kitchens from traditional dine-in hybrid outlets (`BR-015`).
```sql
CASE
    WHEN seating_capacity == 0 OR branch_name LIKE '%Cloud Kitchen%' THEN '1. Cloud Kitchen (Pure Delivery)'
    ELSE '2. Hybrid Outlet (Dine-in + Delivery)'
END
```
- **Data Type:** `Text -> Dimension`

### 4.4 Basket Value Surcharge & Profitability Tier (`basket_surcharge_tier`)
Classifies orders based on eligibility for the **Small Order Surcharge (`SOS Rp 4,000` applied on `< Rp 35k`)** (`BR-025`).
```sql
CASE
    WHEN subtotal < 35000.0 THEN '1. Small Basket (< Rp 35k) -> SOS Applied'
    WHEN subtotal BETWEEN 35000.0 AND 89999.0 THEN '2. Mid-Tier Basket (Rp 35k - 90k)'
    ELSE '3. Premium Basket (>= Rp 90k)'
END
```
- **Data Type:** `Text -> Dimension`

### 4.5 Late Delivery Root Cause Classification Tier (`late_delivery_root_cause_tier`)
Categorizes every late delivery order (`>45m`) by whether the delay originated inside the kitchen (`Prep >= 25m`) vs courier transit (`BR-093`).
```sql
CASE
    WHEN preparation_duration_minutes >= 25.0 AND delivery_duration_minutes < 22.0 THEN '1. Kitchen Preparation Bottleneck (Prep >= 25m)'
    WHEN preparation_duration_minutes < 25.0 AND delivery_duration_minutes >= 22.0 THEN '2. Logistics / Transit Bottleneck (Transit >= 22m)'
    WHEN preparation_duration_minutes >= 25.0 AND delivery_duration_minutes >= 22.0 THEN '3. Compound Kitchen & Transit Delay'
    ELSE '4. Edge Case / Borderline Delay'
END
```
- **Data Type:** `Text -> Dimension`

### 4.6 Fulfillment Duration CSAT Degradation Tier (`fulfillment_csat_tier`)
Groups completed orders into time brackets to reveal the **CSAT rating cliff beyond 60 minutes (`BR-104`)**.
```sql
CASE
    WHEN total_fulfillment_duration_minutes <= 30.0 THEN '1. Super Fast Delivery (<= 30m)'
    WHEN total_fulfillment_duration_minutes BETWEEN 30.1 AND 45.0 THEN '2. On-Time Target Window (30 - 45m)'
    WHEN total_fulfillment_duration_minutes BETWEEN 45.1 AND 60.0 THEN '3. Moderately Late Breach (45 - 60m)'
    ELSE '4. Severe SLA Cliff (> 60m)'
END
```
- **Data Type:** `Text -> Dimension`

### 4.7 Customer Promotional Dependency Tier (`promo_dependency_tier`)
Isolates Extreme Promo Hunters (`>60% voucher use`) from high-margin Organic Loyalists (`BR-047`).
```sql
CASE
    WHEN promo_dependency_pct <= 20.0 THEN '1. Organic Full-Price Loyalists (<= 20% Promo Use)'
    WHEN promo_dependency_pct BETWEEN 20.1 AND 60.0 THEN '2. Balanced Shoppers (20 - 60% Promo Use)'
    ELSE '3. Extreme Promo Hunters (> 60% Promo Use)'
END
```
- **Data Type:** `Text -> Dimension`
