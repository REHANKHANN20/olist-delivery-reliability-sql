USE olist_sql_project;

SELECT 'Delivered missing date' AS check_name, COUNT(*) AS result
FROM orders WHERE order_status = 'delivered' AND order_delivered_customer_date IS NULL
UNION ALL
SELECT 'Canceled with delivery date', COUNT(*)
FROM orders WHERE order_status = 'canceled' AND order_delivered_customer_date IS NOT NULL
UNION ALL
SELECT 'Duplicate order IDs', COUNT(*) - COUNT(DISTINCT order_id) FROM orders
UNION ALL
SELECT 'Orphan order items', COUNT(*) FROM order_items oi 
LEFT JOIN orders o ON oi.order_id = o.order_id
WHERE o.order_id IS NULL;


-- 1. Payments without matching orders
SELECT 'Orphan payments' AS check_name, COUNT(*) AS result
FROM order_payments p
LEFT JOIN orders o ON p.order_id = o.order_id
WHERE o.order_id IS NULL
UNION ALL
-- 2. Reviews without matching orders
SELECT 'Orphan reviews', COUNT(*)
FROM order_reviews r LEFT JOIN orders o ON r.order_id = o.order_id
WHERE o.order_id IS NULL
UNION ALL
-- 3. Invalid review scores
SELECT 'Invalid review scores', COUNT(*)
FROM order_reviews
WHERE review_score NOT BETWEEN 1 AND 5 OR review_score IS NULL
UNION ALL
-- 4. Invalid order item prices
SELECT 'Invalid item prices', COUNT(*)
FROM order_items
WHERE price IS NULL OR price < 0
UNION ALL
-- 5. Invalid payment amounts
SELECT 'Invalid payment amounts', COUNT(*)
FROM order_payments
WHERE payment_value IS NULL OR payment_value < 0;