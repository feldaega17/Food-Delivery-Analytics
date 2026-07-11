# Master Dashboard Filter & Interaction Guide
**Project:** Food Delivery Business Analytics Platform (Hangry / GrabFood / GoFood Simulation)  
**Document Reference:** `dashboard/dashboard_filters.md`  
**Target Platform:** Google Looker Studio (`Global Controls` & `Report-Level Filters`)  
**Author:** Senior Business Intelligence Developer & BI Engineering Team  

---

## 1. Global Filter Bar Architecture & Placement

To ensure multi-dimensional exploration across all 7 dashboard pages without forcing executives to re-select filters when switching tabs, Looker Studio must implement a **Report-Level Sticky Global Filter Bar** across the top of every page.

### 1.1 Filter Bar Container Specifications
- **Placement Coordinates:** `X: 0px, Y: 0px` across all pages (`Fixed to top of canvas`).
- **Container Dimensions:** `Width: 1440px, Height: 64px`.
- **Background Styling:** Dark Slate (`#1E293B`) with a bottom divider border (`#334155, 1px solid`).
- **Control Layout:** Horizontal flex grid containing 10 interactive controls plus a Reset Action button.

---

## 2. Complete Catalog of Interactive Filter Controls

| Control Order | Filter Field Name | BigQuery Field Mapped | Looker Studio Control Type | Default Selection | Cascading Behavior & Visual Interaction |
| :---: | :--- | :--- | :--- | :--- | :--- |
| **1** | **Date Range** | `order_timestamp` / `dashboard_date` | Advanced Date Range Picker | `Last 30 Days` (Options for MTD, YTD, Custom) | Master temporal filter controlling all time-series trends, MoM growth badges, and volume scorecards across all pages. |
| **2** | **Province** | `branch_province` (`dim_branches`) | Dropdown List (Multi-Select) | `All (`No selection`)` | **Parent Geographic Filter:** Selecting a Province (`e.g., DKI Jakarta`) instantly filters the City dropdown list below to only cities in that province. |
| **3** | **Operating City** | `branch_city` (`dim_branches`) | Dropdown List (Multi-Select + Search) | `All (`No selection`)` | **Child Geographic Filter:** Slices all regional scorecards, branch tables, driver metrics, and map visuals (`e.g., Jakarta Core vs Surabaya`). |
| **4** | **Parent Corporate Brand** | `corporate_brand` (`dim_restaurants`) | Dropdown List (Multi-Select + Search) | `All (`No selection`)` | **Parent Merchant Filter:** Selecting a corporate brand (`e.g., Ayam Geprek Hangry Group`) instantly filters the physical Branch Kitchen dropdown list below. |
| **5** | **Physical Outlet (`Branch`)** | `branch_name` (`dim_branches`) | Dropdown List (Multi-Select + Search) | `All (`No selection`)` | **Child Merchant Filter:** Isolates all metrics to a specific physical kitchen branch (`e.g., Ayam Geprek Hangry - SCBD Cloud Kitchen`). |
| **6** | **Culinary Category** | `category` (`dim_menus`) | Dropdown List (Multi-Select) | `All (`No selection`)` | Filters menu SKU tables, category sales contribution charts, and kitchen prep complexity views (`e.g., Chicken, Rice Bowl, Coffee`). |
| **7** | **Membership Tier** | `membership` (`dim_customers`) | Button Bar / Toggle (`Single or Multi`) | `All (`FREE_USER & VIP_SUBSCRIBER`)` | Slices all customer CLV, AOV, voucher usage, and free delivery subsidy charts (`BR-005 / BR-006`). |
| **8** | **Payment Method** | `payment_method` (`fact_orders`) | Dropdown List (Multi-Select) | `All (`No selection`)` | Filters transaction volume, GMV share, and payment failure cancellation charts (`GoPay/OVO, Credit Card, COD`). |
| **9** | **Promotion Campaign** | `campaign_name` (`dim_promotions`) | Dropdown List + Search Box | `All (`No selection`)` | Filters marketing ROI scorecards and discount burn charts (`e.g., Payday Flash Sale 25% Off`). |
| **10** | **Weather Condition** | `weather` (`fact_orders`) | Button Bar (`CLEAR, RAIN, MONSOON`) | `All (`No selection`)` | Essential for COO logistics debugging: slices fulfillment SLA curves and driver cancellation rates (`BR-096`). |
| **11** | **Holiday Window Flag** | `holiday / ramadan` (`dim_calendar`) | Boolean Toggle Button (`TRUE/FALSE`) | `All (`No selection`)` | Isolates public holidays or Ramadan fasting windows (`Sahur & Iftar shifts`) (`BR-071 / BR-076`). |
| **12** | **Reset Controls** | `Looker Studio Action Button` | Action Button (`Icon: Reload`) | `N/A` | Instantly resets all global and page-level cross-filters back to their default states with 1 click. |

