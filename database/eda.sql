/*
============================================================
EDA / DATA VALIDATION
Olist E-Commerce Project
============================================================
*/


-- 1. Row counts across all tables
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL
SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL
SELECT 'products', COUNT(*) FROM products
UNION ALL
SELECT 'product_category_translation', COUNT(*) FROM product_category_translation
UNION ALL
SELECT 'geolocation', COUNT(*) FROM geolocation
UNION ALL
SELECT 'orders', COUNT(*) FROM orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL
SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL
SELECT 'order_reviews', COUNT(*) FROM order_reviews;


-- 2. customer_id vs customer_unique_id — confirms 1:1 order-to-customer_id, and reveals repeat customers via customer_unique_id

SELECT COUNT(*) AS total_rows, COUNT(DISTINCT customer_id) AS distinct_customer_ids
FROM orders;

SELECT COUNT(*) AS total_rows, COUNT(DISTINCT customer_unique_id) AS distinct_people
FROM customers;

-- 3. Null audits (all tables)

SELECT
    COUNT(*) AS total_rows,
    COUNT(*) - COUNT(customer_id) AS nulls_customer_id,
    COUNT(*) - COUNT(order_status) AS nulls_order_status,
    COUNT(*) - COUNT(order_purchase_timestamp) AS nulls_purchase_timestamp,
    COUNT(*) - COUNT(order_approved_at) AS nulls_approved_at,
    COUNT(*) - COUNT(order_delivered_carrier_date) AS nulls_delivered_carrier,
    COUNT(*) - COUNT(order_delivered_customer_date) AS nulls_delivered_customer,
    COUNT(*) - COUNT(order_estimated_delivery_date) AS nulls_estimated_delivery
FROM orders;

SELECT
    COUNT(*) AS total_rows,
    COUNT(*) - COUNT(product_id) AS nulls_product_id,
    COUNT(*) - COUNT(seller_id) AS nulls_seller_id,
    COUNT(*) - COUNT(price) AS nulls_price,
    COUNT(*) - COUNT(freight_value) AS nulls_freight_value
FROM order_items;

SELECT
    COUNT(*) AS total_rows,
    COUNT(*) - COUNT(payment_type) AS nulls_payment_type,
    COUNT(*) - COUNT(payment_installments) AS nulls_payment_installments,
    COUNT(*) - COUNT(payment_value) AS nulls_payment_value
FROM order_payments;

SELECT
    COUNT(*) AS total_rows,
    COUNT(*) - COUNT(review_score) AS nulls_review_score
FROM order_reviews;

SELECT
    COUNT(*) AS total_rows,
    COUNT(*) - COUNT(product_category_name) AS nulls_category
FROM products;

SELECT
    COUNT(*) AS total_rows,
    COUNT(*) - COUNT(customer_unique_id) AS nulls_unique_id,
    COUNT(*) - COUNT(customer_state) AS nulls_state
FROM customers;

-- 4. Date range check

SELECT
    MIN(order_purchase_timestamp) AS earliest_order,
    MAX(order_purchase_timestamp) AS latest_order
FROM orders;

-- 5. Categorical value checks (order_status, payment_type)
SELECT order_status, COUNT(*) AS order_count
FROM orders
GROUP BY order_status
ORDER BY order_count DESC;

SELECT payment_type, COUNT(*) AS payment_count
FROM order_payments
GROUP BY payment_type
ORDER BY payment_count DESC;

-- 6. Numeric range checks (price, freight, payment, review_score)
SELECT
    MIN(price) AS min_price, MAX(price) AS max_price, ROUND(AVG(price)::numeric,2) AS avg_price,
    MIN(freight_value) AS min_freight, MAX(freight_value) AS max_freight, ROUND(AVG(freight_value)::numeric,2) AS avg_freight
FROM order_items;


SELECT
    MIN(payment_value) AS min_payment, MAX(payment_value) AS max_payment, ROUND(AVG(payment_value)::numeric,2) AS avg_payment
FROM order_payments;

SELECT
    MIN(review_score) AS min_score, MAX(review_score) AS max_score, ROUND(AVG(review_score)::numeric,2) AS avg_score
FROM order_reviews;

-- 7. Zero-payment investigation
SELECT payment_type, COUNT(*) AS zero_payment_count
FROM order_payments
WHERE payment_value = 0
GROUP BY payment_type
ORDER BY zero_payment_count DESC;


-- 8. Business-logic timestamp sequencing checks
SELECT
    SUM(CASE WHEN order_approved_at < order_purchase_timestamp THEN 1 ELSE 0 END) AS approved_before_purchase,
    SUM(CASE WHEN order_delivered_carrier_date < order_approved_at THEN 1 ELSE 0 END) AS shipped_before_approved,
    SUM(CASE WHEN order_delivered_customer_date < order_delivered_carrier_date THEN 1 ELSE 0 END) AS delivered_before_shipped
FROM orders;

-- 9. Deep-dive: shipped_before_approved gap distribution + outliers
SELECT order_id, order_status, order_purchase_timestamp, order_approved_at, order_delivered_carrier_date,
order_approved_at-order_delivered_carrier_date as time_difference
FROM orders
WHERE order_delivered_carrier_date < order_approved_at
ORDER BY order_approved_at DESC;

SELECT
    MIN(order_approved_at - order_delivered_carrier_date) AS smallest_gap,
    MAX(order_approved_at - order_delivered_carrier_date) AS largest_gap,
    AVG(order_approved_at - order_delivered_carrier_date) AS avg_gap
FROM orders
WHERE order_delivered_carrier_date < order_approved_at;

SELECT
    CASE
        WHEN order_approved_at - order_delivered_carrier_date < INTERVAL '1 day' THEN 'under_1_day'
        WHEN order_approved_at - order_delivered_carrier_date < INTERVAL '7 days' THEN '1_to_7_days'
        ELSE 'over_7_days'
    END AS gap_bucket,
    COUNT(*) AS order_count
FROM orders
WHERE order_delivered_carrier_date < order_approved_at
GROUP BY gap_bucket
ORDER BY order_count DESC;

 --10. Deep-dive: delivered_before_shipped rows
SELECT order_id, order_status, order_delivered_carrier_date, order_delivered_customer_date,
       order_delivered_carrier_date - order_delivered_customer_date AS gap
FROM orders
WHERE order_delivered_customer_date < order_delivered_carrier_date
ORDER BY gap DESC;

-- 11. Deep-dive: extreme carrier/approval outliers (>7 days)
SELECT order_id, order_status, order_approved_at, order_delivered_carrier_date,
       order_approved_at - order_delivered_carrier_date AS gap
FROM orders
WHERE order_delivered_carrier_date < order_approved_at
  AND order_approved_at - order_delivered_carrier_date > INTERVAL '7 days'
ORDER BY gap DESC
LIMIT 10;