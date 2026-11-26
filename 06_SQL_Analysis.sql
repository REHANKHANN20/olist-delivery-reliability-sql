USE olist_sql_project;

# Business Question 01: How reliable is Olist's delivery performance?
with delivery_performance  as (
SELECT order_id, 
DATE(order_delivered_customer_date) AS actual_date, 
DATE(order_estimated_delivery_date) AS estimated_date 
from orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL AND order_estimated_delivery_date IS NOT NULL )
select COUNT(*) AS total_analyzed_orders,
SUM( CASE WHEN actual_date <= estimated_date
	THEN 1 ELSE 0 END ) AS on_time_orders,
SUM( CASE WHEN actual_date > estimated_date
	THEN 1 ELSE 0 END ) AS late_orders,
ROUND( 100.0 * SUM( CASE WHEN actual_date > estimated_date THEN 1 ELSE 0 END ) 
         / NULLIF(COUNT(*), 0),2 ) AS late_delivery_rate_pct,
ROUND( 100.0 * SUM( CASE WHEN actual_date <= estimated_date THEN 1 ELSE 0 END ) 
         / NULLIF(COUNT(*), 0),2 ) AS on_time_delivery_rate_pct
from delivery_performance;


-- Business question: Which customer cities have the highest late-delivery rates?
with city_delivery_performance as (
SELECT c.customer_city, c.customer_state, 
DATE(o.order_delivered_customer_date) AS actual_date, 
DATE(o.order_estimated_delivery_date) AS estimated_date
from customers c INNER JOIN orders o on c.customer_id = o.customer_id
where o.order_status = 'delivered' 
AND o.order_delivered_customer_date IS NOT NULL AND o.order_estimated_delivery_date IS NOT NULL )
select 
customer_city, customer_state, COUNT(*) AS total_delivered_orders, 
SUM(CASE WHEN DATE(actual_date) > DATE(estimated_date) THEN 1 ELSE 0 END) late_orders,
round(100.0 * SUM( CASE WHEN actual_date > estimated_date THEN 1 ELSE 0 END ) / NULLIF(COUNT(*), 0),2) as late_rate_per
from city_delivery_performance
group by customer_city, customer_state
having COUNT(*) >= 100 order by late_rate_per desc limit 10;


-- Business question: Which states contribute the most late deliveries, and how many days late are their orders?
with delivery_performance as (
SELECT c.customer_city, c.customer_state, 
DATE(o.order_delivered_customer_date) AS actual_date, 
DATE(o.order_estimated_delivery_date) AS estimated_date
from customers c INNER JOIN orders o on c.customer_id = o.customer_id
where o.order_status = 'delivered' 
AND o.order_delivered_customer_date IS NOT NULL AND o.order_estimated_delivery_date IS NOT NULL ),
state_summary as (
select customer_state, COUNT(*) AS total_delivered_orders,
SUM(CASE WHEN DATE(actual_date) > DATE(estimated_date) THEN 1 ELSE 0 END) as late_orders,
round(100.0 * SUM( CASE WHEN actual_date > estimated_date THEN 1 ELSE 0 END ) / NULLIF(COUNT(*), 0),2) as late_rate_per,
AVG(case when actual_date > estimated_date then DATEDIFF(actual_date, estimated_date) end) AS avg_delay_days 
from delivery_performance group by customer_state)
select *,
ROUND( 100.0 * late_orders /
    NULLIF(SUM(late_orders) OVER (), 0), 2
) AS contribution_pct
from state_summary
order by late_orders desc,late_rate_per desc limit 10;

select * from orders;
# Is delivery performance improving or getting worse over time?
with delivery_base  as (
select DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS purchase_month,
CASE WHEN date(order_delivered_customer_date) > date(order_estimated_delivery_date) THEN 1  ELSE 0 END AS is_late
from orders where order_status = 'delivered' 
AND order_delivered_customer_date IS NOT NULL AND order_estimated_delivery_date IS NOT NULL ),
monthly_summary as (
select purchase_month, count(*) as total_delivered_orders, sum(is_late) as late_orders from delivery_base
group by  purchase_month ),
monthly_rates as (
select purchase_month, total_delivered_orders, late_orders,
round((late_orders * 100.0) / total_delivered_orders, 2) AS late_delivery_rate_pct
from monthly_summary )
select purchase_month, total_delivered_orders, late_orders, late_delivery_rate_pct,
lag(late_delivery_rate_pct) over(order by purchase_month) as prev_month_late_rate_pct,
round(late_delivery_rate_pct - lag(late_delivery_rate_pct) over(order by purchase_month), 2) pct_point_change
from monthly_rates order by purchase_month asc;


