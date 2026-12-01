# Olist E-Commerce Analytics Project
## Initial Data Preparation & Preprocessing Report

**Project:** Brazilian E-Commerce Public Dataset by Olist  
**Current stage:** Python analysis and findings complete  
**Tools:** PostgreSQL, Python, Pandas, NumPy, Matplotlib, Seaborn, PowerBI

---

## 1. Project Overview

The objective is to analyze the Brazilian E-Commerce Public Dataset by Olist and derive meaningful business insights related to:

- Sales and order trends
- Customer purchasing behaviour
- Product performance
- Seller performance
- Customer reviews and delivery experience
- Product characteristics and their relationship with sales

The project uses PostgreSQL for relational data preparation and SQL analysis, followed by Python for statistical analysis, exploratory data analysis, and visualization. A three-page Power BI dashboard presents the main results.

## 2. Dataset and Database Preparation

The dataset contains the following eight core raw tables:

| Table | Approximate row count |
|---|---:|
| Customers | 99,441 |
| Orders | 99,441 |
| Order items | 112,650 |
| Order payments | 103,886 |
| Products | 32,951 |
| Sellers | 3,095 |
| Order reviews | 99,224 |
| Category translation | 71 |

The database is PostgreSQL, named `olist_analytics`, with `raw` and `analytics` schemas.

Primary keys and foreign-key relationships were checked. The reviews table uses a composite primary key `(review_id, order_id)` because `review_id` alone is not unique.

Two missing category translations were added using the original Portuguese category names as fallback values:

- `pc_gamer`
- `portateis_cozinha_e_preparadores_de_alimentos`

## 3. Analytical Views Created in PostgreSQL

Eight analytical views were created:

| View | Purpose |
|---|---|
| `analytics.order_item_summary` | Aggregates item-level information at order level |
| `analytics.payment_summary` | Aggregates payment information at order level |
| `analytics.order_master` | Consolidates order, customer, item and payment information |
| `analytics.customer_analytics` | Customer-level purchasing information |
| `analytics.product_analytics` | Product-level sales and product characteristics |
| `analytics.seller_analytics` | Seller-level performance information |
| `analytics.review_analytics` | Review scores and delivery-related metrics |
| `analytics.monthly_sales` | Monthly sales and order summaries |

Important preparation decision: order items and payments were aggregated separately before joining them to orders. This avoids one-to-many join fanout and inflated revenue or payment totals.

The analytical views were loaded into Python as Pandas DataFrames.

## 4. Python Environment and Data Loading

The Python environment includes:

- pandas
- numpy
- matplotlib
- seaborn
- sqlalchemy
- psycopg2-binary
- python-dotenv
- jupyter

A SQLAlchemy connection to PostgreSQL was established using environment variables stored in `.env`.

The following DataFrames were loaded:

| DataFrame | Shape |
|---|---|
| `orders` | (99,441, 21) |
| `customers` | (96,096, 11) |
| `products` | (32,951, 13) |
| `sellers` | (3,095, 9) |
| `reviews` | (99,224, 15) |
| `monthly_sales` | (25, 10) |
| `payments` | (99,440, 5) |
| `items` | (98,666, 7) |

Note: Jupyter kernel restarts clear Python variables. The data remains in PostgreSQL and can be reloaded from the analytical views.

## 5. Data Quality Audit

The following checks were performed:

- DataFrame shapes
- Data types
- Exact duplicate rows
- Duplicate key checks
- Missing values by column

No exact duplicate rows or duplicate keys were reported in the final audit.

However, missing values were identified. These were investigated rather than automatically removed.

### 5.1 Orders

| Column | Missing values |
|---|---:|
| `order_approved_at` | 160 |
| `order_delivered_carrier_date` | 1,783 |
| `order_delivered_customer_date` | 2,965 |
| `total_items` | 775 |
| `unique_products` | 775 |
| `unique_sellers` | 775 |
| `product_revenue` | 775 |
| `freight_value` | 775 |
| `total_item_value` | 775 |
| `payment_count` | 1 |
| `total_payment` | 1 |
| `avg_installments` | 1 |
| `payment_methods` | 1 |

The missing item-summary values occur in orders without matching item records. One order is missing its payment summary.

The delivery-date status breakdowns showed that most missing delivery timestamps belong to orders that were not delivered or had not completed the delivery process.

There were also eight delivered orders with missing delivery timestamps. These should be documented as incomplete records, not assigned invented dates.

### 5.2 Customers

