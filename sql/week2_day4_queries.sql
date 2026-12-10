use olist;

WITH cust AS (
    SELECT customer_unique_id,
           COUNT(DISTINCT order_id) AS orders
    FROM master_sql
    WHERE price IS NOT NULL
      AND order_status NOT IN ('canceled', 'unavailable')
    GROUP BY customer_unique_id
)
SELECT COUNT(*) AS customers,
       SUM(CASE WHEN orders >= 2 THEN 1 ELSE 0 END) AS repeat_customers,
       ROUND(100 * SUM(CASE WHEN orders >= 2 THEN 1 ELSE 0 END) / COUNT(*), 2) AS repeat_pct
FROM cust;

# Only 3.04% of customers placed more than one order, so most revenue comes from first-time buyers.

WITH cust AS (
    SELECT customer_unique_id,
           COUNT(DISTINCT order_id) AS orders
    FROM master_sql
    WHERE price IS NOT NULL
      AND order_status NOT IN ('canceled', 'unavailable')
    GROUP BY customer_unique_id
)
SELECT orders AS orders_per_customer,
       COUNT(*) AS customers
FROM cust
GROUP BY orders
ORDER BY orders;

# 92096 customers ordered once, 2651 ordered twice, 226 and only ordered 3 or more times

WITH cust AS (
    SELECT customer_unique_id,
           COUNT(DISTINCT order_id) AS orders,
           SUM(price) AS revenue
    FROM master_sql
    WHERE price IS NOT NULL
      AND order_status NOT IN ('canceled', 'unavailable')
    GROUP BY customer_unique_id
),
labeled AS (
    SELECT *,
           CASE WHEN orders >= 2 THEN 'Repeat' ELSE 'One-time' END AS segment
    FROM cust
)
SELECT segment,
       COUNT(*)                          AS customers,
       ROUND(SUM(revenue), 2)            AS revenue,
       ROUND(100 * SUM(revenue) / (SELECT SUM(revenue) FROM labeled), 2) AS revenue_share_pct,
       ROUND(AVG(revenue), 2)            AS revenue_per_customer
FROM labeled
GROUP BY segment;

# Repeat customers are 3.04% of buyers but bring 5.56% of revenue,
# spending 259.95 per customer vs 138.38 for one-time buyers.

WITH order_level AS (
    SELECT order_id,
           MAX(customer_state)                AS customer_state,
           MAX(order_purchase_timestamp)      AS purchase_date,
           MAX(order_delivered_customer_date) AS delivered_date,
           MAX(order_estimated_delivery_date) AS estimated_date,
           MAX(review_score)                  AS review_score
    FROM master_sql
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
    GROUP BY order_id
)
SELECT COUNT(*) AS delivered_orders,
       SUM(delivered_date > estimated_date) AS late_orders,
       ROUND(100 * SUM(delivered_date > estimated_date) / COUNT(*), 2) AS late_pct,
       ROUND(AVG(DATEDIFF(delivered_date, purchase_date)), 1) AS avg_delivery_days,
       ROUND(AVG(DATEDIFF(delivered_date, estimated_date)), 1) AS avg_days_vs_estimate
FROM order_level;

# 8.11% of delivered orders arrived after the estimated date.
# On average, orders arrive 12.5 days after the estimate.

WITH order_level AS (
    SELECT order_id,
           MAX(customer_state)                AS customer_state,
           MAX(order_purchase_timestamp)      AS purchase_date,
           MAX(order_delivered_customer_date) AS delivered_date,
           MAX(order_estimated_delivery_date) AS estimated_date
    FROM master_sql
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
    GROUP BY order_id
)
SELECT customer_state,
       COUNT(*) AS orders,
       ROUND(100 * SUM(delivered_date > estimated_date) / COUNT(*), 2) AS late_pct,
       ROUND(AVG(DATEDIFF(delivered_date, purchase_date)), 1) AS avg_delivery_days
FROM order_level
GROUP BY customer_state
HAVING COUNT(*) >= 1000
ORDER BY late_pct DESC;

# CE has the highest late rate (15.32%) and the longest delivery time (21.2 days), while PR has 5%.

WITH order_level AS (
    SELECT order_id,
           MAX(order_delivered_customer_date) AS delivered_date,
           MAX(order_estimated_delivery_date) AS estimated_date,
           MAX(review_score)                  AS review_score
    FROM master_sql
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND review_score IS NOT NULL
    GROUP BY order_id
),
bucketed AS (
    SELECT *,
           DATEDIFF(delivered_date, estimated_date) AS delay_days,
           CASE WHEN DATEDIFF(delivered_date, estimated_date) <= 0 THEN '1. On time or early'
                WHEN DATEDIFF(delivered_date, estimated_date) <= 3 THEN '2. 1-3 days late'
                WHEN DATEDIFF(delivered_date, estimated_date) <= 7 THEN '3. 4-7 days late'
                ELSE '4. 8+ days late' END AS delay_group
    FROM order_level
)
SELECT delay_group,
       COUNT(*)                                        AS orders,
       ROUND(AVG(review_score), 2)                     AS avg_review,
       ROUND(100 * SUM(review_score = 1) / COUNT(*), 2) AS one_star_pct
FROM bucketed
GROUP BY delay_group
ORDER BY delay_group;

# On-time orders average 4.29 stars, but orders 8+ days late average only 1.70, and 69.83% of them are 1-star.

WITH order_level AS (
    SELECT order_id,
           MAX(customer_unique_id)            AS customer_unique_id,
           MAX(order_purchase_timestamp)      AS purchase_date,
           MAX(order_delivered_customer_date) AS delivered_date,
           MAX(order_estimated_delivery_date) AS estimated_date
    FROM master_sql
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
    GROUP BY order_id
),
numbered AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY customer_unique_id
                              ORDER BY purchase_date) AS order_no,
           COUNT(*)     OVER (PARTITION BY customer_unique_id) AS total_orders
    FROM order_level
)
SELECT CASE WHEN delivered_date > estimated_date THEN 'First order late'
            ELSE 'First order on time' END AS first_order,
       COUNT(*) AS customers,
       ROUND(100 * SUM(total_orders >= 2) / COUNT(*), 2) AS repeat_pct
FROM numbered
WHERE order_no = 1
GROUP BY first_order;

# Customers whose first order was late came back 2.51% of the time, compared with 3.04% for on-time first orders.