# Which sellers are associated with the highest late-delivery rates?
with single_seller_orders as (
select order_id, MIN(seller_id) AS seller_id from order_items group by order_id having COUNT(DISTINCT seller_id) = 1)
select s.seller_id, s.seller_city, s.seller_state,
COUNT(DISTINCT o.order_id) as total_orders,
count(distinct case when DATE(o.order_delivered_customer_date) > DATE(o.order_estimated_delivery_date) then o.order_id end) as late_orders,
ROUND( COUNT(DISTINCT CASE 
	WHEN DATE(o.order_delivered_customer_date) > DATE(o.order_estimated_delivery_date) THEN o.order_id 
	END) * 100.0 / COUNT(DISTINCT o.order_id), 2) AS late_delivery_rate_pct
from single_seller_orders sso join orders o on sso.order_id = o.order_id
join sellers s on sso.seller_id = s.seller_id 
WHERE o.order_status = 'delivered' and o.order_delivered_customer_date IS NOT NULL and o.order_estimated_delivery_date IS NOT NULL
group by s.seller_id, s.seller_city, s.seller_state
having COUNT(DISTINCT o.order_id) >= 30
order by late_delivery_rate_pct desc limit 10;


select * from order_reviews;
# Business question: Kya late delivery hone par customers poor ratings dete hain?

with summary as
(select o.order_id, o.order_status, DATE(o.order_delivered_customer_date) AS actual_date, DATE(o.order_estimated_delivery_date) AS estimated_date,
r.review_score from orders o join (SELECT order_id, AVG(review_score) AS review_score FROM order_reviews GROUP BY order_id) r on o.order_id = r.order_id 
WHERE o.order_status = 'delivered' and o.order_delivered_customer_date IS NOT NULL and o.order_estimated_delivery_date IS NOT NULL)
select case WHEN actual_date <= estimated_date THEN 'On-Time' WHEN actual_date > estimated_date THEN 'Late' 
	   ELSE 'Pending' end as Delivery_Status,
       COUNT(order_id) AS total_reviewed_orders,
       round(avg(review_score),2) as avg_customer_rating,
       round( (SUM(
		     CASE WHEN review_score <= 2 THEN 1 ELSE 0 END) * 100.0) / NULLIF(COUNT(order_id), 0), 2) AS poor_rating_rate_pct
from summary
group by Delivery_Status;


# Business Question: Kya customers jo higher delivery charges pay karte hain, unke orders time par deliver hone ki probability zyada hai?
WITH freight_per_order AS (
SELECT order_id, SUM(freight_value) AS total_freight, SUM(price) AS order_value
    FROM order_items GROUP BY order_id),
delivery_base AS (
SELECT o.order_id, f.total_freight, f.order_value,
CASE WHEN DATE(o.order_delivered_customer_date) > DATE(o.order_estimated_delivery_date) THEN 1 ELSE 0 END AS is_late
FROM orders o LEFT JOIN freight_per_order f on o.order_id = f.order_id
WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL),
freight_segments AS (
SELECT *, CASE WHEN total_freight IS NULL OR total_freight < 0 THEN 'Unknown'
WHEN total_freight < 20 THEN 'Low' WHEN total_freight < 50 THEN 'Medium' ELSE 'High' END AS freight_band,
CASE WHEN total_freight IS NULL OR total_freight < 0 THEN 4
	 WHEN total_freight < 20 THEN 1
	 WHEN total_freight < 50 THEN 2 ELSE 3 END AS band_order
FROM delivery_base )
SELECT freight_band, COUNT(*) AS total_orders, SUM(is_late) AS late_orders,
ROUND( SUM(is_late) * 100.0 / NULLIF(COUNT(*), 0), 2 ) AS late_delivery_rate_pct,
ROUND(AVG(total_freight), 2) AS avg_freight,
ROUND(AVG(order_value), 2) AS avg_order_value
FROM freight_segments GROUP BY freight_band, band_order ORDER BY band_order;

select * from order_items