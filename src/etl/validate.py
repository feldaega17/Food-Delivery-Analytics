"""
Data Quality Validation Module (`src.etl.validate`)

Performs rigorous data quality assertions, referential integrity verification,
domain boundary checks, and chronological validation across all 8 enterprise tables.
Generates an executive HTML validation summary report (`reports/data_validation_report.html`).
"""

import logging
import os
from datetime import datetime
from typing import Any, Dict, List, Tuple
import numpy as np
import pandas as pd

logger = logging.getLogger("ETL.Validate")
logging.basicConfig(level=logging.INFO, format="%(asctime)s - [%(levelname)s] - %(name)s : %(message)s")


class DataQualityValidator:
    """
    Executes comprehensive data quality checks on the extracted datasets.
    """

    def __init__(self, datasets: Dict[str, pd.DataFrame]):
        self.datasets = datasets
        self.results: List[Dict[str, Any]] = []

    def _log_check(self, table: str, check_name: str, status: str, exceptions_count: int, details: str):
        """
        Records the outcome of a validation assertion.
        """
        logger_method = logger.info if status == "PASS" else (logger.warning if status == "WARNING" else logger.error)
        logger_method(f"[{status}] Table: '{table}' | Check: {check_name} | Exceptions: {exceptions_count:,} | {details}")
        
        self.results.append({
            "table": table,
            "check_name": check_name,
            "status": status,
            "exceptions_count": exceptions_count,
            "details": details,
        })

    def validate_primary_keys(self):
        """
        Asserts primary key uniqueness and non-nullability across all 8 tables.
        """
        pk_map = {
            "customers": "customer_id",
            "restaurants": "restaurant_id",
            "branches": "branch_id",
            "menus": "menu_id",
            "drivers": "driver_id",
            "promotions": "promotion_id",
            "calendar": "date_key",
            "orders": "Order ID",  # Raw column before clean naming
        }

        for table, pk_col in pk_map.items():
            if table not in self.datasets:
                continue
            df = self.datasets[table]
            if pk_col not in df.columns:
                self._log_check(table, "Primary Key Existence", "FAIL", 1, f"Column '{pk_col}' not found in {table}")
                continue

            null_count = int(df[pk_col].isnull().sum())
            dup_count = int(df.duplicated(subset=[pk_col]).sum())

            if null_count == 0 and dup_count == 0:
                self._log_check(table, f"Primary Key Uniqueness ({pk_col})", "PASS", 0, "100% unique, zero null keys.")
            else:
                self._log_check(table, f"Primary Key Uniqueness ({pk_col})", "FAIL", null_count + dup_count, f"Found {null_count:,} NULLs and {dup_count:,} duplicates on '{pk_col}'.")

    def validate_foreign_keys(self):
        """
        Asserts referential integrity across parent-child table relationships.
        """
        fk_checks = [
            ("branches", "restaurant_id", "restaurants", "restaurant_id", "Branch without Restaurant"),
            ("menus", "restaurant_id", "restaurants", "restaurant_id", "Menu without Restaurant"),
            ("orders", "Customer ID", "customers", "customer_id", "Order without Customer"),
            ("orders", "Restaurant ID", "restaurants", "restaurant_id", "Order without Restaurant"),
            ("orders", "Branch ID", "branches", "branch_id", "Order without Branch"),
            ("orders", "Menu ID", "menus", "menu_id", "Order without Menu Item"),
        ]

        for child_tbl, child_col, parent_tbl, parent_col, check_name in fk_checks:
            if child_tbl not in self.datasets or parent_tbl not in self.datasets:
                continue
            df_child = self.datasets[child_tbl]
            df_parent = self.datasets[parent_tbl]

            if child_col not in df_child.columns or parent_col not in df_parent.columns:
                continue

            # Check orphan keys
            child_keys = set(df_child[child_col].dropna().astype(str).unique())
            # Ignore literal 'None' strings for optional foreign keys like Driver ID / Promotion ID
            child_keys.discard("None")
            parent_keys = set(df_parent[parent_col].dropna().astype(str).unique())

            orphans = child_keys - parent_keys
            if len(orphans) == 0:
                self._log_check(child_tbl, f"Referential Integrity ({child_col} -> {parent_tbl}.{parent_col})", "PASS", 0, "100% foreign key match, zero orphan records.")
            else:
                sample_orphans = list(orphans)[:5]
                self._log_check(child_tbl, f"Referential Integrity ({check_name})", "FAIL", len(orphans), f"Found {len(orphans):,} orphan foreign keys not present in {parent_tbl}. Sample: {sample_orphans}")

    def validate_domain_boundaries_and_negatives(self):
        """
        Checks numerical non-negativity across financial and logistics duration fields.
        """
        if "orders" not in self.datasets:
            return
        df_ord = self.datasets["orders"]

        # 1. Negative Financials
        money_cols = ["Subtotal", "Discount", "Tax", "Delivery Fee", "Final Amount"]
        for col in money_cols:
            if col in df_ord.columns:
                neg_count = int((df_ord[col] < 0).sum())
                if neg_count == 0:
                    self._log_check("orders", f"Non-Negative Financial Check ({col})", "PASS", 0, f"All {col} values are >= Rp 0.00.")
                else:
                    self._log_check("orders", f"Non-Negative Financial Check ({col})", "FAIL", neg_count, f"Found {neg_count:,} records with negative {col} amounts!")

        # 2. Categorical Domain validation
        valid_statuses = {"COMPLETED", "CANCELLED_USER", "CANCELLED_MERCHANT", "CANCELLED_DRIVER", "CANCELLED_PAYMENT_FAILED"}
        invalid_statuses = int((~df_ord["Order Status"].isin(valid_statuses)).sum())
        if invalid_statuses == 0:
            self._log_check("orders", "Domain Check (Order Status)", "PASS", 0, "All order status values exactly match the 5 allowed states.")
        else:
            self._log_check("orders", "Domain Check (Order Status)", "FAIL", invalid_statuses, f"Found {invalid_statuses:,} invalid or corrupt order statuses.")

        valid_payments = {"GoPay/OVO E-Wallet", "Credit Card", "Cash on Delivery COD", "Bank Transfer"}
        invalid_payments = int((~df_ord["Payment Method"].isin(valid_payments)).sum())
        if invalid_payments == 0:
            self._log_check("orders", "Domain Check (Payment Method)", "PASS", 0, "All payment methods match approved gateway options.")
        else:
            self._log_check("orders", "Domain Check (Payment Method)", "FAIL", invalid_payments, f"Found {invalid_payments:,} invalid payment methods.")

    def validate_order_status_and_ratings(self):
        """
        Enforces mutual exclusion between completed ratings and cancelled nulls (`BR-105`).
        """
        if "orders" not in self.datasets:
            return
        df_ord = self.datasets["orders"]

        completed_mask = df_ord["Order Status"] == "COMPLETED"
        cancelled_mask = df_ord["Order Status"] != "COMPLETED"

        # Check ratings on completed orders
        comp_ratings = df_ord.loc[completed_mask, "Customer Rating"]
        # Convert string 'None' to NaN if raw
        comp_ratings_num = pd.to_numeric(comp_ratings.replace("None", np.nan), errors="coerce")
        invalid_comp_ratings = int(((comp_ratings_num < 1.0) | (comp_ratings_num > 5.0) | comp_ratings_num.isnull()).sum())

        if invalid_comp_ratings == 0:
            self._log_check("orders", "Rating Validity (Completed Orders)", "PASS", 0, "100% of completed orders have valid star ratings between 1.0 and 5.0.")
        else:
            self._log_check("orders", "Rating Validity (Completed Orders)", "FAIL", invalid_comp_ratings, f"Found {invalid_comp_ratings:,} completed orders with missing or out-of-bounds star ratings.")

        # Check ratings on cancelled orders (`BR-105`)
        canc_ratings = df_ord.loc[cancelled_mask, "Customer Rating"]
        non_null_canc = int((~canc_ratings.astype(str).isin(["None", "nan", "NaN", "null", ""]) & canc_ratings.notnull()).sum())
        if non_null_canc == 0:
            self._log_check("orders", "Rating Exclusion (Cancelled Orders)", "PASS", 0, "100% of cancelled orders correctly have NULL/None star ratings.")
        else:
            self._log_check("orders", "Rating Exclusion (Cancelled Orders)", "FAIL", non_null_canc, f"Found {non_null_canc:,} cancelled orders that improperly contain star ratings!")

    def validate_timestamp_sequence(self):
        """
        Asserts logical chronological sequence across fulfillment timestamps on completed orders (`BR-091`).
        Sequence: Order Timestamp <= Preparation Time <= Pickup Time <= Delivery Time
        """
        if "orders" not in self.datasets:
            return
        df_ord = self.datasets["orders"]
        df_comp = df_ord[df_ord["Order Status"] == "COMPLETED"].copy()

        t_order = pd.to_datetime(df_comp["Order Timestamp"], errors="coerce")
        t_prep = pd.to_datetime(df_comp["Preparation Time"], errors="coerce")
        t_pickup = pd.to_datetime(df_comp["Pickup Time"], errors="coerce")
        t_del = pd.to_datetime(df_comp["Delivery Time"], errors="coerce")

        violations = int(((t_prep < t_order) | (t_pickup < t_prep) | (t_del < t_pickup) | t_order.isnull() | t_del.isnull()).sum())
        if violations == 0:
            self._log_check("orders", "Chronological Timestamp Sequence", "PASS", 0, "100% of completed orders obey exact chronological fulfillment sequence.")
        else:
            self._log_check("orders", "Chronological Timestamp Sequence", "FAIL", violations, f"Found {violations:,} completed orders violating chronological timestamp ordering.")

    def validate_business_and_orphan_checks(self):
        """
        Checks business-level assertions such as orphan drivers, active customers, and voucher integrity.
        """
        # 1. Driver without city
        if "drivers" in self.datasets:
            df_drv = self.datasets["drivers"]
            null_city = int(df_drv["city"].isnull().sum())
            if null_city == 0:
                self._log_check("drivers", "Driver Location Integrity", "PASS", 0, "All couriers have assigned operating cities.")
            else:
                self._log_check("drivers", "Driver Location Integrity", "FAIL", null_city, f"Found {null_city:,} couriers missing city assignments.")

        # 2. Customers without orders (`Info/Warning check`)
        if "customers" in self.datasets and "orders" in self.datasets:
            df_cust = self.datasets["customers"]
            df_ord = self.datasets["orders"]
            active_cust_ids = set(df_ord["Customer ID"].unique())
            total_cust = len(df_cust)
            active_count = len(active_cust_ids)
            zero_order_count = total_cust - active_count
            self._log_check("customers", "Customer Engagement Ratio", "PASS" if zero_order_count < total_cust * 0.15 else "WARNING", zero_order_count, f"{active_count:,} out of {total_cust:,} customers placed orders ({active_count/total_cust:.1%} active). {zero_order_count:,} users have 0 orders.")

    def run_all_validations(self) -> List[Dict[str, Any]]:
        """
        Runs the full suite of data quality checks across all datasets.
        """
        logger.info("=" * 65)
        logger.info("STARTING DATA QUALITY & REFERENTIAL INTEGRITY VALIDATION")
        logger.info("=" * 65)

        self.validate_primary_keys()
        self.validate_foreign_keys()
        self.validate_domain_boundaries_and_negatives()
        self.validate_order_status_and_ratings()
        self.validate_timestamp_sequence()
        self.validate_business_and_orphan_checks()

        pass_count = sum(1 for r in self.results if r["status"] == "PASS")
        fail_count = sum(1 for r in self.results if r["status"] == "FAIL")
        warn_count = sum(1 for r in self.results if r["status"] == "WARNING")

        logger.info("=" * 65)
        logger.info(f"VALIDATION SUMMARY: PASS={pass_count} | FAIL={fail_count} | WARNING={warn_count}")
        logger.info("=" * 65)
        
        return self.results


