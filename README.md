# Olist E-Commerce Analytics

An analysis of the Brazilian E-Commerce Public Dataset by Olist using using PostgreSQL, Python and Power BI.

**Business question:** what drove sales on the marketplace, how do customers buy,
and where could the business improve?

## Key findings

| Area | Finding |
|---|---|
| Delivery and reviews | Late orders averaged **2.27 stars** against **4.29** on time; **62%** of late orders scored 1-2, against 9% |
| Growth | Jan-Aug 2018 vs Jan-Aug 2017: delivered orders **+139.9%**, product revenue **+141.1%**, average order value **+0.5%** |
| Trend | Monthly delivered revenue levelled off in Jan-Aug 2018 (about BRL 0.83-0.98 million) |
| Black Friday | 24 November 2017 had **1,147 delivered orders**, more than double any other day that month |
| Customers | Only **2.16%** of customers bought on two or more separate days |
| Sellers | The top **10%** of sellers earned **67.1%** of delivered product revenue |
| Geography | SP, RJ and MG produced **63.4%** of delivered product revenue |
| Products | Description length, photo count, weight and price showed almost no association with units sold |

## Recommendations

1. **Improve delivery reliability**, focusing on RJ (high volume, 11.9% late) and AL, MA and SE (highest late rates).
2. **Test ways to win a second purchase**, starting with high-value one-time customers.
3. **Retain top sellers**, because revenue depends heavily on them.
4. **Plan ahead for Black Friday** demand.

## Charts

![Review score by delivery timing](visuals/review_score_by_delivery.png)

![Monthly delivered revenue](visuals/monthly_delivered_revenue.png)

![Seller revenue concentration](visuals/final_seller_concentration.png)

## Dashboard

![Sales](visuals/dashboard_sales.png)
![Products and customers](visuals/dashboard_products.png)
![Delivery](visuals/dashboard_delivery.png)
![View the dashboard as a PDF](visuals/Olist%20Dashboard.pdf)

## Project structure

```text
olist-ecommerce-analytics/
├── notebooks/   01-08: extraction, audit, cleaning, analysis, charts, reviews
├── sql/         tables, data load, constraints, analytical views
├── src/         database connection and preparation functions
├── data/        source CSV files (not committed)
├── visuals/     exported charts
├── docs/        progress report
├── .env.example
└── requirements.txt
```

## Setup

1. Create and activate a virtual environment, then install the packages:

   ```bash
   pip install -r requirements.txt
   ```

2. Enter your PostgreSQL details.
3. Build the database. Download the
   [Olist dataset from Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce),
   put the CSV files in `data/`, then run from the project root:

   ```bash
   createdb olist_analytics
   psql -v ON_ERROR_STOP=1 -d olist_analytics -f sql/01_tables.sql
   psql -v ON_ERROR_STOP=1 -d olist_analytics -f sql/02_load_data.sql
   psql -v ON_ERROR_STOP=1 -d olist_analytics -f sql/03_constraints.sql
   psql -v ON_ERROR_STOP=1 -d olist_analytics -f sql/04_views.sql
   ```

   If the database already exists with data, run only `sql/04_views.sql`.
4. Start `jupyter lab` and run the notebooks in order.

## Definitions and limitations

- **Delivered** means `order_status = 'delivered'`.
- Monthly trends cover January 2017 to August 2018.
- Product revenue excludes freight and is not profit; cost data is unavailable.
- Relationships shown are associations, not proof of cause.
