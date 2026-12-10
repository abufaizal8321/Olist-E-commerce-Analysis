USE olist;  -- Q1: Overall KPIs

SELECT COUNT(DISTINCT order_id)                        AS orders,
       COUNT(*)                                        AS items,
       ROUND(SUM(price), 2)                            AS product_revenue,
       ROUND(SUM(freight_value), 2)                    AS freight,
       ROUND(SUM(price) / COUNT(DISTINCT order_id), 2) AS aov
FROM master_sql
WHERE price IS NOT NULL
  AND order_status NOT IN ('canceled', 'unavailable');
  
# 98199 valid orders generated 13494400.74 in product revenue, with an average order value of 137.42

SELECT order_status,
       COUNT(DISTINCT order_id) AS orders,
       ROUND(SUM(price), 2)     AS revenue
FROM master_sql
GROUP BY order_status
ORDER BY revenue DESC;

#Delivered orders make up 97.7% of revenue. Canceled and unavailable orders carry 97,242.96 in price, 
#which is excluded from KPIs

SELECT customer_state,
       COUNT(DISTINCT order_id) AS orders,
       ROUND(SUM(price), 2)     AS revenue,
       ROUND(SUM(price) / COUNT(DISTINCT order_id), 2) AS aov
FROM master_sql
WHERE price IS NOT NULL
  AND order_status NOT IN ('canceled', 'unavailable')
GROUP BY customer_state
ORDER BY revenue DESC
LIMIT 10;

#SP contributes 38.2% of revenue. AOV ranges from 125.57 to 151.65 across the top 10 states.

SELECT customer_state,
       COUNT(DISTINCT order_id) AS orders,
       ROUND(SUM(price) / COUNT(DISTINCT order_id), 2) AS aov
FROM master_sql
WHERE price IS NOT NULL
  AND order_status NOT IN ('canceled', 'unavailable')
GROUP BY customer_state
HAVING COUNT(DISTINCT order_id) >= 1000
ORDER BY aov DESC;

#Among states with 1,000+ orders, CE has the highest AOV at 171.02 and SP the lowest at 125.57.

SELECT p.product_category_name_english AS category,
       COUNT(*)                         AS items_sold,
       ROUND(SUM(oi.price), 2)          AS revenue
FROM order_items oi
INNER JOIN orders o   ON oi.order_id = o.order_id
INNER JOIN products p ON oi.product_id = p.product_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY p.product_category_name_english
ORDER BY revenue DESC
LIMIT 5;

SELECT COUNT(*) AS rows_after_join,
       COUNT(DISTINCT o.order_id) AS unique_orders,
       SUM(CASE WHEN oi.order_id IS NULL THEN 1 ELSE 0 END) AS orders_without_items
FROM orders o
LEFT JOIN order_items oi ON o.order_id = oi.order_id;

#LEFT JOIN keeps 775 orders that have no items (mostly canceled or unavailable).
#An INNER JOIN would silently drop them."

SELECT ROUND(AVG(order_value), 2) AS avg_order_value,
       ROUND(MIN(order_value), 2) AS min_order_value,
       ROUND(MAX(order_value), 2) AS max_order_value
FROM (
    SELECT order_id, SUM(price) AS order_value
    FROM master_sql
    WHERE price IS NOT NULL
      AND order_status NOT IN ('canceled', 'unavailable')
    GROUP BY order_id
) t;

#Orders range from 0.85 to 13440, with an average of 137.42.
#A few large orders pull the average above the typical order."