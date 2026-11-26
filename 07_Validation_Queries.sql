USE olist_sql_project;

SELECT COUNT(*) AS total_delivered_orders,
SUM( CASE WHEN order_delivered_customer_date IS NULL THEN 1 ELSE 0 END) AS missing_delivery_dates,
SUM(CASE WHEN order_delivered_customer_date IS NOT NULL AND order_estimated_delivery_date IS NOT NULL THEN 1 ELSE 0 END ) AS eligible_orders,
SUM( CASE WHEN DATE(order_delivered_customer_date) > DATE(order_estimated_delivery_date) THEN 1 ELSE 0 END) AS late_orders
FROM orders WHERE order_status = 'delivered';


WITH eligible_orders AS (
SELECT order_id FROM orders
WHERE order_status = 'delivered'
	AND order_delivered_customer_date IS NOT NULL
	AND order_estimated_delivery_date IS NOT NULL)
SELECT COUNT(*) AS rows_after_join,
COUNT(DISTINCT o.order_id) AS unique_orders,
COUNT(*) - COUNT(DISTINCT o.order_id) AS extra_join_rows
FROM eligible_orders o
LEFT JOIN order_items oi ON o.order_id = oi.order_id
LEFT JOIN order_payments p ON o.order_id = p.order_id;
    

WITH eligible_orders AS (
SELECT order_id FROM orders
WHERE order_status = 'delivered'
	AND order_delivered_customer_date IS NOT NULL
	AND order_estimated_delivery_date IS NOT NULL ),
correct_items AS (
SELECT SUM(oi.price) AS correct_item_value 
FROM eligible_orders e JOIN order_items oi ON e.order_id = oi.order_id ),
correct_payments AS (
SELECT SUM(p.payment_value) AS correct_payment_value
FROM eligible_orders e JOIN order_payments p ON e.order_id = p.order_id ),
incorrect_join AS (
SELECT SUM(oi.price) AS inflated_item_value, SUM(p.payment_value) AS inflated_payment_value
FROM eligible_orders e
LEFT JOIN order_items oi ON e.order_id = oi.order_id
LEFT JOIN order_payments p ON e.order_id = p.order_id )
SELECT
    ROUND(ci.correct_item_value, 2) AS correct_item_value,
    ROUND(ij.inflated_item_value, 2) AS joined_item_value,
    ROUND(ij.inflated_item_value - ci.correct_item_value, 2) AS item_overstatement,
    ROUND(cp.correct_payment_value, 2) AS correct_payment_value,
    ROUND(ij.inflated_payment_value, 2) AS joined_payment_value,
    ROUND(ij.inflated_payment_value - cp.correct_payment_value, 2) AS payment_overstatement
FROM correct_items ci CROSS JOIN correct_payments cp CROSS JOIN incorrect_join ij;


WITH review_per_order AS (
SELECT order_id, AVG(review_score) AS avg_score
FROM order_reviews GROUP BY order_id),
eligible_orders AS (
SELECT o.order_id,
CASE WHEN DATE(o.order_delivered_customer_date) >
DATE(o.order_estimated_delivery_date) THEN 'Late' ELSE 'On-Time' END AS delivery_status, r.avg_score
FROM orders o LEFT JOIN review_per_order r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered' 
AND o.order_delivered_customer_date IS NOT NULL AND o.order_estimated_delivery_date IS NOT NULL)
SELECT delivery_status, 
COUNT(*) AS eligible_orders, 
COUNT(avg_score) AS reviewed_orders,
COUNT(*) - COUNT(avg_score) AS missing_reviews,
ROUND(AVG(avg_score), 2) AS avg_rating,
ROUND( 100.0 * SUM(CASE WHEN avg_score <= 2 THEN 1 ELSE 0 END ) / NULLIF(COUNT(avg_score), 0),2) AS poor_rating_rate_pct
FROM eligible_orders GROUP BY delivery_status;