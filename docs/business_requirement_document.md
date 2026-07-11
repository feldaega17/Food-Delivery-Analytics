# Business Requirement Document (BRD)
## Food Delivery Business Analytics Platform

**Document Control**
- **Document Version:** 1.0
- **Project Name:** Food Delivery Business Analytics Platform
- **Target Audience:** Executive Leadership (C-Suite), Operations Engineering, Product & Marketing Teams, Data & BI Analytics Engineering Teams
- **Status:** Approved / Baseline initialized for implementation

---

## Table of Contents
1. [Executive Summary](#1-executive-summary)
2. [Company Overview](#2-company-overview)
3. [Business Problems](#3-business-problems)
4. [Business Objectives](#4-business-objectives)
5. [Stakeholders & Information Needs](#5-stakeholders--information-needs)
6. [KPI Definition & Dictionary](#6-kpi-definition--dictionary)
7. [Business Questions (50+ Analytical Queries)](#7-business-questions-50-analytical-queries)
8. [Dashboard Requirements](#8-dashboard-requirements)
9. [Reporting Requirements](#9-reporting-requirements)
10. [Future Improvements & ML Roadmap](#10-future-improvements--ml-roadmap)

---

## 1. Executive Summary

### 1.1 Company Background
In the rapidly expanding on-demand economy, our food delivery platform operates as a high-frequency, multi-sided marketplace connecting millions of hungry consumers, thousands of merchant partners (restaurants, cloud kitchens, and local eateries), and a massive fleet of independent courier driver-partners. Similar to industry leaders such as *Hangry*, *GoFood*, *GrabFood*, and *ShopeeFood*, the company facilitates seamless digital ordering, real-time logistics dispatching, and integrated cashless payment processing across multiple metropolitan and regional zones.

### 1.2 The Strategic Importance of Analytics
While top-line transaction volumes in food delivery can scale rapidly, the underlying unit economics remain hyper-sensitive to operational friction. Profitability depends on micro-efficiencies: shaving minutes off restaurant food preparation times, reducing driver idle time at pickup locations, preventing promotional voucher cannibalization, and maximizing repeat order frequency among acquired customer cohorts. Operating blindly without granular, real-time analytics inevitably leads to margin erosion, severe courier inefficiencies, and unsustainable customer acquisition costs (CAC).

### 1.3 Why Executive Leadership Needs Dashboards
Decision-makers across C-suite, regional operations, and brand partnerships cannot rely on fragmented spreadsheet reports or static, week-old database queries. Executive leadership requires a centralized, automated **Looker Studio Business Intelligence Platform** powered by a single source of truth in **Google BigQuery**. Interactive dashboards provide immediate observability into platform health, enabling leaders to detect regional revenue anomalies, reallocate marketing subsidies on the fly, enforce courier SLAs during severe weather or peak rushes, and strategically guide corporate expansion.

---

## 2. Company Overview

### 2.1 Company Description & Core Value Proposition
We are a premier on-demand food delivery technology company dedicated to connecting urban and suburban consumers with their favorite culinary brands in under 45 minutes. Our platform empowers local merchants with digital storefronts and instant demand access while providing flexible earning opportunities for independent logistics drivers.

### 2.2 Business Model
The company operates a **Three-Sided Marketplace Platform**:
```mermaid
graph TD
    C[Consumers / App Users] <-->|Orders & Payments| P((Food Delivery Platform))
    M[Merchant Partners / Restaurants] <-->|Menu Catalog & Food Prep| P
    D[Driver-Partners / Couriers] <-->|Dispatch & Order Fulfillment| P
```
1. **Consumers:** Discover restaurants, customize meals, pay digitally, and track deliveries in real time.
2. **Merchants:** Receive instant digital orders via restaurant POS/tablets, manage menu inventory, and expand revenue beyond physical dine-in capacity.
3. **Driver-Partners:** Receive automated dispatch assignments based on proximity, pick up prepared orders, and navigate optimized routes to drop-off destinations.

### 2.3 Revenue Model
Our monetization strategy is diversified across four core revenue streams:
- **Merchant Commission Fees:** A percentage commission (`15% - 30%`) levied on the Gross Merchandise Value (GMV) of every completed food order.
- **Consumer Delivery & Service Fees:** Variable fees charged to consumers based on delivery distance, peak-hour surge pricing, and small-order surcharges.
- **Merchant Advertising & Sponsored Listings:** Premium placement and priority search visibility purchased by restaurants seeking higher discovery and conversion rates within the app.
- **Subscription Memberships:** Recurring monthly subscription fees paid by consumers in exchange for zero-fee deliveries, exclusive merchant discounts, and priority customer support.

### 2.4 Main Departments & Operational Process
The business operates through cross-functional collaboration across six primary departments:
- **Operations & Logistics:** Oversees courier onboarding, driver supply balancing, dispatch algorithm fine-tuning, and real-time delivery SLA monitoring.
- **Restaurant Partnerships (Merchant Operations):** Manages merchant acquisition, menu curation, POS integration, and restaurant capacity optimization.
- **Marketing & Growth:** Designs user acquisition campaigns, manages promotional voucher budgets, and executes retention and loyalty strategies.
- **Finance & Accounting:** Tracks Gross Merchandise Value (GMV), net revenue, payment gateway processing costs, driver payouts, and net unit margins.
- **Product & Engineering:** Develops consumer apps, driver apps, merchant portals, and underlying cloud infrastructure.
- **Business Intelligence & Data Engineering:** Architects the BigQuery data warehouse, builds automated data transformation pipelines, and maintains Looker Studio analytical scorecards.

#### End-to-End Core Business Process Workflow
1. **Discovery & Order Placement:** A consumer browses restaurant menus, applies a promotional discount voucher, and submits an order via cashless payment.
2. **Payment Authorization:** The platform verifies payment gateway authorization and locks order funds.
3. **Merchant Acceptance & Preparation:** The restaurant receives the order on their terminal, accepts it, and begins meal preparation based on estimated target prep times.
4. **Courier Dispatch & Assignment:** The platform's dispatch engine identifies optimal nearby driver-partners and assigns the pickup based on driver ETA matching restaurant prep readiness.
5. **Order Pickup & Transit:** The driver arrives at the restaurant, confirms order accuracy and packaging, and initiates transit to the consumer's delivery address.
6. **Order Fulfillment & Rating:** The consumer receives the order, completes the transaction, and submits individual ratings and reviews for both the restaurant and the courier.

---

## 3. Business Problems

To ensure comprehensive analytical coverage, the BI platform must directly address and diagnose the following **15+ critical business problems**:

### 1. Low Customer Retention & High One-Time Buyer Attrition
- **Problem Statement:** A significant portion of newly acquired users place only a single order—often driven by aggressive acquisition discounts—and never return to the platform.
- **Business Impact:** Inflates Customer Acquisition Cost (CAC), depresses lifetime value (LTV), and prevents the platform from achieving sustainable unit economics.

### 2. High Order Cancellation Rates across All Three Sides
- **Problem Statement:** Orders are frequently cancelled by consumers (due to long delays or payment failures), merchants (due to out-of-stock items or kitchen overload), or drivers (due to extreme distance or traffic).
- **Business Impact:** Directly destroys Gross Merchandise Value (GMV), wastes food inventory, degrades consumer trust, and increases customer support inquiry volumes.

### 3. Late Deliveries and Systematic SLA Breaches
- **Problem Statement:** A high percentage of orders exceed the target delivery window (`P90 > 45 minutes`), particularly during peak lunch and dinner rush hours.
- **Business Impact:** Triggers automatic customer compensation payouts, drives down app store ratings, and damages long-term brand reliability.

### 4. Unknown Best-Selling vs. Underperforming Menu Categories
- **Problem Statement:** Merchants and internal partnership teams lack granular visibility into item-level velocity, cuisine popularity shifts, and add-on attachment rates across specific city districts.
- **Business Impact:** Prevents data-driven menu optimization, causes frequent stockouts of popular items during peak demand, and leaves revenue opportunities on the table.

### 5. Revenue & Gross Merchandise Value (GMV) Fluctuations
- **Problem Statement:** Top-line GMV and net revenue exhibit extreme day-to-day and week-to-week volatility across different geographic zones without clear diagnostic indicators.
- **Business Impact:** Complicates short-term cash flow forecasting, budgeting, and driver incentive allocations for regional general managers.

### 6. Poor Branch & Cloud Kitchen Performance Disparities
- **Problem Statement:** Multi-outlet restaurant brands and cloud kitchen hubs show massive variance in order volume, preparation speed, and customer ratings across different branches within the same city.
- **Business Impact:** Results in uneven resource utilization, localized customer dissatisfaction, and inefficient regional marketing spend.

### 7. Opaque Marketing Campaign & Voucher Cost-Effectiveness
- **Problem Statement:** Marketing budgets are deployed across mass-market discount vouchers without the ability to isolate incremental revenue gains from organic order cannibalization.
- **Business Impact:** Leads to severe promotional bleed where subsidies are paid out on orders that habituated users would have placed at full price anyway.

### 8. Systematic Voucher Abuse & Promo Code Exploitation
- **Problem Statement:** Fraudulent users create multiple synthetic accounts or exploit referral mechanisms to continuously apply first-time user discount vouchers.
- **Business Impact:** Directly erodes net platform margins and distort user acquisition growth metrics with non-viable, profit-negative accounts.

### 9. Accelerating Customer Churn among Habituated Cohorts
- **Problem Statement:** Previously loyal, high-frequency customers (`5+ orders/month`) suddenly cease ordering or shift volume to competing food delivery apps without warning.
- **Business Impact:** Severe loss of predictable baseline revenue and high-margin commission intake; re-acquiring churned habituated users is exponentially more expensive.

### 10. Logistics & Dispatch Bottlenecks During Peak Hours
- **Problem Statement:** During lunch (`11:30 - 13:30`) and dinner (`18:00 - 20:30`) rushes, courier supply becomes constrained in dense commercial zones, causing unassigned order queues to spike.
- **Business Impact:** Prolongs order assignment times, forces restaurants to hold prepared food under heat lamps (degrading quality), and spikes overall delivery times.

### 11. Payment Gateway Failures & Cash-on-Delivery (COD) Friction
- **Problem Statement:** Digital transaction rejections, e-wallet timeouts, and driver cash collection discrepancies create checkout friction and incomplete transactions.
- **Business Impact:** Abandons high-intent checkouts at the final funnel stage and increases administrative overhead in reconciling driver COD cash remittances.

### 12. Peak-Hour Traffic & Restaurant Capacity Congestion
- **Problem Statement:** Physical restaurant kitchens become overwhelmed during peak meal hours, leading to prolonged courier waiting times outside merchant storefronts.
- **Business Impact:** Wastes driver productive capacity, lowers driver hourly earnings (causing courier dissatisfaction and churn), and cascades delays onto subsequent assigned orders.

### 13. Low Restaurant Productivity & Inaccurate Prep Time Estimates
- **Problem Statement:** Merchants manually set static food preparation times that do not dynamically adjust for kitchen queue length, leading to drivers arriving long before food is ready.
- **Business Impact:** Creates severe pickup friction, driver-merchant disputes, and lowers overall platform order throughput per hour.

### 14. Regional & City-Level Sales Performance Discrepancies
- **Problem Statement:** Expansion cities and suburban zones exhibit vastly different unit economics, average order values, and cuisine preferences compared to mature metropolitan cores.
- **Business Impact:** Applying a one-size-fits-all operational and marketing strategy across disparate cities results in stagnant growth in new zones and margin compression.

### 15. Lack of Operational Visibility Across the Order Lifecycle
- **Problem Statement:** Customer support and operations teams lack a unified real-time tracking dashboard to pinpoint exactly where an active order is stuck (`Unaccepted -> Prep Delay -> Driver Unassigned -> In-Transit Delay`).
- **Business Impact:** Increases customer support resolution times (`AHT`) and prevents proactive intervention before customer escalations occur.

---

## 4. Business Objectives

To resolve the identified business problems, the **Food Delivery Business Analytics Platform** establishes the following **6 strategic, measurable objectives**:

| Objective ID | Strategic Objective | Target Metric / KPI Goal | Business Impact & Alignment |
| :---: | :--- | :--- | :--- |
| **OBJ-01** | **Accelerate Net Revenue & GMV Growth** | Achieve **+25% YoY GMV growth** and improve net revenue margin from **16.5% to 18.5%** within 12 months. | Drives corporate profitability, strengthens investor valuation, and ensures self-sustaining unit economics. |
| **OBJ-02** | **Minimize Platform Order Cancellations** | Reduce total platform order cancellation rate across all causes from **7.8% to <3.5%**. | Preserves Gross Merchandise Value, protects restaurant food inventory, and improves consumer trust. |
| **OBJ-03** | **Maximize Customer Retention & Repeat Orders** | Increase 30-day cohort retention rate from **28% to >42%** and raise repeat customer order frequency from **2.3 to 3.8 orders/month**. | Lowers blended Customer Acquisition Cost (CAC) and dramatically expands Customer Lifetime Value (CLV). |
| **OBJ-04** | **Optimize Logistics & Delivery SLA Compliance** | Increase `P90` delivery SLA compliance (`<45 min total duration`) from **81% to >94%** and cut driver pickup wait times by **35%**. | Elevates customer app store ratings, reduces late delivery refund costs, and boosts courier hourly earnings. |
| **OBJ-05** | **Eliminate Promotional Bleed & Voucher Abuse** | Improve voucher campaign ROI by **+40%** and reduce identified promotional abuse transactions by **>90%**. | Directs marketing subsidies exclusively toward incremental growth and high-LTV user acquisition. |
| **OBJ-06** | **Establish Full Operational Lifecycle Observability** | Provide **100% real-time dashboard coverage** across all 5 order lifecycle stages across every operating zone. | Enables proactive operations management, reduces customer support escalation costs, and empowers data-driven decision making. |

---

## 5. Stakeholders & Information Needs

The analytics platform is designed to serve distinct user personas across the organization. Below is a breakdown of what each key stakeholder requires:

### 5.1 Chief Executive Officer (CEO)
- **Primary Focus:** Strategic corporate growth, overall marketplace valuation, competitive market share, and enterprise profitability.
- **Core Information Needs:**
  - What is our top-line Gross Merchandise Value (GMV) and net revenue trend across all operating countries and metropolitan cities?
  - Are we achieving sustainable unit economics (Net Profit Margin per order) while maintaining user growth?
  - What is the health of our customer acquisition versus long-term cohort retention across key markets?

### 5.2 Chief Operating Officer (COO)
- **Primary Focus:** Marketplace liquidity, end-to-end operational efficiency, courier fleet supply stability, and SLA fulfillment.
- **Core Information Needs:**
  - Where are our primary operational bottlenecks (`Prep Time` vs. `Driver Assignment` vs. `Transit Time`) across daily peak hours?
  - What is our active courier fleet utilization rate, and where do we face severe driver supply shortfalls?
  - What is the platform-wide order cancellation breakdown between user, restaurant, and courier initiation?

### 5.3 Finance Manager
- **Primary Focus:** Unit margin accounting, payment gateway processing efficiency, promotional subsidy controls, and cash flow predictability.
- **Core Information Needs:**
  - What is our net revenue and gross profit margin after accounting for driver payouts, merchant remittances, and discount subsidies?
  - How much total budget is being expended on promotional vouchers, and what is the exact discount-to-GMV ratio by city?
  - What is the discrepancy rate in driver Cash-on-Delivery (COD) remittances and payment gateway failure charges?

### 5.4 Marketing Manager
- **Primary Focus:** User acquisition efficiency (`CAC`), promotional campaign effectiveness, voucher ROI, and customer retention programs.
- **Core Information Needs:**
  - Which acquisition channels and promotional discount campaigns yield the highest Customer Lifetime Value (CLV)?
  - What is the redemption rate and incremental GMV lift of specific promo codes versus organic cannibalization?
  - Which customer segments are currently in an "at-risk churn" state and require targeted re-engagement vouchers?

### 5.5 Operations & Logistics Manager
- **Primary Focus:** Real-time dispatch efficiency, driver assignment times, courier pickup wait times, and localized traffic management.
- **Core Information Needs:**
  - What is the average order assignment delay during lunch (`11:30-13:30`) and dinner (`18:00-20:30`) peak rushes by district?
  - Which specific commercial zones experience the highest courier rejection rates or longest merchant pickup queues?
  - How does extreme weather or regional traffic congestion impact our 90th percentile (`P90`) delivery duration?

### 5.6 Business Intelligence (BI) Team
- **Primary Focus:** Data governance, metric standardization, dashboard query performance, and self-service analytics enablement.
- **Core Information Needs:**
  - Are our Looker Studio dashboards refreshing successfully against underlying BigQuery data marts without query timeouts?
  - Are cross-departmental stakeholders utilizing unified, standardized KPI definitions (`GMV`, `Orders`, `Retention`) across all reports?
  - Which analytical dashboards experience the highest daily user engagement across corporate departments?

### 5.7 Restaurant Operations (Merchant Partnerships) Team
- **Primary Focus:** Restaurant network growth, merchant preparation readiness, POS compliance, and menu optimization.
- **Core Information Needs:**
  - Which restaurant partners have the highest order cancellation rates due to kitchen stockouts or preparation timeouts?
  - What are the top 10 and bottom 10 cuisine categories and specific menu items by sales velocity within each urban district?
  - How long are couriers waiting at specific restaurant branches (`Merchant Preparation Time Variance`)?

### 5.8 Data Analyst
- **Primary Focus:** Deep-dive statistical exploration, cohort retention modeling, A/B testing validation, and custom query execution.
- **Core Information Needs:**
  - How do different pricing structures (e.g., dynamic delivery fees vs. flat rate) impact consumer checkout conversion rates?
  - What exact sequence of behavioral events typically precedes a user's decision to cancel an order or churn entirely?
  - Can we extract clean, granular intermediate data cuts from BigQuery to perform RFM segmentation and customer clustering?

### 5.9 Data Engineer
- **Primary Focus:** Data ingestion reliability, BigQuery data warehouse architecture, SQL DDL/DML pipeline execution, and cloud cost optimization.
- **Core Information Needs:**
  - Are our automated daily batch transformation jobs (`sql/dml/`) completing within SLA without schema validation errors?
  - How can we optimize table partitioning and clustering (`order_date`, `city_id`) to reduce BigQuery bytes processed and compute costs?
  - Is data flow integration between raw transactional logs (`data/raw/`) and analytical views (`sql/analytics/`) fully documented and monitored?

---

## 6. KPI Definition & Dictionary

To establish strict data governance and eliminate reporting discrepancies across departments, all downstream SQL queries (`sql/analytics/`) and Looker Studio dashboards (`dashboard/`) must strictly adhere to the following **26 standardized Key Performance Indicators (KPIs)**:

| KPI Name | Business Definition | Mathematical / SQL Formula | Business Importance & Strategic Relevance |
| :--- | :--- | :--- | :--- |
| **1. Revenue (Net Platform Revenue)** | Total top-line revenue earned by the platform from merchant commissions, delivery fee markups, and sponsored ad placements after discounts. | $\sum (\text{Commission Fees} + \text{Delivery Fees} + \text{Ad Fees} - \text{Platform Subsidies})$ | Primary measure of corporate financial health, operational viability, and corporate monetization efficiency. |
| **2. Orders (Gross Orders Placed)** | Total count of all order requests initiated by consumers on the platform, regardless of final completion or cancellation status. | $\text{COUNT(DISTINCT order\_id)}$ | Measures overall consumer demand, app top-of-funnel engagement, and marketplace transaction volume. |
| **3. Completed Orders** | Total count of orders that successfully reach the consumer drop-off location with payment collected and verified. | $\text{COUNT(DISTINCT order\_id WHERE status = 'COMPLETED')}$ | The true core operational unit that drives merchant revenue, driver earnings, and platform commissions. |
| **4. Cancelled Orders** | Total count of orders terminated prior to drop-off by consumer cancellation, merchant rejection, driver abandonment, or system timeout. | $\text{COUNT(DISTINCT order\_id WHERE status = 'CANCELLED')}$ | Direct indicator of marketplace operational failure, customer friction, and lost GMV opportunities. |
| **5. Average Order Value (AOV)** | Average monetary value (before discounts and delivery fees) of items purchased across all completed orders. | $\frac{\sum \text{Gross Merchandise Value (GMV)}}{\text{Completed Orders}}$ | Critical for evaluating consumer purchasing power, menu pricing strategies, and upselling effectiveness. |
| **6. Average Basket Size** | Average physical count of individual food items or add-on side dishes included within a single completed order. | $\frac{\sum \text{Total Menu Items Sold}}{\text{Completed Orders}}$ | Measures menu cross-selling success, bundle promotional effectiveness, and family/group dining trends. |
| **7. Revenue Growth (YoY / MoM)** | Percentage change in net platform revenue over a specific comparative time period (Year-over-Year or Month-over-Month). | $\frac{\text{Revenue}_{t} - \text{Revenue}_{t-1}}{\text{Revenue}_{t-1}} \times 100$ | Essential metric tracked by executive leadership and investors to gauge corporate expansion pace. |
| **8. Customer Retention Rate** | Percentage of active customers within a given cohort who return to place at least one completed order in a subsequent time period (e.g., 30-day). | $\frac{\text{COUNT(Retained Customers in Period } t\text{)}}{\text{COUNT(Active Customers in Base Period } t-1\text{)}} \times 100$ | The single most predictive indicator of long-term product-market fit, CAC recovery, and marketplace sustainability. |
| **9. Repeat Customer Rate** | Percentage of unique active consumers who have placed 2 or more completed orders within a defined monthly reporting window. | $\frac{\text{COUNT(Customers with }\ge 2\text{ Orders in Month)}}{\text{COUNT(Total Active Customers in Month)}} \times 100$ | Measures customer habituation, platform loyalty, and reliance on on-demand food delivery services. |
| **10. Customer Lifetime Value (CLV / LTV)** | Total projected net profit margin contributed by a consumer across their entire active relationship lifespan on the platform. | $\text{Average Margin per Order} \times \text{Monthly Order Frequency} \times \text{Average Customer Lifespan (Months)}$ | Dictates the maximum allowable Customer Acquisition Cost (CAC) and guides VIP loyalty program budgeting. |
| **11. Delivery Time (Average & P90)** | Total elapsed duration from the exact timestamp a consumer submits an order to the timestamp the courier marks drop-off complete. | $\text{Dropoff Timestamp} - \text{Order Placement Timestamp}$ *(Evaluated at Mean, Median, and P90)* | Core logistics metric directly driving customer satisfaction, support ticket volume, and retention. |
| **12. Late Delivery Rate** | Percentage of completed orders where actual delivery duration exceeds the initial estimated arrival time (`ETA`) displayed to the user by $>5$ minutes. | $\frac{\text{COUNT(Completed Orders WHERE Duration } > \text{Target SLA)}}{\text{Total Completed Orders}} \times 100$ | Isolates operational SLA breaches, guiding courier dispatch adjustments and regional general manager reviews. |
| **13. Order Completion Rate** | Percentage of total gross orders placed that successfully result in a completed, fulfilled delivery. | $\frac{\text{Completed Orders}}{\text{Gross Orders Placed}} \times 100$ | High-level operational liquidity metric indicating how well the platform converts demand into fulfilled supply. |
| **14. Customer Rating** | Average numeric score (`1.0 - 5.0` stars) submitted by consumers post-delivery evaluating overall satisfaction with order accuracy and speed. | $\frac{\sum \text{Consumer Order Ratings}}{\text{COUNT(Rated Orders)}}$ | Direct voice-of-customer metric reflecting platform reliability, food quality, and courier professionalism. |
| **15. Restaurant Rating** | Average numeric score (`1.0 - 5.0` stars) assigned specifically to merchant partners evaluating food taste, portion size, and packaging quality. | $\frac{\sum \text{Restaurant-Specific Ratings}}{\text{COUNT(Rated Restaurant Orders)}}$ | Used to rank merchants in in-app search algorithms, identify quality decline, and enforce partner tiering. |
| **16. Top Menu / Best-Selling Items** | Ranking of individual food menu items and cuisine categories generated by total unit volume sold and cumulative GMV contribution. | $\text{SUM(Quantity Sold) and SUM(Item Revenue) Grouped by item\_id}$ | Enables data-driven merchant upselling, homepage promotional banners, and regional cuisine expansion planning. |
| **17. Worst Menu / Underperforming Items** | Ranking of menu items characterized by low sales volume, high customer complaint ratios, or frequent stockout cancellations. | $\text{Bottom 5\% Volume OR High Dispute Ratio Grouped by item\_id}$ | Guides restaurant operations teams in advising merchants on menu pruning and inventory rationalization. |
| **18. Voucher Usage Rate** | Percentage of completed orders where a consumer successfully applied a promotional discount code, voucher, or free-delivery coupon. | $\frac{\text{COUNT(Completed Orders with Discount applied)}}{\text{Total Completed Orders}} \times 100$ | Measures consumer price sensitivity and overall platform reliance on promotional subsidies to drive order volume. |
| **19. Discount / Promotional Cost** | Total financial dollar amount subsidized by the platform and/or merchant partners via discount vouchers across all orders. | $\sum \text{Monetary Discount Amount per Order}$ | Critical financial line item tracked to ensure promotional spend stays within budgeted CAC and retention limits. |
| **20. Profit Margin (Net Platform Margin)** | Net operating margin percentage earned by the platform per order after deducting promotional subsidies, payment fees, and driver incentives. | $\frac{\text{Net Platform Revenue} - \text{Variable Operating Costs}}{\text{Gross Merchandise Value (GMV)}} \times 100$ | Ultimate test of unit economic viability; determines whether the platform makes or loses money on each delivery. |
| **21. Peak Hour Volume** | Distribution of gross and completed order counts across individual 60-minute blocks throughout a 24-hour day (`00:00 - 23:59`). | $\text{COUNT(order\_id) Grouped by EXTRACT(HOUR FROM order\_time)}$ | Identifies exact lunch (`11:00-14:00`) and dinner (`17:00-21:00`) surges to dynamically adjust courier dispatch supply. |
| **22. Peak Day Volume** | Distribution of order volume across the 7 days of the week (`Monday - Sunday`) to identify weekly demand seasonality patterns. | $\text{COUNT(order\_id) Grouped by EXTRACT(DAYOFWEEK FROM order\_time)}$ | Used by operations to schedule weekend courier surge bonuses and guide merchant inventory stocking schedules. |
| **23. Monthly Growth (MoM)** | Percentage change in core business metrics (`GMV`, `Orders`, `Active Users`) from one calendar month to the immediately preceding month. | $\frac{\text{Metric}_{\text{Month } M} - \text{Metric}_{\text{Month } M-1}}{\text{Metric}_{\text{Month } M-1}} \times 100$ | Standard operational benchmarking metric for evaluating monthly growth trajectory and seasonal performance. |
| **24. Quarterly Growth (QoQ)** | Percentage change in core business metrics across consecutive fiscal quarters (`Q1 -> Q2 -> Q3 -> Q4`). | $\frac{\text{Metric}_{\text{Quarter } Q} - \text{Metric}_{\text{Quarter } Q-1}}{\text{Metric}_{\text{Quarter } Q-1}} \times 100$ | Executive reporting metric utilized in quarterly business reviews (QBRs) and corporate board presentations. |
| **25. City Performance (Geographic Share)** | Comparative breakdown of GMV, order volume, and net profit contribution across distinct metropolitan cities and geographic regions. | $\frac{\text{GMV}_{\text{City } i}}{\sum \text{GMV}_{\text{Total Platform}}} \times 100$ | Highlights mature profit-generating cities versus investment-heavy expansion regions to guide budget allocation. |
| **26. Branch / Kitchen Performance** | Comparative operational efficiency score of individual restaurant branches or cloud kitchens based on order throughput and prep times. | $\text{Weighted Score of Order Volume, Prep Speed, and Rating per branch\_id}$ | Allows restaurant chains to benchmark internal branch efficiency and isolate underperforming franchise locations. |

---

## 7. Business Questions (50+ Analytical Queries)

The analytics platform is architected to provide immediate, data-backed answers to the following **50 prioritized business questions** structured by operational domain:

### Category A: Sales, Revenue & Order Economics (Questions 1 - 10)
1. Which top 5 metropolitan cities generate the highest total Gross Merchandise Value (GMV) and net platform revenue?
2. What is the daily and weekly Average Order Value (AOV) across different customer tiers (e.g., Casual vs. VIP Subscribers)?
3. How does Average Basket Size vary between weekday lunch orders versus weekend family dinner orders?
4. What is the net platform profit margin percentage across distinct geographic operating zones after factoring in courier subsidies?
5. Which specific hours of the day (`00:00 - 23:59`) yield the highest total GMV, and what is the revenue contribution of late-night (`22:00 - 03:00`) orders?
6. What is the exact Month-over-Month (MoM) and Quarter-over-Quarter (QoQ) growth rate of completed orders across mature versus expansion cities?
7. How does the imposition of small-order delivery surcharges impact top-of-funnel checkout conversion rates?
8. What percentage of total platform GMV is derived from corporate/business lunch orders versus individual consumer orders?
9. Which specific payment methods (`Credit Card`, `E-Wallet`, `Cash on Delivery`) show the highest transaction failure rates during checkout?
10. What is the average net revenue generated per active restaurant partner across different city districts?

### Category B: Restaurant & Merchant Performance (Questions 11 - 20)
11. Which top 50 restaurant partners contribute the highest overall GMV and repeat order volume across the platform?
12. Which specific cuisine categories (`Fast Food`, `Asian`, `Healthy/Salads`, `Beverages/Desserts`) drive the highest sales velocity during weekday lunches?
13. What are the top 20 best-selling individual menu items across the entire platform, and what is their average price point?
14. Which specific restaurant branches exhibit the longest average food preparation times (`Merchant Prep SLA Breaches`)?
15. What is the correlation between a restaurant's average food preparation time variance and their overall customer star rating?
16. Which merchants experience the highest order cancellation rates due to kitchen inventory out-of-stocks or capacity timeouts?
17. How does participating in platform-sponsored promotional campaigns (`e.g., 20% Off Menu`) impact a merchant's daily order throughput and net earnings?
18. Which bottom 10% of menu items (`Worst Menu`) generate the highest customer dispute ratios or negative quality feedback?
19. What is the average order acceptance delay (time taken for a merchant to accept a pending order on their POS tablet) across different restaurant tiers?
20. How does the performance of cloud kitchen hubs compare to traditional dine-in restaurant branches in terms of order fulfillment speed?

### Category C: Customer Behavior, Retention & Cohort Dynamics (Questions 21 - 30)
21. What is the 30-day, 60-day, and 90-day retention rate of newly acquired customer cohorts across different acquisition channels?
22. How many completed orders must a newly acquired customer place within their first 14 days to achieve a `>80%` probability of long-term retention?
23. What percentage of active monthly consumers are classified as "Repeat Customers" (`>=2 orders/month`) versus one-time buyers?
24. What is the average Customer Lifetime Value (CLV) of users who subscribe to the platform's monthly zero-delivery-fee membership program?
25. Which specific customer segments (RFM groups: `Champions`, `At-Risk`, `Hibernating`) show the highest month-over-month churn rates?
26. What exact sequence of operational events (`e.g., 2 consecutive late deliveries`) most frequently precedes a customer's permanent churn?
27. How does consumer ordering frequency change when a user relocates from a dense urban center to a suburban residential zone?
28. What percentage of active users exclusively order from a single cuisine category versus exploring diverse restaurant options across the app?
29. What is the average time gap (in days) between a customer's 1st completed order and their 2nd completed order?
30. How does customer star rating submission rate correlate with actual delivery duration and food temperature satisfaction?

### Category D: Logistics, Delivery Speed & Operations (Questions 31 - 41)
31. What is the platform-wide average, median (`P50`), and 90th percentile (`P90`) end-to-end delivery duration from order submission to drop-off?
32. Which specific operational phase (`Order Acceptance -> Kitchen Prep -> Driver Assignment -> Transit`) represents the largest time bottleneck during dinner rush?
33. Which urban commercial zones experience the highest percentage of unassigned orders due to localized courier supply shortages?
34. What is the exact breakdown of order cancellations initiated by consumers (`%`), merchants (`%`), and courier drivers (`%`) across each city?
35. How long do drivers wait outside restaurant pickup points on average before food is marked ready by the kitchen (`Courier Idle Waiting Time`)?
36. What percentage of completed orders breach the target delivery SLA (`>45 minutes`), and what is the primary underlying root cause?
37. How does adverse weather (e.g., heavy monsoon rain) impact driver dispatch acceptance rates and total delivery duration across affected districts?
38. What is the average active courier fleet utilization rate (`Busy Minutes / Total Online Minutes`) during peak versus off-peak hours?
39. Which delivery driver-partners maintain the highest order completion rates and customer star ratings within their assigned zones?
40. What is the financial cost of late delivery customer compensation vouchers issued per month across each operating branch?
41. How does the implementation of batched/bundled order dispatching (`1 driver picking up 2 nearby orders`) impact individual order delivery times?

### Category E: Marketing, Vouchers & Promotional Efficiency (Questions 42 - 50)
42. What percentage of total daily completed orders utilize a promotional discount code, voucher, or free-delivery coupon?
43. Which specific marketing campaigns (`First-Time User Promo` vs. `Weekend Flash Sale`) generate the highest incremental GMV lift per dollar subsidized?
44. What is the exact financial dollar amount of promotional subsidies expended per month, and what is the discount-to-GMV percentage by city?
45. How many orders applying discount vouchers represent true organic acquisition versus cannibalizing repeat orders from habituated full-price users?
46. What is the churn rate of customers whose first order was heavily discounted (`>50% off`) compared to customers acquired via organic discovery?
47. Which specific promotional voucher codes exhibit high rates of multi-account abuse or synthetic referral exploitation?
48. What is the net ROI and customer retention impact of offering restaurant-funded discounts versus platform-funded free delivery subsidies?
49. How effective are push notification campaigns triggered during rainy weather in driving immediate order surges (`Impulse Conversion Rate`)?
50. What is the Customer Acquisition Cost (CAC) across different digital ad channels (`Social Media`, `Search`, `Influencer Partnerships`), and how quickly is CAC recovered via gross margin?

---

## 8. Dashboard Requirements

To democratize insights across all departments, the BI platform requires the development of **6 specialized, interactive Google Looker Studio dashboards**. All dashboards must connect directly to optimized BigQuery analytical views (`sql/analytics/`).

```mermaid
graph LR
    BQ[(Google BigQuery Warehouse)] --> D1[1. Executive Dashboard]
    BQ --> D2[2. Sales Dashboard]
    BQ --> D3[3. Customer Dashboard]
    BQ --> D4[4. Operations Dashboard]
    BQ --> D5[5. Restaurant Dashboard]
    BQ --> D6[6. Marketing Dashboard]
```

### 8.1 Executive Dashboard
- **Purpose:** Provides C-suite leadership and regional general managers with an immediate, high-level snapshot of overall platform health, top-line growth, unit profitability, and macro operational risks.
- **Key KPIs Displayed:**
  - `Gross Merchandise Value (GMV)` & `Net Platform Revenue`
  - `Total Orders Placed` vs. `Completed Orders` vs. `Cancelled Orders`
  - `Net Platform Profit Margin (%)`
  - `30-Day Customer Retention Rate`
  - `P90 Delivery Duration SLA Compliance (%)`
- **Visual Charts & Visualizations:**
  - **KPI Summary Scorecards:** Big number cards with MoM/YoY trend indicators (`+% / -%`).
  - **GMV & Revenue Trend Line Chart:** Daily/weekly revenue trajectory comparing current period against prior year.
  - **Order Status Donut Chart:** Visual breakdown of completed vs. cancelled orders (by cancellation initiator).
  - **Geographic Revenue Share Bar Chart:** Top 10 cities ranked by GMV contribution.
- **Interactive Filters:** `Date Range Picker`, `Country / City Selector`, `Business Unit / Brand Selector`.
- **Target Users:** CEO, COO, CFO, VP of Growth, Regional General Managers.

### 8.2 Sales & Financial Performance Dashboard
- **Purpose:** Enables finance managers and sales directors to track detailed revenue economics, average basket sizes, payment methods, and margin contributions across cities and restaurant tiers.
- **Key KPIs Displayed:**
  - `Net Revenue` & `Gross Profit Margin`
  - `Average Order Value (AOV)` & `Average Basket Size`
  - `Revenue Growth (MoM / QoQ)`
  - `Payment Gateway Fee Totals` & `COD Discrepancy Rate`
- **Visual Charts & Visualizations:**
  - **AOV Distribution Histogram:** Spread of order values highlighting low-basket vs. premium dining orders.
  - **Revenue by Payment Method Pie Chart:** Share of GMV via Credit Card, E-Wallet, and Cash-on-Delivery.
  - **City-Level Unit Economics Table:** Data grid displaying GMV, Delivery Fees, Subsidies, and Net Margin per city.
  - **Day-of-Week / Hour-of-Day Revenue Heatmap:** Matrix identifying peak revenue-generating time slots.
- **Interactive Filters:** `Date Range`, `City / District`, `Payment Method`, `Merchant Tier (Key Account vs. Independent)`.
- **Target Users:** Finance Managers, Accounting Leads, Sales Directors, Strategy Analysts.

### 8.3 Customer Behavior & Cohort Dashboard
- **Purpose:** Deep-dives into consumer purchasing habits, cohort retention curves, order frequency, CLV progression, and churn risk segmentation.
- **Key KPIs Displayed:**
  - `Active Monthly Consumers (MAU)` & `New Users Acquired`
  - `Customer Retention Rate (14d, 30d, 60d, 90d)`
  - `Repeat Customer Rate (%)`
  - `Average Customer Lifetime Value (CLV)`
  - `RFM Churn Risk Score`
- **Visual Charts & Visualizations:**
  - **Cohort Retention Triangular Heatmap:** Monthly acquisition cohorts tracked over time showing retention decay curves.
  - **Order Frequency Distribution Bar Chart:** Breakdown of users placing 1 order, 2-3 orders, 4-5 orders, and 6+ orders per month.
  - **RFM Segment Bubble Chart:** Visualizing customer clusters (`Champions`, `Loyalist`, `At-Risk`, `Lost`) by Recency vs. Monetary spend.
  - **Subscription Membership Conversion Funnel:** Step-by-step conversion rates from free app users to paid monthly subscribers.
- **Interactive Filters:** `Acquisition Month / Year`, `Acquisition Channel`, `Customer Tier (Subscriber vs. Free)`, `City`.
- **Target Users:** Marketing Managers, CRM & Retention Leads, Growth Analysts, Product Managers.

### 8.4 Operations & Logistics Dashboard
- **Purpose:** Serves as the real-time operational command center for logistics managers to monitor courier dispatch speed, pickup queues, SLA compliance, and traffic bottlenecks.
- **Key KPIs Displayed:**
  - `Average & P90 Total Delivery Duration`
  - `Order Acceptance & Driver Assignment Delay (Minutes)`
  - `Courier Idle Waiting Time at Restaurants`
  - `Late Delivery Rate (%)` & `SLA Compliance Rate (%)`
  - `Active Courier Utilization Rate (%)`
- **Visual Charts & Visualizations:**
  - **End-to-End Delivery Time Decomposition Stacked Bar Chart:** Breaking down duration into `Order Acceptance`, `Kitchen Prep`, `Driver Assignment`, `Driver Pickup Wait`, and `Transit to Dropoff`.
  - **Hourly Peak Congestion Line Chart:** Tracking average delivery times during 11:00-14:00 lunch and 17:00-21:00 dinner rushes.
  - **Geographic SLA Breach Map:** Spatial representation pinning urban districts with the highest concentration of late deliveries (`>45 min`).
  - **Cancellation Root Cause Bar Chart:** Categorizing cancellations by `Driver Unassigned`, `Restaurant Prep Timeout`, and `Customer Abort`.
- **Interactive Filters:** `Date / Time Window`, `City / Commercial District`, `Weather Condition Flag`, `Courier Vehicle Type`.
- **Target Users:** Operations Managers, Logistics Dispatch Engineers, City Operations Leads, Customer Support Managers.

### 8.5 Restaurant & Merchant Performance Dashboard
- **Purpose:** Provides the restaurant partnerships team with comprehensive visibility into merchant sales velocity, kitchen readiness, quality ratings, and cuisine trends.
- **Key KPIs Displayed:**
  - `Merchant GMV` & `Completed Order Volume per Restaurant`
  - `Top & Worst Performing Menu Items`
  - `Average Merchant Preparation Time & Variance`
  - `Restaurant Star Rating (1-5 Stars)`
  - `Merchant-Initiated Cancellation Rate (%)`
- **Visual Charts & Visualizations:**
  - **Top 20 Cuisine Categories Bar Chart:** Ranking cuisines by total revenue and order volume.
  - **Merchant Performance Scatter Plot:** Mapping `Prep Time Speed (X-axis)` against `Customer Star Rating (Y-axis)` to isolate underperforming outlets.
  - **Menu Item Velocity Data Grid:** Drill-down table showing specific item sales counts, revenue, and customer dispute ratios.
  - **Branch Performance Comparison Chart:** Side-by-side benchmarking of individual branches across multi-outlet restaurant chains.
- **Interactive Filters:** `Date Range`, `Cuisine Category`, `Restaurant Chain Name`, `City / District`, `Merchant Star Rating Tier`.
- **Target Users:** Restaurant Partnerships Team, Account Managers, Cloud Kitchen Leads, Quality Assurance Analysts.

### 8.6 Marketing Campaign & Voucher Dashboard
- **Purpose:** Tracks the exact ROI, redemption rates, incremental revenue lift, and financial cost of promotional vouchers and acquisition campaigns.
- **Key KPIs Displayed:**
  - `Voucher Usage Rate (%)` & `Total Promotional Subsidy Spend ($)`
  - `Net Campaign ROI & Incremental GMV Lift`
  - `Promo Code Redemption Count`
  - `Customer Acquisition Cost (CAC)` across paid channels
  - `Voucher Abuse & Synthetic Account Ratio (%)`
- **Visual Charts & Visualizations:**
  - **Subsidy Spend vs. Incremental GMV Dual-Axis Chart:** Comparing promotional expenditure against net revenue generated per campaign.
  - **Voucher Redemption Breakdown Pie Chart:** Share of redemptions across `First-Time User Discount`, `Free Delivery Coupon`, and `Merchant Flash Sale`.
  - **Promo Cannibalization Bar Chart:** Isolating orders from new users versus existing habituated users utilizing discount vouchers.
  - **Identified Voucher Abuse Table:** Data grid listing suspicious promo redemptions flagged for rapid fraud mitigation.
- **Interactive Filters:** `Campaign Name / Promo Code`, `Date Range`, `City`, `Voucher Funding Source (Platform vs. Merchant)`.
- **Target Users:** Chief Marketing Officer (CMO), Performance Marketing Managers, Budget Analysts, Fraud & Risk Analysts.

---

## 9. Reporting Requirements

To complement interactive dashboards with automated, push-based executive updates, the analytics engineering pipeline must orchestrate and distribute **5 recurring automated report schedules**:

| Report Type | Frequency & Schedule | Target Recipients | Core Content & Metrics Included | Delivery Channel |
| :--- | :--- | :--- | :--- | :--- |
| **1. Daily Operational Snapshot** | Every morning at **07:00 AM** (covering `D-1` 24h performance). | COO, Operations Leads, City General Managers, Support Leads. | Total Orders, Completed Orders, Cancelled Orders (`%`), GMV, Net Revenue, `P90` Delivery SLA Compliance, Peak-Hour Driver Shortfall Districts, Daily Active Couriers. | Automated Slack / Microsoft Teams Alert & PDF Email Attachment. |
| **2. Weekly Business Performance Review** | Every **Monday at 08:30 AM** (covering prior calendar week `Mon-Sun`). | CEO, Executive Team, Marketing Leads, Finance Managers. | WoW (Week-over-Week) GMV Growth, AOV Trends, Total Voucher Subsidy Spend, Top 5 & Bottom 5 City Performance, Weekly New User Acquisition vs. 7-Day Cohort Retention. | Executive Email Summary with direct Looker Studio deep-link. |
| **3. Monthly Comprehensive & Financial Pack** | **1st Business Day of each Month** (covering prior full calendar month). | C-Suite, Finance Director, Accounting Team, Brand Partnership Leads. | MoM GMV & Revenue Growth, Blended Unit Profit Margin per Order, Full Cohort Retention Matrix, Merchant Commission Totals, Driver Payout Reconciliation, CAC Recovery Rate. | Formal PDF Report Export & BigQuery Financial Data Mart CSV Dump. |
| **4. Quarterly Business Review (QBR) Deck** | **5th Business Day following Quarter End (`Q1, Q2, Q3, Q4`)**. | Corporate Board of Directors, C-Suite, Investors, Regional VPs. | QoQ and YoY Macro Strategic Growth, Customer Lifetime Value (`CLV`) vs. `CAC` Trends, Market Share Estimation by City, Strategic Roadmap Progress, Long-Term Unit Margin Expansion. | Presentation Slide Deck (`.pptx` / PDF) generated from BI summaries. |
| **5. Executive Emergency Alerts (Real-Time)** | **Triggered Asynchronously** upon threshold breach (e.g., SLA drop or Cancellation surge). | COO, VP of Engineering, Logistics Leads, On-Call Operations Engineers. | Immediate alerts triggered when real-time platform metrics breach safety SLAs (e.g., `City Cancellation Rate > 12% for 30 consecutive minutes` OR `Payment Gateway Failure > 5%`). | High-Priority Slack / PagerDuty / SMS Instant Notification. |

---

## 10. Future Improvements & ML Roadmap

While Phase 1 focuses on robust SQL data warehousing and BI dashboards, the long-term architecture roadmap incorporates **8 advanced analytics and Machine Learning (ML)** capabilities to transform the platform into a predictive intelligence engine:

### 1. Advanced Demand & Order Volume Forecasting
- **Description:** Deploy time-series forecasting models (`Prophet`, `ARIMA`, or `BigQuery ML ARIMA_PLUS`) predicting hourly order volume by specific city district up to 7 days in advance.
- **Business Value:** Enables proactive courier fleet surge pricing and shift scheduling, eliminating peak-hour driver shortages before they occur.

### 2. Behavioral Customer Segmentation & Dynamic LTV Modeling
- **Description:** Implement unsupervised K-Means clustering in Python/BigQuery to dynamically group users based on deep ordering habits (`Cuisine Preference`, `Time of Day`, `Price Sensitivity`).
- **Business Value:** Replaces static RFM rules with dynamic segmentation, enabling hyper-personalized push notifications and tailored loyalty perks.

### 3. AI-Powered Personalized Cuisine & Menu Recommendation Engine
- **Description:** Build collaborative filtering and neural matrix factorization recommendation algorithms integrated directly into the consumer mobile app homepage.
- **Business Value:** Shortens consumer discovery time, boosts Average Basket Size (AOV) via smart add-on suggestions (`e.g., suggesting garlic bread with pasta orders`), and lifts conversion rates.

### 4. Real-Time Predictive Kitchen Preparation Duration (`Prep-Time ML`)
- **Description:** Train gradient boosting models (`XGBoost` / `LightGBM`) leveraging real-time restaurant POS queue length, item complexity, and historical prep variance to predict exact order readiness timestamps.
- **Business Value:** Optimizes courier dispatching so drivers arrive precisely when food is bagged, eliminating driver idle waiting time and improving food delivery freshness.

### 5. Merchant Inventory Stockout Prediction & Kitchen Load Balancing
- **Description:** Develop predictive inventory depletion models alerting cloud kitchens and key account restaurants when ingredient stocks (`e.g., burger patties or sushi rice`) approach critical thresholds during peak surges.
- **Business Value:** Prevents sudden mid-rush order cancellations and allows platform algorithms to temporarily throttle order intake for overloaded kitchens (`Automated Load Balancing`).

### 6. Granular Driver Performance & Safety Telematics Analytics
- **Description:** Analyze courier GPS telemetry data (`acceleration, harsh braking, route deviation`) stored in BigQuery GIS tables to calculate individual driver efficiency and safety scores.
- **Business Value:** Rewards high-performing couriers with priority dispatch incentives while identifying drivers requiring safety retraining or navigation support.

### 7. Multi-Touch Marketing Attribution & Promotional Optimization
- **Description:** Move beyond basic last-click attribution by implementing Markov Chain or Shapley Value multi-touch attribution models across digital ad touchpoints.
- **Business Value:** Accurately attributes user acquisition across complex conversion paths (`Social Ad -> Influencer Link -> App Download -> First Order`), optimizing digital ad budget deployment.

### 8. End-to-End Machine Learning Pipeline Integration (`MLOps`)
- **Description:** Integrate Google Vertex AI and BigQuery ML directly into our daily `src/` engineering pipelines with automated model re-training, feature stores, and drift monitoring.
- **Business Value:** Establishes a seamless, enterprise-grade MLOps ecosystem where predictive insights flow automatically into Looker Studio dashboards and live operational dispatch engines without manual engineering intervention.
