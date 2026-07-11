# Core Business Questions & Analytical Framework

To drive actionable decision-making across the platform, the analytics roadmap is structured around answering critical business questions categorized by functional domain. All queries inside `sql/analytics/` and visualizations in `dashboard/` directly address these items.

---

## Category 1: Consumer Growth & Order Economics
1. **Gross Merchandise Value (GMV) & Revenue Trends:**
   - What is the daily, weekly, and monthly GMV and platform net revenue across different urban operating zones?
   - How does Average Order Value (AOV) vary between weekdays and weekends across distinct customer tiers?
2. **Customer Retention & Cohort Dynamics:**
   - What is the monthly retention rate and repeat order frequency of newly acquired user cohorts?
   - At what order count milestone does a customer transition from "at-risk" to a "loyal habituated user"?
3. **Promotional Efficiency & Discount ROI:**
   - Which voucher campaigns generate the highest incremental order volume versus cannibalizing organic orders?
   - What is the net margin impact of free delivery promotions across varying basket sizes?

---

## Category 2: Logistics, Delivery Speed & SLA Compliance
4. **End-to-End Delivery Duration Breakdown:**
   - What is the average and 90th percentile (`P90`) total fulfillment time (Order Placement -> Restaurant Acceptance -> Driver Assignment -> Food Pickup -> Customer Drop-off)?
   - Which specific phase of the delivery lifecycle constitutes the primary bottleneck during peak lunch (`11:00-13:30`) and dinner (`18:00-20:30`) rushes?
5. **Driver Utilization & Assignment SLAs:**
   - What percentage of orders experience courier assignment delays exceeding 5 minutes?
   - How does courier idle waiting time at restaurant pickup points correlate with overall delivery SLA breaches?
6. **Order Cancellation Root Cause Analysis:**
   - What proportion of total orders are cancelled, and what is the distribution between user-initiated, driver-initiated, and merchant-initiated cancellations?

---

## Category 3: Restaurant & Merchant Performance
7. **Cuisine & Menu Item Popularity:**
   - Which cuisine categories and specific merchants drive the highest repeat purchase frequency and GMV contribution by geographic district?
8. **Merchant Readiness & Preparation Efficiency:**
   - Which top-100 merchants exhibit the highest order rejection rates or average food preparation time variance?
9. **Merchant Tiering & Revenue Concentration:**
   - How concentrated is platform GMV among the top 10% of "Key Account" restaurant partners versus long-tail independent merchants?