`avg_product_revenue_per_order`: 676 missing values.

Customer-type breakdown:

- One-time customers: 668
- Repeat customers: 8

These customers may have no qualifying orders with recorded product revenue. Missing values are retained.

### 5.3 Products

| Column | Missing values |
|---|---:|
| `product_category_name` | 610 |
| `product_name_lenght` | 610 |
| `product_description_lenght` | 610 |
| `product_photos_qty` | 610 |
| `product_weight_g` | 2 |

The missing product attributes are retained. For category-based analysis, missing categories may be represented by an `Unknown` label without changing the original source data.

### 5.4 Sellers

No missing values.

### 5.5 Reviews

| Column | Missing values |
|---|---:|
| `review_comment_title` | 87,656 |
| `review_comment_message` | 58,247 |
| `order_delivered_customer_date` | 2,865 |
| `delivery_days` | 2,865 |
| `delivery_delay_days` | 2,865 |

Missing review comments are normal because customers are not required to provide written feedback.

Missing delivery metrics are retained where delivery information is unavailable.

### 5.6 Monthly Sales

| Column | Missing values |
|---|---:|
| `total_product_revenue` | 1 |
| `delivered_product_revenue` | 2 |
| `total_freight` | 1 |
| `average_product_revenue_per_order` | 1 |

September and October 2018 are incomplete periods at the end of the dataset. They should not be interpreted as complete months or used uncritically in monthly trend comparisons.

### 5.7 Payments and Items

Neither DataFrame contains missing values in the final audit.

## 6. Preprocessing Decisions

The following decisions have been made:

1. Do not delete orders simply because item or payment information is missing.
2. Do not fill missing delivery timestamps with arbitrary dates.
3. Do not automatically replace missing individual order revenue with zero.
4. Preserve missing product descriptions, weights and photo counts.
5. Preserve missing review comments.
6. Use an `Unknown` category label when necessary for product category grouping.
7. Handle incomplete monthly aggregate values only within the relevant analysis.
8. Do not automatically remove legitimate high-value orders as statistical outliers.
9. Use January 2017 to August 2018 for monthly trends.
10. Document missing data and analysis-specific exclusions.

**Important distinction:** Missing values do not necessarily indicate invalid records. They can represent unavailable information or an event that did not occur.

## 7. Initial Python Analysis: Revenue Distribution

Order-level product revenue was investigated.

| Metric | Value |
|---|---:|
| Total recorded product revenue | BRL 13,591,643.70 |
| Mean order product revenue | BRL 137.75 |
| Median order product revenue | BRL 86.90 |
| Minimum | BRL 0.85 |
| Maximum | BRL 13,440.00 |
| Standard deviation | BRL 210.65 |
| Skewness | 9.73 |

Revenue percentiles:

| Percentile | Revenue (BRL) |
|---|---:|
| 25th | 45.90 |
| 50th | 86.90 |
| 75th | 149.90 |
| 90th | 269.90 |
| 95th | 399.90 |
| 99th | 998.90 |

### Initial conclusion

Order-level product revenue is strongly right-skewed. The mean is considerably higher than the median, indicating that a relatively small number of high-value orders influence the average.

High-value orders should be investigated rather than automatically deleted.

Recorded product revenue is not profit. The dataset does not provide procurement costs needed to calculate actual profit.

Delivered product revenue was calculated as approximately BRL 13,221,498.11.

## 8. Initial Python Analysis: Monthly Sales

The monthly sales DataFrame was converted to a proper datetime format and sorted chronologically.

Monthly trends use January 2017 to August 2018. The 2016 months are sparse or missing, and September-October 2018 are incomplete.

### Findings

- November 2017 recorded approximately BRL 987,765 in delivered product revenue and 7,289 delivered orders.
- Monthly delivered average order value was approximately BRL 124-149.
- Monthly delivered revenue levelled off in January-August 2018, at approximately BRL 0.83-0.98 million.

January-August 2018 compared with January-August 2017:

| Metric | Change |
|---|---:|
| Delivered orders | +139.9% |
| Delivered product revenue | +141.1% |
| Delivered average order value | +0.5% |

### Conclusion

Revenue growth was accompanied by higher order volume rather than a higher average order value. This is an observed relationship, not proof of causation.

## 9. Project Status

**Completed:** database setup, analytical views, data quality audit, and notebooks for sales, customers, products, sellers and reviews.
Analysis and Power BI dashboard complete. Findings are summarised in the README and in notebooks 04-06 and 08.