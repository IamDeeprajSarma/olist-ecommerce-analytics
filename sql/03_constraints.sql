-- ADDING PRIMARY KEY

ALTER TABLE raw.customers
ADD CONSTRAINT pk_customers
PRIMARY KEY (customer_id);

ALTER TABLE raw.orders
ADD CONSTRAINT pk_orders
PRIMARY KEY (order_id);

ALTER TABLE raw.order_items
ADD CONSTRAINT pk_order_items
PRIMARY KEY (order_id, order_item_id);

ALTER TABLE raw.order_payments
ADD CONSTRAINT pk_order_payments
PRIMARY KEY (order_id, payment_sequential);

ALTER TABLE raw.products
ADD CONSTRAINT pk_products
PRIMARY KEY (product_id);

ALTER TABLE raw.sellers
ADD CONSTRAINT pk_sellers
PRIMARY KEY (seller_id);

ALTER TABLE raw.category_translation
ADD CONSTRAINT pk_category_translation
PRIMARY KEY (product_category_name);

-- order_reviews needs a composite key: review_id alone is not unique

ALTER TABLE raw.order_reviews
ADD CONSTRAINT pk_order_reviews
PRIMARY KEY (review_id, order_id);



-- CREATING FOREIGN KEYS

ALTER TABLE raw.orders
ADD CONSTRAINT fk_orders_customers
FOREIGN KEY (customer_id)
REFERENCES raw.customers(customer_id);

ALTER TABLE raw.order_items
ADD CONSTRAINT fk_items_orders
FOREIGN KEY (order_id)
REFERENCES raw.orders(order_id);

ALTER TABLE raw.order_items
ADD CONSTRAINT fk_items_products
FOREIGN KEY (product_id)
REFERENCES raw.products(product_id);

ALTER TABLE raw.order_items
ADD CONSTRAINT fk_items_sellers
FOREIGN KEY (seller_id)
REFERENCES raw.sellers(seller_id);

ALTER TABLE raw.order_payments
ADD CONSTRAINT fk_payments_orders
FOREIGN KEY (order_id)
REFERENCES raw.orders(order_id);

ALTER TABLE raw.order_reviews
ADD CONSTRAINT fk_reviews_orders
FOREIGN KEY (order_id)
REFERENCES raw.orders(order_id);

ALTER TABLE raw.products
ADD CONSTRAINT fk_products_categories
FOREIGN KEY (product_category_name)
REFERENCES raw.category_translation(product_category_name);
