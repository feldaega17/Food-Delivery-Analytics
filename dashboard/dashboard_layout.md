# Master Dashboard Layout & Visual Architecture Guide
**Project:** Food Delivery Business Analytics Platform (Hangry / GrabFood / GoFood Simulation)  
**Document Reference:** `dashboard/dashboard_layout.md`  
**Target Platform:** Google Looker Studio (`Canvas Specifications & Grid Coordinates`)  
**Author:** Senior Business Intelligence Developer & BI Engineering Team  

---

## 1. Canvas & Grid Technical Specifications

To ensure exact visual alignment across all 7 dashboard pages without scrolling horizontal scrollbars or cramped elements, Looker Studio must be configured with these exact **Report-Level Canvas Settings**:

- **Canvas Width:** `1440px` (Fixed width tailored for modern 1080p and 1440p executive displays).
- **Canvas Height:** `1400px` across all 7 pages (allows 4 vertical grid tiers of high-density visualizations).
- **Base Grid & Margins:**
  - **Outer Page Margins:** `16px` on Left, Right, Top, and Bottom.
  - **Grid System:** 12-Column horizontal grid (`Column width: ~104px`, `Column gap: 16px`).
  - **Row & Card Gaps:** Exactly `16px` vertical space between rows and between adjacent card containers.
- **Card Container Surface Padding:** Exactly `16px` internal padding inside every chart container card (`Border Radius: 8px`).

---

## 2. Design Tokens: Color Palette & Typography

Looker Studio must enforce this exact **Curated Executive Theme Token System** across all charts, tables, scorecards, and filters:

| Token Role | Light Mode Hex Code | Dark Mode Hex Code | Visual Application & Styling Rules |
| :--- | :---: | :---: | :--- |
| **Page Background** | `#F8FAFC` (Slate 50) | `#0F172A` (Slate 900) | Main canvas background behind all card containers. |
| **Card Container Background** | `#FFFFFF` (Pure White) | `#1E293B` (Slate 800) | Surface background for scorecards, charts, and tables (`Border radius: 8px`). |
| **Card Border / Divider** | `#E2E8F0` (Slate 200) | `#334155` (Slate 700) | Subtle `1px solid` border on all cards (`box-shadow: 0 1px 3px rgba(0,0,0,0.08)`). |
| **Primary Brand Accent** | `#1E3A8A` (Navy Blue 900) | `#3B82F6` (Blue 500) | Primary column bars, GMV area fills, active navigation tabs, and VIP series. |
| **Secondary Accent** | `#0D9488` (Teal 600) | `#14B8A6` (Teal 500) | Secondary comparison bars, Net Revenue lines, and Cloud Kitchen highlights. |
| **Success / Target Met** | `#059669` (Emerald 600) | `#10B981` (Emerald 500) | Positive MoM growth (`▲ +14.2%`), high completion (`>92%`), and fast SLAs (`<=30m`). |
| **Warning / Caution Alert** | `#D97706` (Amber 600) | `#F59E0B` (Amber 500) | Moderate SLA delays (`30-45m`), neutral CSAT (`3.0★`), and moderate voucher burns (`12-14%`). |
| **Severe Alert / SLA Breach** | `#DC2626` (Red 600) | `#EF4444` (Red 500) | Severe late deliveries (`>45m`), cancellations (`CANCELLED_*`), low CSAT (`1-2★`), and churn. |
| **Primary Typography** | `#0F172A` (Slate 900) | `#F8FAFC` (Slate 50) | Card titles, KPI primary numbers (`Font: Inter Bold 32px / 16px`). |
| **Secondary Typography** | `#475569` (Slate 600) | `#94A3B8` (Slate 400) | Axis labels, table data text, and subtitles (`Font: Inter Regular 12px / 14px`). |

---

## 3. Pixel-Exact Coordinates & Layout Blueprints across All 7 Pages

