use olist;

SELECT category,
       COUNT(DISTINCT order_id) AS orders,
       ROUND(SUM(price), 2)     AS revenue,
       ROUND(100 * SUM(price) / (
           SELECT SUM(price) FROM master_sql
           WHERE price IS NOT NULL
             AND order_status NOT IN ('canceled', 'unavailable')
       ), 2)                    AS revenue_share_pct
FROM master_sql
WHERE price IS NOT NULL
  AND order_status NOT IN ('canceled', 'unavailable')
GROUP BY category
ORDER BY revenue DESC
LIMIT 10;

#The top category, health_beauty, brings 9.31% of revenue. The top 10 categories together bring 62.38%

SELECT category,
       COUNT(DISTINCT order_id)                          AS orders,
       ROUND(SUM(price), 2)                              AS revenue,
       ROUND(SUM(price) / COUNT(DISTINCT order_id), 2)   AS aov
FROM master_sql
WHERE price IS NOT NULL
  AND order_status NOT IN ('canceled', 'unavailable')
GROUP BY category
ORDER BY orders DESC
LIMIT 10;

# bed_bath_table has the most orders,
# but health_beauty earns the most revenue because its average order value is higher (110.22 vs 142.69).

SELECT category,
       COUNT(*)                                          AS items,
       ROUND(AVG(price), 2)                              AS avg_price,
       ROUND(AVG(freight_value), 2)                      AS avg_freight,
       ROUND(100 * SUM(freight_value) / SUM(price), 2)   AS freight_pct_of_price
FROM master_sql
WHERE price IS NOT NULL
  AND order_status NOT IN ('canceled', 'unavailable')
GROUP BY category
HAVING COUNT(*) >= 500
ORDER BY freight_pct_of_price DESC
LIMIT 10;

# In furniture_living_room, shipping costs 26.11% of the item price.
# Low-priced categories carry a higher freight burden.

SELECT customer_state,
       COUNT(*)                                          AS items,
       ROUND(AVG(freight_value), 2)                      AS avg_freight,
       ROUND(100 * SUM(freight_value) / SUM(price), 2)   AS freight_pct_of_price
FROM master_sql
WHERE price IS NOT NULL
  AND order_status NOT IN ('canceled', 'unavailable')
GROUP BY customer_state
HAVING COUNT(*) >= 500
ORDER BY avg_freight DESC;

# Customers in PB pay the highest average freight (42.75), while SP pays the lowest (13.83).

SELECT CASE WHEN customer_state = seller_state
            THEN 'Same state' ELSE 'Different state' END AS shipping_type,
       COUNT(*)                          AS items,
       ROUND(AVG(freight_value), 2)      AS avg_freight,
       ROUND(AVG(price), 2)              AS avg_price
FROM master_sql
WHERE price IS NOT NULL
  AND order_status NOT IN ('canceled', 'unavailable')
GROUP BY shipping_type;

# 63% of items ship across states. Cross-state items pay 23.69 freight on average vs 13.45 for same-state.

SELECT p.payment_type,
       COUNT(DISTINCT p.order_id)         AS orders,
       ROUND(SUM(p.payment_value), 2)     AS paid_value,
       ROUND(AVG(p.payment_value), 2)     AS avg_payment
FROM payments p
INNER JOIN orders o ON p.order_id = o.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY p.payment_type
ORDER BY paid_value DESC;

# Credit card is the main payment method, with 75618 orders and 78.46% of paid value.
# Boleto is second with 19539 orders.

SELECT CASE WHEN payment_installments <= 1 THEN '1 (no installment)'
            WHEN payment_installments <= 5 THEN '2-5'
            WHEN payment_installments <= 10 THEN '6-10'
            ELSE '11+' END                    AS installment_group,
       COUNT(*)                               AS payments,
       ROUND(AVG(payment_value), 2)           AS avg_value
FROM payments
WHERE payment_type = 'credit_card'
GROUP BY installment_group
ORDER BY MIN(payment_installments);

# Customers who pay in 11+ installments spend 358.34 per payment on average,
# Compared with 95.87 for single payments.
# Installments help customers afford bigger purchases.