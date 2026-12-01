"""
Export dashboard tables to one Excel workbook for Power BI in the browser.

Run from the project root:  python -m src.export_for_powerbi
"""

import numpy as np
import pandas as pd
from openpyxl.utils import get_column_letter
from openpyxl.worksheet.table import Table, TableStyleInfo

from src.database import PROJECT_ROOT, get_engine, load_view
from src.preprocessing import (
    add_late_flag,
    filter_delivered,
    prepare_products,
    use_delivered_metrics,
)

OUTPUT = PROJECT_ROOT / "data" / "olist_dashboard.xlsx"


def build_orders(orders, reviews):
    """One row per delivered order, with its latest review score."""
    latest = (
        reviews.sort_values("review_answer_timestamp")
        .drop_duplicates("order_id", keep="last")
    )
    data = add_late_flag(filter_delivered(orders)).merge(
        latest[["order_id", "review_score"]], on="order_id", how="left"
    )

    purchased = pd.to_datetime(data["order_purchase_timestamp"])
    delivered = pd.to_datetime(data["order_delivered_customer_date"])
    estimated = pd.to_datetime(data["order_estimated_delivery_date"])
    delay = (delivered.dt.normalize() - estimated.dt.normalize()).dt.days
    late = data["is_late"].astype("Float64").to_numpy(float, na_value=np.nan)

    return pd.DataFrame({
        "order_id": data["order_id"],
        "customer_state": data["customer_state"],
        "purchase_month": purchased.dt.strftime("%Y-%m"),
        "in_trend_period": np.where(
            purchased.ge("2017-01-01") & purchased.lt("2018-09-01"),
            "Yes", "No",
        ),
        "revenue": data["product_revenue"],
        "review_score": data["review_score"],
        "delivery_status": np.select(
            [late == 1, late == 0], ["Late", "On time"], default="Unknown"
        ),
        "late_pct": late * 100,
        "delay_group": pd.cut(
            delay,
            bins=[-np.inf, -8, -1, 0, 3, 7, np.inf],
            labels=["1. 8+ days early", "2. 1-7 days early",
                    "3. On promised date", "4. 1-3 days late",
                    "5. 4-7 days late", "6. 8+ days late"],
        ).astype(object),
    })


def build_customers(orders):
    """One row per customer; repeat_pct is 100 for 2+ purchase days, else 0."""
    delivered = filter_delivered(orders)
    delivered["day"] = pd.to_datetime(
        delivered["order_purchase_timestamp"]
    ).dt.normalize()
    customers = (
        delivered.groupby("customer_unique_id")["day"]
        .nunique()
        .rename("purchase_days")
        .reset_index()
    )
    customers["repeat_pct"] = (customers["purchase_days"] > 1).astype(int) * 100
    return customers


def build_categories(products):
    prepared = prepare_products(use_delivered_metrics(products))
    return (
        prepared.groupby("category_for_analysis", as_index=False)
        .agg(revenue=("total_product_revenue", "sum"),
             items_sold=("total_items_sold", "sum"))
        .rename(columns={"category_for_analysis": "category"})
        .sort_values("revenue", ascending=False)
    )


def build_sellers(sellers):
    data = (
        use_delivered_metrics(sellers)
        .sort_values("total_product_revenue", ascending=False)
        .reset_index(drop=True)
    )
    count = len(data)
    position = np.arange(1, count + 1)
    # Same cut-offs as notebook 06: round each group size up.
    top1, top5, top10 = (int(np.ceil(count * s)) for s in (0.01, 0.05, 0.10))
    data["seller_group"] = np.select(
        [position <= top1, position <= top5, position <= top10],
        ["1. Top 1%", "2. Next 4%", "3. Next 5%"],
        default="4. Remaining 90%",
    )
    return data[["seller_id", "seller_state", "seller_group",
                 "total_orders", "total_product_revenue"]].rename(
        columns={"total_orders": "orders",
                 "total_product_revenue": "revenue"})


def main():
    engine = get_engine()
    orders = load_view(engine, "order_master")
    tables = {
        "Orders": build_orders(orders, load_view(engine, "review_analytics")),
        "Customers": build_customers(orders),
        "Categories": build_categories(load_view(engine, "product_analytics")),
        "Sellers": build_sellers(load_view(engine, "seller_analytics")),
    }

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    with pd.ExcelWriter(OUTPUT, engine="openpyxl") as writer:
        for name, frame in tables.items():
            frame.to_excel(writer, sheet_name=name, index=False)
            area = f"A1:{get_column_letter(frame.shape[1])}{len(frame) + 1}"
            table = Table(displayName=name, ref=area)
            table.tableStyleInfo = TableStyleInfo(
                name="TableStyleMedium2", showRowStripes=True
            )
            writer.sheets[name].add_table(table)
            print(f"{name}: {len(frame):,} rows")

    print("Saved", OUTPUT)


if __name__ == "__main__":
    main()
