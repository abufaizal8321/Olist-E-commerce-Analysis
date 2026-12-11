use olist;

SELECT seller_id,
       MAX(seller_state)                AS seller_state,
       COUNT(DISTINCT order_id)         AS orders,
       ROUND(SUM(price), 2)             AS revenue,
       ROUND(100 * SUM(price) / (
           SELECT SUM(price) FROM master_sql
           WHERE price IS NOT NULL
             AND order_status NOT IN ('canceled', 'unavailable')
       ), 2)                            AS revenue_share_pct
FROM master_sql
WHERE price IS NOT NULL
  AND order_status NOT IN ('canceled', 'unavailable')
GROUP BY seller_id
ORDER BY revenue DESC
LIMIT 10;

# The top 10 sellers bring 13.2% of revenue, so revenue is spread out.

WITH seller_rev AS (
    SELECT seller_state, seller_id,
           SUM(price) AS revenue,
           COUNT(DISTINCT order_id) AS orders
    FROM master_sql
    WHERE price IS NOT NULL
      AND order_status NOT IN ('canceled', 'unavailable')
    GROUP BY seller_state, seller_id
),
ranked AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY seller_state
                              ORDER BY revenue DESC) AS rn
    FROM seller_rev
)
SELECT seller_state, rn AS position,
       LEFT(seller_id, 8) AS seller_short,
       orders, ROUND(revenue, 2) AS revenue
FROM ranked
WHERE rn <= 3
  AND seller_state IN ('SP', 'PR', 'MG', 'SC', 'RJ')
ORDER BY seller_state, rn;

# "In SP, the top seller earns 229237.63 versus 192842.13 for the third.
# Top sellers in smaller states earn far less."

SELECT LEFT(seller_id, 8)                 AS seller_short,
       MAX(seller_state)                  AS seller_state,
       COUNT(DISTINCT order_id)           AS orders,
       ROUND(SUM(price), 2)               AS revenue,
       ROUND(AVG(review_score), 2)        AS avg_review
FROM master_sql
WHERE price IS NOT NULL
  AND order_status NOT IN ('canceled', 'unavailable')
  AND review_score IS NOT NULL
GROUP BY seller_id
HAVING COUNT(DISTINCT order_id) >= 100
ORDER BY avg_review ASC
LIMIT 10;

# [1ca7077d] and [2eb70248] sellers with 100+ orders average below 3 stars.
# They are a risk for customer satisfaction.

WITH snapshot AS (
    SELECT DATE_ADD(MAX(order_purchase_timestamp), INTERVAL 1 DAY) AS snap_date
    FROM master_sql
),
rfm AS (
    SELECT customer_unique_id,
           DATEDIFF((SELECT snap_date FROM snapshot),
                    MAX(order_purchase_timestamp)) AS recency_days,
           COUNT(DISTINCT order_id)                AS frequency,
           ROUND(SUM(price), 2)                    AS monetary
    FROM master_sql
    WHERE price IS NOT NULL
      AND order_status NOT IN ('canceled', 'unavailable')
    GROUP BY customer_unique_id
)
SELECT COUNT(*)                     AS customers,
       ROUND(AVG(recency_days), 1)  AS avg_recency,
       ROUND(AVG(frequency), 2)     AS avg_frequency,
       ROUND(AVG(monetary), 2)      AS avg_monetary
FROM rfm;

# Customers average 288.3 days since last order and about 1.03 orders each.

WITH snapshot AS (
    SELECT DATE_ADD(MAX(order_purchase_timestamp), INTERVAL 1 DAY) AS snap_date
    FROM master_sql
),
rfm AS (
    SELECT customer_unique_id,
           DATEDIFF((SELECT snap_date FROM snapshot),
                    MAX(order_purchase_timestamp)) AS recency_days,
           COUNT(DISTINCT order_id)                AS frequency,
           SUM(price)                              AS monetary
    FROM master_sql
    WHERE price IS NOT NULL
      AND order_status NOT IN ('canceled', 'unavailable')
    GROUP BY customer_unique_id
),
scored AS (
    SELECT *,
           NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
           CASE WHEN frequency >= 3 THEN 3
                WHEN frequency = 2  THEN 2
                ELSE 1 END                            AS f_score,
           NTILE(5) OVER (ORDER BY monetary)          AS m_score
    FROM rfm
)
SELECT r_score, f_score, m_score, COUNT(*) AS customers
FROM scored
GROUP BY r_score, f_score, m_score
ORDER BY r_score DESC, f_score DESC, m_score DESC
LIMIT 15;

# 53 customers score 5 on both recency and monetary, our best customers.

WITH snapshot AS (
    SELECT DATE_ADD(MAX(order_purchase_timestamp), INTERVAL 1 DAY) AS snap_date
    FROM master_sql
),
rfm AS (
    SELECT customer_unique_id,
           DATEDIFF((SELECT snap_date FROM snapshot),
                    MAX(order_purchase_timestamp)) AS recency_days,
           COUNT(DISTINCT order_id)                AS frequency,
           SUM(price)                              AS monetary
    FROM master_sql
    WHERE price IS NOT NULL
      AND order_status NOT IN ('canceled', 'unavailable')
    GROUP BY customer_unique_id
),
scored AS (
    SELECT *,
           NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
           CASE WHEN frequency >= 3 THEN 3
                WHEN frequency = 2  THEN 2
                ELSE 1 END                            AS f_score,
           NTILE(5) OVER (ORDER BY monetary)          AS m_score
    FROM rfm
),
segmented AS (
    SELECT *,
           CASE WHEN r_score >= 4 AND (f_score >= 2 OR m_score >= 4) THEN 'Champions'
                WHEN f_score >= 2                                   THEN 'Loyal / Repeat'
                WHEN m_score = 5                                    THEN 'Big Spenders'
                WHEN r_score <= 2 AND m_score >= 3                  THEN 'At Risk'
                ELSE 'Lost / Low' END AS segment
    FROM scored
)
SELECT segment,
       COUNT(*)                                         AS customers,
       ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM segmented), 2) AS customer_pct,
       ROUND(SUM(monetary), 2)                          AS revenue,
       ROUND(100 * SUM(monetary) / (SELECT SUM(monetary) FROM segmented), 2) AS revenue_pct,
       ROUND(AVG(recency_days), 0)                      AS avg_recency
FROM segmented
GROUP BY segment
ORDER BY revenue DESC;

# big spenders is 11.06% of customers but 30.95% of revenue.
# 55.46% of customers are Lost / Low, a retention opportunity.
