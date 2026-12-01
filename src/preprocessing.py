"""Reusable, non-destructive data preparation functions."""

import pandas as pd


ORDER_DATE_COLUMNS = (
    "order_purchase_timestamp",
    "order_approved_at",
    "order_delivered_carrier_date",
    "order_delivered_customer_date",
    "order_estimated_delivery_date",
)


def prepare_orders(orders):
    """Return a copy of orders with available order timestamp columns parsed."""
    prepared = orders.copy()

    for column in ORDER_DATE_COLUMNS:
        if column in prepared.columns:
            prepared[column] = pd.to_datetime(
                prepared[column], errors="coerce"
            )

    return prepared


def prepare_products(products):
    """Return a copy with a consistent category label for analysis."""
    prepared = products.copy()

    if "category_english" not in prepared.columns:
        raise KeyError("Expected column 'category_english' in product data.")
    if "product_category_name" not in prepared.columns:
        raise KeyError("Expected column 'product_category_name' in product data.")

    prepared["category_for_analysis"] = (
        prepared["category_english"]
        .fillna(prepared["product_category_name"])
        .fillna("Unknown")
    )

    # A weight of 0 g or less is not physically valid: treat it as missing.
    if "product_weight_g" in prepared.columns:
        weight = prepared["product_weight_g"]
        prepared["product_weight_g"] = weight.mask(weight <= 0)

    return prepared


def prepare_monthly_sales(monthly_sales):
    """Return a chronologically sorted copy with sales_month parsed as datetime."""
    prepared = monthly_sales.copy()

    if "sales_month" not in prepared.columns:
        raise KeyError("Expected column 'sales_month' in monthly sales data.")

    prepared["sales_month"] = pd.to_datetime(
        prepared["sales_month"], errors="coerce"
    )
    return prepared.sort_values("sales_month").reset_index(drop=True)


def get_complete_months(
    monthly_sales,
    start_date="2017-01-01",
    end_date="2018-09-01",
):
    """
    Return full-month trend data between start_date (inclusive)
    and end_date (exclusive).

    For this Olist dataset, the 2016 months are sparse or missing
    (November 2016 has no row), and September-October 2018 are incomplete.
    The defaults therefore keep January 2017 through August 2018.
    """
    prepared = prepare_monthly_sales(monthly_sales)

    start = pd.Timestamp(start_date)
    end = pd.Timestamp(end_date)

    if start >= end:
        raise ValueError("start_date must be earlier than end_date.")

    return prepared[
        (prepared["sales_month"] >= start)
        & (prepared["sales_month"] < end)
    ].copy()


def filter_delivered(orders):
    """Return a copy containing only delivered orders."""
    return orders[orders["order_status"].eq("delivered")].copy()


def add_late_flag(reviews):
    """
    Return a copy with a nullable boolean 'is_late' column.

    Dates are compared by calendar day, so delivery on the estimated date
    counts as on time. The flag is missing if either date is missing.
    """
    prepared = reviews.copy()
    delivered = pd.to_datetime(
        prepared["order_delivered_customer_date"], errors="coerce"
    )
    estimated = pd.to_datetime(
        prepared["order_estimated_delivery_date"], errors="coerce"
    )
    late = (delivered.dt.normalize() > estimated.dt.normalize()).astype("boolean")
    prepared["is_late"] = late.mask(delivered.isna() | estimated.isna())
    return prepared


def use_delivered_metrics(df):
    """
    For product or seller views, keep rows with delivered sales and replace
    the all-status sales columns with their delivered-only equivalents.
    """
    prepared = df[df["delivered_items_sold"] > 0].copy()
    prepared["total_items_sold"] = prepared["delivered_items_sold"]
    prepared["total_orders"] = prepared["delivered_orders"]
    prepared["total_product_revenue"] = prepared["delivered_product_revenue"]
    prepared["average_selling_price"] = prepared["delivered_average_price"]
    return prepared
