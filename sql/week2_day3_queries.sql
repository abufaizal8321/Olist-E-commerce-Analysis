use olist;

SELECT DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS month,
       COUNT(DISTINCT order_id) AS orders,
       ROUND(SUM(price), 2)     AS revenue
FROM master_sql
WHERE price IS NOT NULL
  AND order_status NOT IN ('canceled', 'unavailable')
  AND order_purchase_timestamp >= '2017-01-01'
  AND order_purchase_timestamp < '2018-09-01'
GROUP BY month
ORDER BY month;

# Revenue grew from 207.86 in [2016-01] to 1003862.14 in [2017-11]

WITH monthly AS (
    SELECT DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS month,
           SUM(price) AS revenue
    FROM master_sql
    WHERE price IS NOT NULL
      AND order_status NOT IN ('canceled', 'unavailable')
      AND order_purchase_timestamp >= '2017-01-01'
      AND order_purchase_timestamp < '2018-09-01'
    GROUP BY month
)
SELECT month,
       ROUND(revenue, 2) AS revenue,
       ROUND(LAG(revenue) OVER (ORDER BY month), 2) AS prev_month,
       ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY month))
             / LAG(revenue) OVER (ORDER BY month), 2) AS mom_growth_pct
FROM monthly
ORDER BY month;

# The biggest monthly jump was 103.97% in [2017-02]. [2017-04] was the first month with a decline.

WITH monthly AS (
    SELECT DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS month,
           SUM(price) AS revenue
    FROM master_sql
    WHERE price IS NOT NULL
      AND order_status NOT IN ('canceled', 'unavailable')
    GROUP BY month
)
SELECT month,
       ROUND(revenue, 2) AS revenue,
       ROUND(SUM(revenue) OVER (ORDER BY month), 2) AS running_total
FROM monthly
ORDER BY month;

# Cumulative revenue passed 1 million by [2017-04]

WITH cat AS (
    SELECT category, SUM(price) AS revenue
    FROM master_sql
    WHERE price IS NOT NULL
      AND order_status NOT IN ('canceled', 'unavailable')
    GROUP BY category
)
SELECT category,
       ROUND(revenue, 2) AS revenue,
       RANK() OVER (ORDER BY revenue DESC) AS revenue_rank
FROM cat
ORDER BY revenue_rank
LIMIT 10;

# health_beauty ranks first with 1255695.13 revenue.

WITH state_cat AS (
    SELECT customer_state, category, SUM(price) AS revenue
    FROM master_sql
    WHERE price IS NOT NULL
      AND order_status NOT IN ('canceled', 'unavailable')
    GROUP BY customer_state, category
),
ranked AS (
    SELECT customer_state, category, ROUND(revenue, 2) AS revenue,
           ROW_NUMBER() OVER (PARTITION BY customer_state
                              ORDER BY revenue DESC) AS rn
    FROM state_cat
)
SELECT customer_state, rn AS position, category, revenue
FROM ranked
WHERE rn <= 3
  AND customer_state IN ('SP', 'RJ', 'MG', 'RS', 'PR')
ORDER BY customer_state, rn;

# Bed_Bath and Watches_Gifts are tied as the top category in 2 of the 5 biggest states each,
# while MG differs with Health Beauty.

SELECT category, review_cnt,
       ROW_NUMBER() OVER (ORDER BY review_cnt DESC) AS row_num,
       RANK()       OVER (ORDER BY review_cnt DESC) AS rnk,
       DENSE_RANK() OVER (ORDER BY review_cnt DESC) AS dense_rnk
FROM (
    SELECT category, ROUND(AVG(review_score), 1) AS review_cnt
    FROM master_sql
    WHERE review_score IS NOT NULL
    GROUP BY category
) t
ORDER BY review_cnt DESC
LIMIT 10;

# ROW_NUMBER gives unique numbers even for ties.
# RANK gives ties the same rank and skips the next number.
# DENSE_RANK gives ties the same rank without skipping.