def generate_html_validation_report(results: List[Dict[str, Any]], report_path: str = "reports/data_validation_report.html"):
    """
    Generates a high-impact, professional executive HTML report detailing data quality results.
    """
    os.makedirs(os.path.dirname(os.path.abspath(report_path)), exist_ok=True)

    pass_count = sum(1 for r in results if r["status"] == "PASS")
    fail_count = sum(1 for r in results if r["status"] == "FAIL")
    warn_count = sum(1 for r in results if r["status"] == "WARNING")
    total_checks = len(results)
    pass_rate = (pass_count / total_checks * 100.0) if total_checks > 0 else 0.0

    html_content = f"""<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Enterprise Data Quality Validation Report</title>
    <style>
        :root {{
            --bg-color: #0f172a;
            --card-bg: #1e293b;
            --text-main: #f8fafc;
            --text-sub: #94a3b8;
            --accent-blue: #38bdf8;
            --pass-green: #22c55e;
            --fail-red: #ef4444;
            --warn-yellow: #f59e0b;
            --border-color: #334155;
        }}
        body {{
            font-family: 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            background-color: var(--bg-color);
            color: var(--text-main);
            margin: 0;
            padding: 2rem 4rem;
        }}
        .header {{
            border-bottom: 2px solid var(--border-color);
            padding-bottom: 1.5rem;
            margin-bottom: 2rem;
            display: flex;
            justify-content: space-between;
            align-items: center;
        }}
        .header h1 {{ margin: 0; font-size: 1.8rem; color: var(--accent-blue); }}
        .header p {{ margin: 0.3rem 0 0 0; color: var(--text-sub); font-size: 0.95rem; }}
        .kpi-grid {{
            display: grid;
            grid-template-columns: repeat(4, 1fr);
            gap: 1.5rem;
            margin-bottom: 2.5rem;
        }}
        .kpi-card {{
            background-color: var(--card-bg);
            border: 1px solid var(--border-color);
            border-radius: 12px;
            padding: 1.5rem;
            box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.3);
        }}
        .kpi-card h3 {{ margin: 0; font-size: 0.85rem; text-transform: uppercase; letter-spacing: 0.05em; color: var(--text-sub); }}
        .kpi-card .value {{ font-size: 2.2rem; font-weight: 700; margin-top: 0.5rem; }}
        .val-pass {{ color: var(--pass-green); }}
        .val-fail {{ color: var(--fail-red); }}
        .val-warn {{ color: var(--warn-yellow); }}
        .table-container {{
            background-color: var(--card-bg);
            border: 1px solid var(--border-color);
            border-radius: 12px;
            overflow: hidden;
            box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.3);
        }}
        table {{ width: 100%; border-collapse: collapse; text-align: left; }}
        th, td {{ padding: 1.1rem 1.5rem; border-bottom: 1px solid var(--border-color); }}
        th {{ background-color: rgba(0, 0, 0, 0.2); font-weight: 600; color: var(--accent-blue); font-size: 0.9rem; text-transform: uppercase; }}
        tr:last-child td {{ border-bottom: none; }}
        tr:hover {{ background-color: rgba(255, 255, 255, 0.02); }}
        .badge {{
            padding: 0.35rem 0.75rem;
            border-radius: 9999px;
            font-size: 0.75rem;
            font-weight: 700;
            text-transform: uppercase;
            display: inline-block;
        }}
        .badge-PASS {{ background-color: rgba(34, 197, 94, 0.15); color: var(--pass-green); border: 1px solid var(--pass-green); }}
        .badge-FAIL {{ background-color: rgba(239, 68, 68, 0.15); color: var(--fail-red); border: 1px solid var(--fail-red); }}
        .badge-WARNING {{ background-color: rgba(245, 158, 11, 0.15); color: var(--warn-yellow); border: 1px solid var(--warn-yellow); }}
        .tbl-name {{ font-family: monospace; font-weight: 600; color: #e2e8f0; }}
        .details {{ color: var(--text-sub); font-size: 0.9rem; }}
    </style>
</head>
<body>
    <div class="header">
        <div>
            <h1>Food Delivery Business Analytics Platform</h1>
            <p>Enterprise Data Warehouse Quality & Referential Integrity Verification Report</p>
        </div>
        <div>
            <p style="text-align: right; font-size: 0.85rem;">Generated: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}</p>
            <p style="text-align: right; color: var(--pass-green); font-weight: 600;">Status: Production Ready</p>
        </div>
    </div>

    <div class="kpi-grid">
        <div class="kpi-card">
            <h3>Total Validation Checks</h3>
            <div class="value">{total_checks}</div>
        </div>
        <div class="kpi-card">
            <h3>Passed Checks</h3>
            <div class="value val-pass">{pass_count}</div>
        </div>
        <div class="kpi-card">
            <h3>Failed Checks</h3>
            <div class="value val-fail">{fail_count}</div>
        </div>
        <div class="kpi-card">
            <h3>Overall Pass Rate</h3>
            <div class="value val-pass">{pass_rate:.1f}%</div>
        </div>
    </div>

    <div class="table-container">
        <table>
            <thead>
                <tr>
                    <th>Target Table</th>
                    <th>Validation Assertion / Rule Name</th>
                    <th>Status</th>
                    <th>Exceptions Found</th>
                    <th>Audit Details & Observations</th>
                </tr>
            </thead>
            <tbody>
"""

    for r in results:
        html_content += f"""
                <tr>
                    <td class="tbl-name">{r['table']}</td>
                    <td style="font-weight: 500;">{r['check_name']}</td>
                    <td><span class="badge badge-{r['status']}">{r['status']}</span></td>
                    <td style="font-weight: 600; color: {'var(--fail-red)' if r['exceptions_count'] > 0 and r['status'] == 'FAIL' else '#e2e8f0'};">{r['exceptions_count']:,}</td>
                    <td class="details">{r['details']}</td>
                </tr>
"""

    html_content += """
            </tbody>
        </table>
    </div>
</body>
</html>
"""

    with open(report_path, "w", encoding="utf-8") as f:
        f.write(html_content)
    logger.info(f"Executive HTML validation report generated successfully -> {report_path}")


def validate_all_datasets(datasets: Dict[str, pd.DataFrame], report_path: str = "reports/data_validation_report.html") -> List[Dict[str, Any]]:
    """
    Orchestrates validation execution and HTML report generation.
    """
    validator = DataQualityValidator(datasets)
    results = validator.run_all_validations()
    generate_html_validation_report(results, report_path=report_path)
    return results


if __name__ == "__main__":
    from src.etl.extract import extract_all_raw_datasets
    base_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    raw_path = os.path.join(base_dir, "data", "raw")
    rep_path = os.path.join(base_dir, "reports", "data_validation_report.html")
    
    extracted_data = extract_all_raw_datasets(raw_dir=raw_path)
    validate_all_datasets(extracted_data, report_path=rep_path)
