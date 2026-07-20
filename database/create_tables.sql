/*
===========================================================
Project: Olist E-Commerce Product Analytics

Author: Ovidha Das

Database: PostgreSQL

Description:
This script creates the relational database schema
for the Olist Brazilian E-Commerce dataset.

The schema is designed to support product analytics,
revenue analysis, customer retention, funnel analysis,
and delivery performance reporting.

===========================================================
*/
-- 1. Customer Table
CREATE TABLE customers (
    customer_id VARCHAR(50) PRIMARY KEY,
    customer_unique_id VARCHAR(50) NOT NULL,
    customer_zip_code_prefix INTEGER,
    customer_city VARCHAR(100),
    customer_state CHAR(2)
);

CREATE INDEX idx_customers_unique_id ON customers(customer_unique_id);

-- 2. Sellers Table 
CREATE TABLE sellers (
    seller_id VARCHAR(50) PRIMARY KEY,
    seller_zip_code_prefix INTEGER,
    seller_city VARCHAR(100),
    seller_state CHAR(2)
);

-- 3. Products Table
CREATE TABLE products (
    product_id VARCHAR(50) PRIMARY KEY,
    product_category_name VARCHAR(100),
    product_name_length INTEGER,
    product_description_length INTEGER,
    product_photos_qty INTEGER,
    product_weight_g INTEGER,
    product_length_cm INTEGER,
    product_height_cm INTEGER,
    product_width_cm INTEGER
);

-- 4. Products Category Name Translation Table
CREATE TABLE product_category_translation (
    product_category_name VARCHAR(100) PRIMARY KEY,
    product_category_name_english VARCHAR(100)
);

-- 5. Geolocation
CREATE TABLE geolocation (
    geolocation_zip_code_prefix INTEGER,
    geolocation_lat NUMERIC(10,6),
    geolocation_lng NUMERIC(10,6),
    geolocation_city VARCHAR(100),
    geolocation_state CHAR(2)
);

-- 6. Orders Table
CREATE TABLE orders (
    order_id                      VARCHAR(50) PRIMARY KEY,
    customer_id                   VARCHAR(50) NOT NULL REFERENCES customers(customer_id),
    order_status                  VARCHAR(20),
    order_purchase_timestamp      TIMESTAMP,
    order_approved_at             TIMESTAMP,
    order_delivered_carrier_date  TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP
);

CREATE INDEX idx_orders_customer_id ON orders(customer_id);
CREATE INDEX idx_orders_purchase_ts ON orders(order_purchase_timestamp);

-- 7. Order Items Table

CREATE TABLE order_items (
    order_id        VARCHAR(50) NOT NULL REFERENCES orders(order_id),
    order_item_id   INT NOT NULL,
    product_id      VARCHAR(50) NOT NULL REFERENCES products(product_id),
    seller_id       VARCHAR(50) NOT NULL REFERENCES sellers(seller_id),
    shipping_limit_date TIMESTAMP,
    price           NUMERIC(10,2),
    freight_value   NUMERIC(10,2),
    PRIMARY KEY (order_id, order_item_id)
);
CREATE INDEX idx_order_items_order_id ON order_items(order_id);
CREATE INDEX idx_order_items_product_id ON order_items(product_id);
CREATE INDEX idx_order_items_seller_id ON order_items(seller_id);


-- 8. Order Payments Table
CREATE TABLE order_payments (
    order_id             VARCHAR(50) NOT NULL REFERENCES orders(order_id),
    payment_sequential   INT NOT NULL,
    payment_type         VARCHAR(20),
    payment_installments INT,
    payment_value        NUMERIC(10,2),
    PRIMARY KEY (order_id, payment_sequential)
);
CREATE INDEX idx_order_payments_order_id ON order_payments(order_id);

-- 9. Order Reviews Table
CREATE TABLE order_reviews (
    review_id     VARCHAR(50),
    order_id      VARCHAR(50) NOT NULL REFERENCES orders(order_id),
    review_score  INT,
	review_comment_title	TEXT, 
	review_comment_message TEXT,
    review_creation_date    TIMESTAMP,
    review_answer_timestamp TIMESTAMP,
    PRIMARY KEY (review_id, order_id)
);
CREATE INDEX idx_order_reviews_order_id ON order_reviews(order_id);
 
