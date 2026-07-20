/*
1. Revenue & Volume Trend
How has the business grown over time — both in terms of how many orders come in, 
and how much revenue those orders generate — and is that growth steady, seasonal, or declining?
*/


  SELECT 
    DATE_TRUNC('month', o.order_purchase_timestamp)::date AS order_month,
	count(distinct o.order_id) as order_count, 
	sum(oi.price+ oi.freight_value)::numeric as revenue,
	round(sum(oi.price+ oi.freight_value)/count(distinct o.order_id),2) as average_revenue
	from orders o
	left join order_items oi
	on o.order_id = oi.order_id
	group by order_month
	order by 1;

--Investigating NOV 2016's order count
select 
order_id FROM orders
where orders.order_purchase_timestamp > '2016-11-01' and orders.order_purchase_timestamp < '2016-11-30';

/*
2. Drop-off funnel analysis
At each stage of fulfilling an order, how many orders make it through, and where's the biggest drop-off? 
This tells us exactly where to focus improvement effort — payments, fulfillment, or shipping.
*/


--counting paid and shipped and delivered
select 
count(*)
from orders
where 
order_id in (select order_id from order_payments)
and 
order_delivered_carrier_date is not null
and 
order_delivered_customer_date is not null

-- Funnel Ananlysis

with funnel as(
SELECT 1 AS stage_order, 'placed' AS stage, COUNT(*) AS order_count
FROM orders
UNION ALL
SELECT 2, 'paid', COUNT(*)
FROM orders
WHERE order_id IN (SELECT order_id FROM order_payments)
UNION ALL
SELECT 3, 'shipped', COUNT(*)
FROM orders
WHERE order_delivered_carrier_date IS NOT NULL
  AND order_id IN (SELECT order_id FROM order_payments)
UNION ALL
SELECT 4, 'delivered', COUNT(*)
FROM orders
WHERE order_delivered_customer_date IS NOT NULL
  AND order_delivered_carrier_date IS NOT NULL
  AND order_id IN (SELECT order_id FROM order_payments)
ORDER BY stage_order
)
select stage_order, 
stage, 
order_count,
--lag(order_count) over(order by stage_order) as previous_stage_count,
round((order_count::numeric / lag(order_count) over(order by stage_order)) * 100,2) AS previous_stage_conversion_percent,
round((order_count::numeric / first_value(order_count) over(order by stage_order))*100,2) As overall_conversion_percent
from funnel;





/*
3. Cohort Analysis
*/


WITH customer_cohorts AS 
( 
	select c.customer_unique_id,
	date_trunc('month', min(o.order_purchase_timestamp))::date as cohort_month
	from orders o
	left join customers c
	on o.customer_id = c.customer_id
	group by 1
),

customer_orders as 
(
	select
	c.customer_unique_id,
	cc.cohort_month,
	(extract(YEAR from o.order_purchase_timestamp) - extract(Year from cc.cohort_month))*12 
	+ (EXTRACT(Month from o.order_purchase_timestamp) - extract(Month from cc.cohort_month)) as month_number
	from orders o
	left join customers c on c.customer_id = o.customer_id
	LEFT JOin customer_cohorts cc on c.customer_unique_id = cc.customer_unique_id
),

cohort_size AS
(
	select cohort_month,
	count(distinct customer_unique_id) as cohort_customers
	from customer_cohorts
	group by cohort_month
),

retention AS 
(
    SELECT cohort_month,
	month_number, 
	COUNT(DISTINCT customer_unique_id) AS active_customers
    FROM customer_orders
    GROUP BY cohort_month, month_number
)

SELECT
    r.cohort_month,
    cs.cohort_customers,
    r.month_number::integer as month_number,
    r.active_customers,
    ROUND(100.0 * r.active_customers / cs.cohort_customers, 1) AS retention_pct
FROM retention r
JOIN cohort_size cs ON cs.cohort_month = r.cohort_month
ORDER BY r.cohort_month, r.month_number
;


/* 
4. Average Order Value + Top Categories
On average, how much does a customer spend per order — and which product categories generate the most revenue?
This tells you both a single health-metric (AOV) and where the money actually comes from across your catalog.
*/
-- Overall Average Order Value(AOV)
with order_totals as (
SELECT
    o.order_id,
    SUM(oi.price + oi.freight_value) AS order_total
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.order_status <> 'canceled'
GROUP BY o.order_id
)
select 
round(avg(order_total)::numeric ,2)
from order_totals;

--Category-wise AOV and their ranks(order_total_per_catergory

select 
coalesce(t.product_category_name_english, p.product_category_name, 'uncategorized') as category,
SUM(oi.price + oi.freight_value) AS order_total_per_category,
count(distinct oi.order_id) as order_no_per_category,
round(SUM(oi.price + oi.freight_value)/count(distinct oi.order_id)::numeric, 2) as avg_order_value_per_category,
RANK() OVER (ORDER BY SUM(oi.price + oi.freight_value) DESC) AS revenue_rank
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN product_category_translation t ON t.product_category_name = p.product_category_name
WHERE o.order_status <> 'canceled'
group by coalesce(t.product_category_name_english, p.product_category_name, 'uncategorized')
order by revenue_rank

/*
5. Delivery Performance vs. Review Score
What % of orders are delivered late?
Does a late delivery correlate with a lower review score?
*/


select -- No of late orders 
count(*) as No_Of_Late_Orders
from(
select order_id
from orders
where order_delivered_customer_date > order_estimated_delivery_date
and order_status = 'delivered')

select 
count(*) as total_delivered_orders, 
sum(case when order_delivered_customer_date > order_estimated_delivery_date then 1 else 0 end) as late_orders,
round(sum(case when order_delivered_customer_date > order_estimated_delivery_date then 1 else 0 end)/count(*)::numeric *100,2)
from orders
where order_status = 'delivered'


select 
CASE WHEN order_delivered_customer_date > order_estimated_delivery_date THEN 'late' ELSE 'on_time' END,
round(avg(r.review_score),2)
from orders o
left join order_reviews r
on o.order_id = r.order_id
WHERE o.order_status = 'delivered'
group by 1