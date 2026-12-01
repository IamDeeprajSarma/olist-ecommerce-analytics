-- Ranking queries. All figures use delivered orders and exclude freight.
-- Run after 04_views.sql.

-- 1. Top 10 product categories by revenue
SELECT
    RANK() OVER (ORDER BY SUM(delivered_product_revenue) DESC) AS revenue_rank,
    category_english AS category,
    SUM(delivered_product_revenue) AS revenue,
    SUM(delivered_items_sold) AS items_sold
FROM analytics.product_analytics
GROUP BY category_english
ORDER BY revenue_rank, category
LIMIT 10;

-- 2. Top 10 sellers by revenue, with each seller's share of the total
SELECT
    RANK() OVER (ORDER BY delivered_product_revenue DESC) AS revenue_rank,
    seller_id,
    seller_state,
    delivered_orders,
    delivered_product_revenue AS revenue,
    ROUND(
        100.0 * delivered_product_revenue
        / SUM(delivered_product_revenue) OVER (),
        2
    ) AS revenue_share_pct
FROM analytics.seller_analytics
ORDER BY revenue_rank, seller_id
LIMIT 10;

-- 3. Top 3 products within each category
WITH ranked AS (
    SELECT
        category_english AS category,
        product_id,
        delivered_product_revenue AS revenue,
        DENSE_RANK() OVER (
            PARTITION BY category_english
            ORDER BY delivered_product_revenue DESC
        ) AS rank_in_category
    FROM analytics.product_analytics
    WHERE delivered_items_sold > 0
)
SELECT category, rank_in_category, product_id, revenue
FROM ranked
WHERE rank_in_category <= 3
ORDER BY category, rank_in_category, product_id;

-- 4. Customer states ranked by revenue
SELECT
    RANK() OVER (ORDER BY SUM(product_revenue) DESC) AS revenue_rank,
    customer_state,
    COUNT(*) AS delivered_orders,
    SUM(product_revenue) AS revenue,
    ROUND(
        100.0 * SUM(product_revenue) / SUM(SUM(product_revenue)) OVER (),
        2
    ) AS revenue_share_pct
FROM analytics.order_master
WHERE order_status = 'delivered'
GROUP BY customer_state
ORDER BY revenue_rank, customer_state;

-- 5. Months ranked by revenue, with change from the previous month
SELECT
    sales_month,
    delivered_product_revenue AS revenue,
    RANK() OVER (ORDER BY delivered_product_revenue DESC) AS revenue_rank,
    ROUND(
        100.0 * (
            delivered_product_revenue
            / NULLIF(LAG(delivered_product_revenue)
                     OVER (ORDER BY sales_month), 0)
            - 1
        ),
        1
    ) AS change_from_previous_pct
FROM analytics.monthly_sales
WHERE sales_month BETWEEN DATE '2017-01-01' AND DATE '2018-08-01'
ORDER BY sales_month;
