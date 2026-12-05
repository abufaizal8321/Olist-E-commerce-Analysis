SHOW FULL PROCESSLIST;
KILL 23;
KILL 53;

SELECT category,
       ROUND(SUM(price), 2) AS revenue,
       COUNT(DISTINCT order_id) AS orders
FROM master_sql
WHERE price IS NOT NULL
GROUP BY category
ORDER BY revenue DESC
LIMIT 10;

SELECT DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS month,
       ROUND(SUM(price), 2) AS revenue
FROM master_sql
WHERE price IS NOT NULL
GROUP BY month
ORDER BY month;

SELECT CASE WHEN order_delivered_customer_date > order_estimated_delivery_date
            THEN 'Late' ELSE 'On time' END AS delivery,
       ROUND(AVG(review_score), 2) AS avg_review,
       COUNT(DISTINCT order_id) AS orders
FROM master_sql
WHERE order_delivered_customer_date IS NOT NULL
GROUP BY delivery;

SELECT COUNT(*), COUNT(DISTINCT order_id), ROUND(SUM(price), 2) FROM master_sql;