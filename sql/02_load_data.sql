-- Run with psql from the project root. CSV files go in the data/ folder.

\copy raw.customers FROM 'data/olist_customers_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.orders FROM 'data/olist_orders_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.products FROM 'data/olist_products_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.sellers FROM 'data/olist_sellers_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.order_items FROM 'data/olist_order_items_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.order_payments FROM 'data/olist_order_payments_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.order_reviews FROM 'data/olist_order_reviews_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.category_translation FROM 'data/product_category_name_translation.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- Two categories have no English translation in the source file.
-- The Portuguese name is used as the fallback.
INSERT INTO raw.category_translation (product_category_name, product_category_name_english)
SELECT v.name, v.name
FROM (VALUES
    ('pc_gamer'),
    ('portateis_cozinha_e_preparadores_de_alimentos')
) AS v(name)
WHERE NOT EXISTS (
    SELECT 1 FROM raw.category_translation t
    WHERE t.product_category_name = v.name
);
