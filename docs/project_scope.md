# Project Scope: Food Delivery Business Analytics Platform

## 1. Executive Summary
The **Food Delivery Business Analytics Platform** is an end-to-end data engineering and business intelligence initiative designed to simulate enterprise analytics operations in a high-growth, three-sided food delivery marketplace (similar to Hangry, GoFood, GrabFood, or ShopeeFood). This project establishes an automated pipeline transforming raw transactional logs into high-concurrency BigQuery data marts and executive Looker Studio dashboards.

## 2. In-Scope Deliverables
1. **Synthetic & Enterprise Data Pipeline:**
   - Modular Python preprocessing and cleaning pipelines (`src/preprocessing/`).
   - Feature engineering for complex domain metrics (`src/feature_engineering/`).
2. **Data Warehouse Architecture (Google BigQuery):**
   - Staging table DDLs and schema definitions (`sql/ddl/`).
   - ETL/ELT transformation DML scripts (`sql/dml/`).
   - Analytical data marts and KPI views (`sql/analytics/`).
3. **Business Intelligence & Reporting (Google Looker Studio):**
   - Interactive multi-page executive dashboards (`dashboard/`).
   - Visualizations tracking consumer growth, logistics SLAs, and merchant economics.
4. **Documentation & Governance:**
   - Complete metric dictionary and business definitions (`docs/`).
   - Analytical code reviews and presentation summaries (`reports/`).

## 3. Out of Scope
- Real-time streaming ingestion (e.g., Kafka/PubSub sub-second event processing).
- Production machine learning model deployment (e.g., live ETA prediction engines or automated dispatching algorithms).
- Direct modification of production operational databases (OLTP).

## 4. Key Stakeholders & Target Personas
- **Executive Leadership (C-Suite / VP of Growth):** Requires high-level visibility into Gross Merchandise Value (GMV), Customer Acquisition Cost (CAC) efficiency, and monthly active user (MAU) retention.
- **Logistics & Operations Lead:** Focuses on driver fulfillment rates, average order assignment times, peak-hour bottlenecks, and delivery SLA compliance.
- **Restaurant Partnerships Team:** Monitors merchant churn, preparation delays, top-selling cuisine categories, and promotional campaign ROI.
