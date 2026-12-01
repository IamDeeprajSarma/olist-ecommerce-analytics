"""Reusable PostgreSQL connection and analytical-view loading utilities."""

import os
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import URL, create_engine, text


PROJECT_ROOT = Path(__file__).resolve().parents[1]
ENV_FILE = PROJECT_ROOT / ".env"

# Load the project-root .env regardless of the notebook's working directory.
load_dotenv(dotenv_path=ENV_FILE)


ANALYTICAL_VIEWS = (
    "order_item_summary",
    "payment_summary",
    "order_master",
    "customer_analytics",
    "product_analytics",
    "seller_analytics",
    "review_analytics",
    "monthly_sales",
)


def get_engine():
    """Create and return a SQLAlchemy engine using credentials in the root .env."""
    required = ("DB_USER", "DB_PASSWORD", "DB_NAME")
    missing = [key for key in required if not os.getenv(key)]
    if missing:
        raise ValueError(
            "Missing required database settings in the project-root .env: "
            + ", ".join(missing)
        )

    connection_url = URL.create(
        drivername="postgresql+psycopg2",
        username=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
        host=os.getenv("DB_HOST", "localhost"),
        port=int(os.getenv("DB_PORT", "5432")),
        database=os.getenv("DB_NAME"),
    )
    return create_engine(connection_url)


def test_connection(engine):
    """Check the database connection and return True when successful."""
    with engine.connect() as connection:
        connection.execute(text("SELECT 1"))
    print("PostgreSQL connection successful!")
    return True


def load_view(engine, view_name):
    """Load one approved view from the analytics schema into a DataFrame."""
    if view_name not in ANALYTICAL_VIEWS:
        raise ValueError(
            f"Unknown analytical view: {view_name!r}. "
            f"Allowed views: {', '.join(ANALYTICAL_VIEWS)}"
        )

    query = f"SELECT * FROM analytics.{view_name}"
    return pd.read_sql(query, engine)


def load_all_views(engine):
    """Load all eight approved analytical views into a dictionary of DataFrames."""
    data = {}
    for view_name in ANALYTICAL_VIEWS:
        data[view_name] = load_view(engine, view_name)
        frame = data[view_name]
        print(
            f"{view_name}: {frame.shape[0]:,} rows x "
            f"{frame.shape[1]} columns"
        )
    return data
