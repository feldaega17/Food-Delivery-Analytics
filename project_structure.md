# Project Structure Overview (v1.0.0 Release Candidate)

The **Food Delivery Business Analytics Platform** repository is structured adhering to modern analytics engineering standards and enterprise data warehousing best practices. The layout ensures a strict separation of concerns across raw synthetic data ingestion, SQL data modeling, modular Python engineering, interactive exploration, Looker Studio BI dashboarding, and C-suite strategic reporting.

```text
Food-Delivery-Business-Analytics/
├── data/                       # Local data storage layer (excluded from Git tracking via .gitignore)
│   ├── raw/                    # Raw Parquet generated dumps (customers, restaurants, branches, menus, orders)
│   ├── processed/              # Cleaned, validated, and schema-mapped Parquet files ready for BigQuery loading
│   └── external/               # External enrichment references (weather calendars, holiday flags)
├── notebooks/                  # Jupyter notebooks (.ipynb) for exploratory data analysis (EDA) & prototyping
├── sql/                        # Google BigQuery SQL repository
│   ├── ddl/                    # Data Definition Language (01_dataset, 02_dimension_tables, 03_fact_tables)
│   ├── dml/                    # Data Manipulation Language (load scripts for all 8 dimension and fact tables)
│   ├── views/                  # Reusable business views (vw_sales_summary, vw_daily_kpi, vw_customer_summary)
│   ├── procedures/             # Stored validation procedures (sp_validate_row_counts, sp_check_duplicate_keys)
│   └── analytics/              # 9 complete SQL analytics modules solving C-suite business questions (01 to 09)
├── src/                        # Modular Python source code package
│   ├── generators/             # Independent dimension & fact generators (generate_orders.py, generate_customers.py)
│   ├── simulation/             # Business Simulation Engine (business_rules.py with SLA, weather, & RFM physics)
│   ├── etl/                    # 5-Stage production ETL pipeline (extract.py, validate.py, clean.py, transform.py)
│   └── utils/                  # Cross-cutting utilities (logger.py, BigQuery SDK connection helpers)
├── dashboard/                  # Looker Studio engineering suite (build guide, KPI mapping, calculated fields, layout)
├── docs/                       # Comprehensive project architecture & requirements documentation
│   ├── business_requirement_document.md # Master 52 KB Business Requirement Document (BRD) with 104 business rules
│   ├── data_architecture.md             # Master 62 KB Enterprise Data Architecture & BigQuery Schema Guide
│   ├── synthetic_dataset_specification.md # Master 43 KB Synthetic Data Generation Specification
│   ├── sql_analytics_guide.md           # Master SQL Analytics & BigQuery Query Guide
│   ├── dashboard_specification.md       # Master Looker Studio Executive Dashboard Specification
│   └── repository_review.md             # Complete Technical & Hiring Manager Review Report (Overall Score: 96/100)
├── images/                     # Architecture diagrams and visual asset folder
├── reports/                    # Formal analytical summaries and executive briefings
│   ├── executive_business_insight_report.md # Master 59 KB C-Suite Insights & 20-Point Strategic Action Plan
│   └── data_validation_report.html          # Automated HTML validation report generated during pipeline runs
├── .gitignore                  # Git tracking rules excluding secrets, virtualenvs, .pyc, and Parquet data files
├── CHANGELOG.md                # Version release history and final v1.0.0 milestone summary
├── LICENSE                     # MIT License
├── README.md                   # Primary project entrypoint and executive overview
├── requirements.txt            # Python dependencies (pandas, pyarrow, google-cloud-bigquery, numpy)
└── project_structure.md        # This repository architecture documentation
```

---

## Layer Descriptions & Responsibilities

### 1. Data Layer (`data/`)
- **Philosophy:** Treat raw synthetic data as sacred and immutable. Never modify files inside `data/raw/` manually.
- **Git Policy:** All Parquet data files (`*.parquet`) and temporary CSVs are strictly ignored by `.gitignore` to keep repository git history lightweight and prevent bloat (`while retaining folder structure via .gitkeep and READMEs`).

### 2. Analytical & SQL Layer (`sql/`)
- **Dialect:** Strictly Google BigQuery Standard SQL.
- **Design Pattern:** Separates structural definitions (`ddl/`), operational load scripts (`dml/`), reusable semantic abstractions (`views/`), automated data governance procedures (`procedures/`), and C-suite analytical marts (`analytics/`).
- **Optimization:** Fact tables are explicitly partitioned by `DATE(order_timestamp)` and clustered by `restaurant_id, branch_id, customer_id, order_status` to minimize query scan bytes.

### 3. Engineering Layer (`src/`)
- **Modularity:** Encapsulates independent data generators (`src/generators/`), behavioral simulation logic (`src/simulation/`), and production ingestion pipelines (`src/etl/`) so that data generation and ETL execution can be orchestrated via simple CLI commands.

### 4. BI & Strategic Reporting Layer (`dashboard/`, `docs/`, `reports/`)
- **Transparency & Executive Impact:** Bridges technical SQL engineering directly to C-suite decision making. The `dashboard/` directory provides zero-redesign Looker Studio implementation manuals, while `reports/executive_business_insight_report.md` interprets exact platform unit economics (`net take rates, PB1 tax, cloud kitchens, and the 60m CSAT degradation cliff`).