### 3.1 Page 1: Executive Overview (`1440px x 1400px`)
```
[ Y: 0px to 64px ] GLOBAL FILTER BAR (Sticky Across All Pages)
[ Y: 80px to 210px ] ROW 1: TOPLINE FINANCIAL & VOLUME SCORECARDS (6 Cards, 224px width each, 16px gaps)
+-------------------+ +-------------------+ +-------------------+ +-------------------+ +-------------------+ +-------------------+
| Card 1.1: GMV     | | Card 1.2: Net Rev | | Card 1.3: Orders  | | Card 1.4: Users   | | Card 1.5: Brands  | | Card 1.6: Outlets |
| Rp 37.47 B        | | Rp 6.82 B         | | 500,000           | | 50,000            | | 120               | | 350               |
| ▲ +14.2% MoM      | | ▲ +18.5% MoM      | | ▲ +11.8% MoM      | | ▲ +9.4% MoM       | | ▲ +4.2% MoM       | | ▲ +2.8% MoM       |
+-------------------+ +-------------------+ +-------------------+ +-------------------+ +-------------------+ +-------------------+
[ Y: 226px to 356px ] ROW 2: OPERATIONAL & SLA RELIABILITY SCORECARDS (6 Cards, 224px width each, 16px gaps)
+-------------------+ +-------------------+ +-------------------+ +-------------------+ +-------------------+ +-------------------+
| Card 1.7: AOV     | | Card 1.8: Complete| | Card 1.9: Cancel  | | Card 1.10: Delivery| | Card 1.11: CSAT   | | Card 1.12: Repeat |
| Rp 81,450         | | 93.8% [TARGET]    | | 6.2% [ALERT]      | | 31.4m [TARGET]    | | 4.58 ★ [TARGET]   | | 81.2%             |
| ▲ +2.1% MoM       | | ▲ +1.5% MoM       | | ▼ -1.2% MoM       | | ▼ -1.8m MoM       | | ▲ +0.12 ★         | | ▲ +3.4% MoM       |
+-------------------+ +-------------------+ +-------------------+ +-------------------+ +-------------------+ +-------------------+
[ Y: 372px to 800px ] ROW 3: MACRO CHRONOLOGICAL TIME-SERIES TRENDS (Height: 428px, Split 60% / 40%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Chart 1.1: Daily & Monthly GMV vs Net Revenue Trajectory (Area/Line)  | | Chart 1.2: Order Status Funnel (100% Stacked Bar) |
| [ X: 16px, Y: 372px, Width: 844px, Height: 428px ]                    | | [ X: 876px, Y: 372px, Width: 548px, Height: 428px ]|
+-----------------------------------------------------------------------+ +---------------------------------------------------+
[ Y: 816px to 1380px ] ROW 4: GEOGRAPHIC & COHORT DRILL-DOWN (Height: 564px, Split 55% / 45%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Chart 1.3: Regional & Urban Zone Scorecard (Geo-Map & Drill Table)    | | Chart 1.4: Customer Cohort Contribution by Tier   |
| [ X: 16px, Y: 816px, Width: 772px, Height: 564px ]                    | | [ X: 804px, Y: 816px, Width: 620px, Height: 564px ]|
+-----------------------------------------------------------------------+ +---------------------------------------------------+
```

---

