
-- 1. Create the order-items aggregation

CREATE OR REPLACE VIEW analytics.order_item_summary AS
SELECT
    order_id,
    COUNT(*) AS total_items,
    COUNT(DISTINCT product_id) AS unique_products,
    COUNT(DISTINCT seller_id) AS unique_sellers,
    SUM(price) AS product_revenue,
    SUM(freight_value) AS freight_value,
    SUM(price + freight_value) AS total_item_value
FROM raw.order_items
GROUP BY order_id;

-- 2. Create the payment summary

CREATE OR REPLACE VIEW analytics.payment_summary AS
SELECT
    order_id,
    COUNT(*) AS payment_count,
    SUM(payment_value) AS total_payment,
    AVG(payment_installments) AS avg_installments,
    STRING_AGG(DISTINCT payment_type, ', ') AS payment_methods
FROM raw.order_payments
GROUP BY order_id;

-- 3. Build the order-level analytical view

CREATE OR REPLACE VIEW analytics.order_master AS
SELECT
    o.order_id,
    o.customer_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,

    o.order_status,
    o.order_purchase_timestamp,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,

    i.total_items,
    i.unique_products,
    i.unique_sellers,
    i.product_revenue,
    i.freight_value,
    i.total_item_value,

    p.payment_count,
    p.total_payment,
    p.avg_installments,
    p.payment_methods

FROM raw.orders o

LEFT JOIN raw.customers c
    ON o.customer_id = c.customer_id

LEFT JOIN analytics.order_item_summary i
    ON o.order_id = i.order_id

LEFT JOIN analytics.payment_summary p
    ON o.order_id = p.order_id;


-- 4. Customer analytics
-- total_* columns include all order statuses; delivered_* columns do not.

CREATE OR REPLACE VIEW analytics.customer_analytics AS
SELECT
    customer_unique_id,

    STRING_AGG(DISTINCT customer_city, ', ') AS customer_cities,
    STRING_AGG(DISTINCT customer_state, ', ') AS customer_states,

    COUNT(DISTINCT order_id) AS total_orders,

    COUNT(DISTINCT order_id)
        FILTER (WHERE order_status = 'delivered') AS delivered_orders,

    MIN(order_purchase_timestamp) AS first_purchase,
    MAX(order_purchase_timestamp) AS last_purchase,

    COALESCE(SUM(product_revenue), 0) AS total_product_revenue,

    COALESCE(SUM(freight_value), 0) AS total_freight,

    AVG(product_revenue) AS avg_product_revenue_per_order,

    CASE
        WHEN COUNT(DISTINCT order_id) > 1 THEN 'Repeat Customer'
        ELSE 'One-time Customer'
    END AS customer_type,

    COALESCE(
        SUM(product_revenue) FILTER (WHERE order_status = 'delivered'),
        0
    ) AS delivered_product_revenue

FROM analytics.order_master
GROUP BY customer_unique_id;

-- 5. Product analytics

CREATE OR REPLACE VIEW analytics.product_analytics AS
SELECT
    p.product_id,

    p.product_category_name,

    COALESCE(
        ct.product_category_name_english,
        p.product_category_name,
        'Unknown'
    ) AS category_english,

    p.product_name_lenght,
    p.product_description_lenght,
    p.product_photos_qty,

    p.product_weight_g,

    COUNT(oi.order_id) AS total_items_sold,

    COUNT(DISTINCT oi.order_id) AS total_orders,

    COUNT(DISTINCT oi.seller_id) AS total_sellers,

    SUM(oi.price) AS total_product_revenue,

    SUM(oi.freight_value) AS total_freight,

    AVG(oi.price) AS average_selling_price,

    COUNT(oi.order_id)
        FILTER (WHERE o.order_status = 'delivered') AS delivered_items_sold,

    COALESCE(
        SUM(oi.price) FILTER (WHERE o.order_status = 'delivered'),
        0
    ) AS delivered_product_revenue,

    COUNT(DISTINCT oi.order_id)
        FILTER (WHERE o.order_status = 'delivered') AS delivered_orders,

    AVG(oi.price)
        FILTER (WHERE o.order_status = 'delivered') AS delivered_average_price