---

## 3. Cascading Hierarchy & Cross-Filtering Interaction Matrix

To replicate a real-world enterprise application experience (`Hangry / GrabFood`), the dashboard enforces strict **Cascading Filter Dependencies** and chart-level **Cross-Filtering**.

### 3.1 Cascading Filter Hierarchy Rules
1. **Geographic Cascading (`Province -> City -> Branch Kitchen`):**
   - If a user selects `Jawa Timur` in the **Province** control, the **Operating City** control automatically filters its dropdown items to `Surabaya Core, Surabaya Pinggiran, Malang`.
   - If `Surabaya Core` is subsequently selected, the **Physical Outlet** dropdown automatically hides all Jakarta/Bandung branches, presenting only the 88 kitchens operating inside Surabaya Core.
2. **Merchant Cascading (`Parent Brand -> Branch Kitchen -> Menu SKU`):**
   - If a user selects `Kopi Hangry Group` in the **Parent Corporate Brand** control, the **Physical Outlet** dropdown filters to show only Kopi Hangry outlets, and the **Culinary Category** control automatically restricts itself to `Coffee, Beverage, Snack, Dessert`.

### 3.2 Chart-to-Chart Cross-Filtering Interaction Matrix

In Looker Studio, every chart on a page must have **Cross-filtering (`Interactions -> Apply filter`) enabled**. Here is what happens when executives interact with specific charts:

| Trigger Interaction (`User Action in Looker Studio`) | Source Chart & Page | Affected Target Charts Across the Page | Immediate Analytical Insight / Debugging Result |
| :--- | :--- | :--- | :--- |
| **Click `Surabaya Core` row in the Geographic Zone Table** | **Page 1 (Executive)** -> `Chart 1.3` | Topline KPI Scorecards (`GMV, Orders, AOV, SLAs`), Order Status Funnel (`Chart 1.2`), and Donut Cohort (`Chart 1.4`). | Instantly reveals that Surabaya Core operates at an `89.2% completion rate` (lower than Jakarta's `94.5%`) due to local weather. |
| **Click `Saturday` bar in Daily Revenue & Weekend Surge** | **Page 2 (Sales)** -> `Chart 2.2` | Diurnal Daypart Matrix (`Chart 2.7`), Top 25 Outlets Table (`Chart 2.4`), and Brand Split Donut (`Chart 2.5`). | Proves that during Saturday weekend surges (`+35% GMV`), Dinner peak volume (`17:30-20:30`) expands from 42% of daily sales up to `51%`. |
| **Click `At-Risk / Hibernating` slice in RFM Donut** | **Page 3 (Customer)** -> `Chart 3.4` | Win-Back Target Table (`Chart 3.6`) and Age Demographics Matrix (`Chart 3.9`). | Restricts the Win-Back table strictly to At-Risk users (`recency > 60 days`), revealing their exact preferred payment methods and cities. |
| **Click `HEAVY_MONSOON_STORM` bar in Weather Surge Chart** | **Page 4 (Delivery)** -> `Chart 4.3` | Hourly Fulfillment Curve (`Chart 4.4`), Late Root Cause Donut (`Chart 4.9`), and Power Drivers Table (`Chart 4.7`). | Slices the entire delivery page to monsoon storm intervals, isolating the exact hours (`18:00-20:00`) where driver cancellations jump `3.5x`. |
| **Click `Pure Cloud Kitchen Hub` bar in Kitchen Format Chart** | **Page 5 (Restaurant)** -> `Chart 5.5` | Top 25 Outlets Table (`Chart 5.3`), Severe SLA Breaches (`Chart 5.4`), and Commission Tier Donut (`Chart 5.7`). | Isolates all physical outlet metrics strictly to Cloud Kitchens, confirming their `3.5m faster prep time` and zero seating conflicts (`BR-015`). |
| **Click `Payday Flash Sale 25% Off` bar in ROI Leaderboard** | **Page 6 (Marketing)** -> `Chart 6.2` | Minimum Spend Upsell Plot (`Chart 6.7`) and Voucher Cannibalization Donut (`Chart 6.8`). | Proves that during Payday Flash Sales (`25th-2nd`), over `78% of orders` successfully cluster right above the `Rp 85,000` minimum spend threshold. |
| **Click `1-2 Stars Severe Dissatisfaction` bar in CSAT Chart** | **Page 7 (Root Cause)** -> `Investigation 7.2` | Late Delivery Matrix (`Investigation 7.4`) and Churn Trigger Matrix (`Investigation 7.8`). | Cross-filters all diagnostic tables on Page 7 to bad review orders, proving that **56.8 minutes fulfillment duration** is the #1 driver of 1-star ratings. |