### 3.2 Page 2: Sales Performance (`1440px x 1400px`)
```
[ Y: 0px to 64px ] GLOBAL FILTER BAR (Sticky Across All Pages)
[ Y: 80px to 480px ] ROW 1: TOPLINE REVENUE TRAJECTORY & WEEKEND SURGE AUDIT (Height: 400px, Split 55% / 45%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Chart 2.1: Monthly GMV vs Net Revenue Trajectory (Combo Column & Line)| | Chart 2.2: Daily Revenue Trajectory & Weekend Surge|
| [ X: 16px, Y: 80px, Width: 772px, Height: 400px ]                     | | [ X: 804px, Y: 80px, Width: 620px, Height: 400px ] |
+-----------------------------------------------------------------------+ +---------------------------------------------------+
[ Y: 496px to 940px ] ROW 2: GEOGRAPHIC PARETO & PHYSICAL OUTLET LEADERBOARD (Height: 444px, Split 45% / 55%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Chart 2.3: Geographic GMV Pareto Distribution (Horizontal Bar/Line)   | | Chart 2.4: Top 25 Physical Outlets by GMV & Margin |
| [ X: 16px, Y: 496px, Width: 620px, Height: 444px ]                    | | [ X: 652px, Y: 496px, Width: 772px, Height: 444px ]|
+-----------------------------------------------------------------------+ +---------------------------------------------------+
[ Y: 956px to 1380px ] ROW 3: MENU SKUS, DIURNAL DAYPARTS & PAYDAY SURGES (Height: 424px, 3 Columns)
+----------------------------------------------+ +----------------------------------------------+ +---------------------------+
| Chart 2.6: Hero Menu SKU Sales Leaderboard   | | Chart 2.7: Diurnal Daypart Matrix (Meal Time)| | Chart 2.8: Payday Surge   |
| [ X: 16px, Y: 956px, W: 492px, H: 424px ]    | | [ X: 524px, Y: 956px, W: 492px, H: 424px ]   | | [ X: 1032px, W: 392px ]   |
+----------------------------------------------+ +----------------------------------------------+ +---------------------------+
```

---

### 3.3 Page 3: Customer Analytics (`1440px x 1400px`)
```
[ Y: 0px to 64px ] GLOBAL FILTER BAR (Sticky Across All Pages)
[ Y: 80px to 480px ] ROW 1: COHORT EVOLUTION & HABITUATION MILESTONE (`BR-086`) (Height: 400px, Split 50% / 50%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Chart 3.1: New vs Returning Customer Monthly GMV Contribution         | | Chart 3.2: Order Frequency Distribution (Habit)   |
| [ X: 16px, Y: 80px, Width: 696px, Height: 400px ]                     | | [ X: 728px, Y: 80px, Width: 696px, Height: 400px ] |
+-----------------------------------------------------------------------+ +---------------------------------------------------+
[ Y: 496px to 940px ] ROW 2: CLV & RFM BEHAVIORAL SEGMENTATION SCORECARD (`BR-003`) (Height: 444px, Split 45% / 55%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Chart 3.3: CLV by Acquisition Channel & Membership Tier               | | Chart 3.4: 5-Tier RFM Behavioral Segmentation     |
| [ X: 16px, Y: 496px, Width: 620px, Height: 444px ]                    | | [ X: 652px, Y: 496px, Width: 772px, Height: 444px ]|
+-----------------------------------------------------------------------+ +---------------------------------------------------+
[ Y: 956px to 1380px ] ROW 3: POWER USERS, WIN-BACK TARGETS & VIP SYNERGY (`BR-081`) (Height: 424px, Split 50% / 50%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Chart 3.5: Top 50 Power Customers Leaderboard (VIP Retention List)    | | Chart 3.6: Hibernating & Lapsing Win-Back Target  |
| [ X: 16px, Y: 956px, Width: 696px, Height: 424px ]                    | | [ X: 728px, Y: 956px, Width: 696px, Height: 424px ]|
+-----------------------------------------------------------------------+ +---------------------------------------------------+
```

---