FROM raw.products p

LEFT JOIN raw.order_items oi
    ON p.product_id = oi.product_id

LEFT JOIN raw.orders o
    ON oi.order_id = o.order_id

LEFT JOIN raw.category_translation ct
    ON p.product_category_name = ct.product_category_name

GROUP BY
    p.product_id,
    p.product_category_name,
    ct.product_category_name_english,
    p.product_name_lenght,
    p.product_description_lenght,
    p.product_photos_qty,
    p.product_weight_g;



-- 6. Seller analytics

CREATE OR REPLACE VIEW analytics.seller_analytics AS
SELECT
    s.seller_id,
    s.seller_city,
    s.seller_state,

    COUNT(oi.order_id) AS total_items_sold,

    COUNT(DISTINCT oi.order_id) AS total_orders,

    COUNT(DISTINCT oi.product_id) AS unique_products_sold,

    SUM(oi.price) AS total_product_revenue,

    SUM(oi.freight_value) AS total_freight,

    AVG(oi.price) AS average_selling_price,

    COUNT(oi.order_id)
        FILTER (WHERE o.order_status = 'delivered') AS delivered_items_sold,

    COALESCE(
        SUM(oi.price) FILTER (WHERE o.order_status = 'delivered'),
        0
    ) AS delivered_product_revenue,

    COUNT(DISTINCT oi.order_id)
        FILTER (WHERE o.order_status = 'delivered') AS delivered_orders,

    AVG(oi.price)
        FILTER (WHERE o.order_status = 'delivered') AS delivered_average_price

FROM raw.sellers s

LEFT JOIN raw.order_items oi
    ON s.seller_id = oi.seller_id

LEFT JOIN raw.orders o
    ON oi.order_id = o.order_id

GROUP BY
    s.seller_id,
    s.seller_city,
    s.seller_state;


-- 7. Review analytics

CREATE OR REPLACE VIEW analytics.review_analytics AS
SELECT
    r.review_id,
    r.order_id,

    om.customer_unique_id,
    om.customer_state,

    r.review_score,

    r.review_comment_title,
    r.review_comment_message,

    r.review_creation_date,
    r.review_answer_timestamp,

    om.order_purchase_timestamp,
    om.order_delivered_customer_date,
    om.order_estimated_delivery_date,

    ROUND(
        EXTRACT(EPOCH FROM (
            om.order_delivered_customer_date -
            om.order_purchase_timestamp
        )) / 86400.0,
        2
    ) AS delivery_days,

    -- Whole calendar days: 0 means delivered on the estimated date.
    (
        om.order_delivered_customer_date::DATE -
        om.order_estimated_delivery_date::DATE
    )::NUMERIC AS delivery_delay_days,

    CASE
        WHEN om.order_delivered_customer_date IS NULL
            THEN 'Not Delivered'

        WHEN om.order_delivered_customer_date::DATE >
             om.order_estimated_delivery_date::DATE
            THEN 'Late'

        ELSE 'On Time'
    END AS delivery_status

FROM raw.order_reviews r

LEFT JOIN analytics.order_master om
    ON r.order_id = om.order_id;


-- 8. Monthly sales analytics

CREATE OR REPLACE VIEW analytics.monthly_sales AS
SELECT
    DATE_TRUNC(
        'month',
        order_purchase_timestamp
    )::DATE AS sales_month,

    COUNT(*) AS total_orders,

    COUNT(*) FILTER (
        WHERE order_status = 'delivered'
    ) AS delivered_orders,

    COUNT(*) FILTER (
        WHERE order_status = 'canceled'
    ) AS cancelled_orders,

    COUNT(DISTINCT customer_unique_id) AS unique_customers,

    SUM(product_revenue) AS total_product_revenue,

    SUM(product_revenue) FILTER (
        WHERE order_status = 'delivered'
    ) AS delivered_product_revenue,

    SUM(freight_value) AS total_freight,

    SUM(total_payment) AS total_payment,

    AVG(product_revenue) AS average_product_revenue_per_order

FROM analytics.order_master

GROUP BY
    DATE_TRUNC('month', order_purchase_timestamp);