### 3.4 Page 4: Delivery Performance (`1440px x 1400px`)
```
[ Y: 0px to 64px ] GLOBAL FILTER BAR (Sticky Across All Pages)
[ Y: 80px to 480px ] ROW 1: FULFILLMENT DURATION SLA (`BR-098`) & WEATHER SURGES (`BR-096`) (Height: 400px, Split 55% / 45%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Chart 4.1: Fulfillment Duration Breakdown & Late Delivery Trend (Area)| | Chart 4.3: Weather Surge Impact on SLA & Shortages|
| [ X: 16px, Y: 80px, Width: 772px, Height: 400px ]                     | | [ X: 804px, Y: 80px, Width: 620px, Height: 400px ] |
+-----------------------------------------------------------------------+ +---------------------------------------------------+
[ Y: 496px to 940px ] ROW 2: HOURLY DINNER RUSH BOTTLENECKS (`BR-094`) & FLEET VEHICLES (Height: 444px, Split 50% / 50%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Chart 4.4: Hourly Fulfillment & Late Delivery Curve (24-Hr Bottleneck)| | Chart 4.6: Courier Fleet Efficiency by Vehicle    |
| [ X: 16px, Y: 496px, Width: 696px, Height: 444px ]                    | | [ X: 728px, Y: 496px, Width: 696px, Height: 444px ]|
+-----------------------------------------------------------------------+ +---------------------------------------------------+
[ Y: 956px to 1380px ] ROW 3: ROOT CAUSE SPLIT (`BR-093`), TENURE (`BR-031`) & CSAT CLIFF (`BR-104`) (Height: 424px, 3 Columns)
+----------------------------------------------+ +----------------------------------------------+ +---------------------------+
| Chart 4.9: Late Delivery Root Cause Split    | | Chart 4.8: Driver Tenure vs Efficiency       | | Chart 4.10: CSAT Cliff    |
| [ X: 16px, Y: 956px, W: 492px, H: 424px ]    | | [ X: 524px, Y: 956px, W: 492px, H: 424px ]   | | [ X: 1032px, W: 392px ]   |
+----------------------------------------------+ +----------------------------------------------+ +---------------------------+
```

---

### 3.5 Page 5: Restaurant Performance (`1440px x 1400px`)
```
[ Y: 0px to 64px ] GLOBAL FILTER BAR (Sticky Across All Pages)
[ Y: 80px to 480px ] ROW 1: BRAND CAPTURE TABLE & MERCHANT QUALITY RISK AUDIT (`BR-055`) (Height: 400px, Split 55% / 45%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Chart 5.1: Top 25 Restaurant Brands by GMV & Commission Capture       | | Chart 5.2: Merchant Quality Risk & Cancellations  |
| [ X: 16px, Y: 80px, Width: 772px, Height: 400px ]                     | | [ X: 804px, Y: 80px, Width: 620px, Height: 400px ] |
+-----------------------------------------------------------------------+ +---------------------------------------------------+
[ Y: 496px to 940px ] ROW 2: CLOUD KITCHEN UNIT ECONOMICS (`BR-015`) & OUTLET LEADERBOARD (Height: 444px, Split 45% / 55%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Chart 5.5: Cloud Kitchen vs Standard Hybrid Outlet Unit Economics     | | Chart 5.3: Top 25 Physical Outlets by Throughput  |
| [ X: 16px, Y: 496px, Width: 620px, Height: 444px ]                    | | [ X: 652px, Y: 496px, Width: 772px, Height: 444px ]|
+-----------------------------------------------------------------------+ +---------------------------------------------------+
[ Y: 956px to 1380px ] ROW 3: MENU SKU MARGINS (`BR-041`), PREP SLAS & BRAND RATING CSAT (Height: 424px, Split 55% / 45%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Chart 5.8: Menu SKU Unit Margin & COGS Contribution Audit             | | Chart 5.10: Brand Rating Tier vs Order Density    |
| [ X: 16px, Y: 956px, Width: 772px, Height: 424px ]                    | | [ X: 804px, Y: 956px, Width: 620px, Height: 424px ]|
+-----------------------------------------------------------------------+ +---------------------------------------------------+
```

---

### 3.6 Page 6: Marketing Performance (`1440px x 1400px`)
```
[ Y: 0px to 64px ] GLOBAL FILTER BAR (Sticky Across All Pages)
[ Y: 80px to 480px ] ROW 1: CAMPAIGN ROI LEADERBOARD (`BR-043`) & VOUCHER MECHANISMS (Height: 400px, Split 55% / 45%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Chart 6.2: Campaign ROI Leaderboard across Marketing Vouchers         | | Chart 6.3: Voucher Mechanism Efficiency (% vs Free)|
| [ X: 16px, Y: 80px, Width: 772px, Height: 400px ]                     | | [ X: 804px, Y: 80px, Width: 620px, Height: 400px ] |
+-----------------------------------------------------------------------+ +---------------------------------------------------+
[ Y: 496px to 940px ] ROW 2: PAYDAY FLASH SALE SURGES (`BR-046`) & MIN SPEND UPSELLING (`BR-043`) (Height: 444px, Split 50% / 50%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Chart 6.6: Payday Flash Sale Surge Analysis vs Regular Calendar Window| | Chart 6.7: Minimum Order Amount Basket Upsell Lift|
| [ X: 16px, Y: 496px, Width: 696px, Height: 444px ]                    | | [ X: 728px, Y: 496px, Width: 696px, Height: 444px ]|
+-----------------------------------------------------------------------+ +---------------------------------------------------+
[ Y: 956px to 1380px ] ROW 3: VOUCHER CANNIBALIZATION (`BR-047`) & VIP FREE DELIVERY (`BR-006`) (Height: 424px, Split 50% / 50%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Chart 6.8: Voucher Cannibalization Audit: Loyalists vs Promo Hunters  | | Chart 6.9: VIP Free Delivery Synergy vs Coupons   |
| [ X: 16px, Y: 956px, Width: 696px, Height: 424px ]                    | | [ X: 728px, Y: 956px, Width: 696px, Height: 424px ]|
+-----------------------------------------------------------------------+ +---------------------------------------------------+
```

---

### 3.7 Page 7: Root Cause Dashboard (Investigative Deep-Dive) (`1440px x 1400px`)
```
[ Y: 0px to 64px ] GLOBAL FILTER BAR (Sticky Across All Pages)
[ Y: 80px to 480px ] ROW 1: REVENUE DROP (`Monsoon/Holiday`) (`BR-096`) & CSAT CLIFF (`BR-104`) (Height: 400px, Split 50% / 50%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Investigation 7.1: Revenue & GMV Drop Root Cause Matrix               | | Investigation 7.2: Low CSAT Star Rating Root Cause|
| [ X: 16px, Y: 80px, Width: 696px, Height: 400px ]                     | | [ X: 728px, Y: 80px, Width: 696px, Height: 400px ] |
+-----------------------------------------------------------------------+ +---------------------------------------------------+
[ Y: 496px to 940px ] ROW 2: CANCELLATION TRIANGULATION (`BR-051`) & LATE DELIVERY ROOT CAUSE (`BR-093`) (Height: 444px, Split 50% / 50%)
+-----------------------------------------------------------------------+ +---------------------------------------------------+
| Investigation 7.3: Cancellation Spike Triangulation (Pivot Matrix)    | | Investigation 7.4: Late Delivery Root Cause Split |
| [ X: 16px, Y: 496px, Width: 696px, Height: 444px ]                    | | [ X: 728px, Y: 496px, Width: 696px, Height: 444px ]|
+-----------------------------------------------------------------------+ +---------------------------------------------------+
[ Y: 956px to 1380px ] ROW 3: OUT-OF-STOCKS (`BR-041`), CHURN TRIGGERS (`BR-081`) & VOUCHER ABUSE (`BR-047`) (Height: 424px, 3 Cols)
+----------------------------------------------+ +----------------------------------------------+ +---------------------------+
| Investigation 7.6: Out-of-Stock Cancellations| | Investigation 7.8: Churn Trigger Matrix      | | Investigation 7.9: Abuse  |
| [ X: 16px, Y: 956px, W: 492px, H: 424px ]    | | [ X: 524px, Y: 956px, W: 492px, H: 424px ]   | | [ X: 1032px, W: 392px ]   |
+----------------------------------------------+ +----------------------------------------------+ +---------------------------+
```
