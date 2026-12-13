# Olist E-commerce: SQL Insights

Dataset: 99,441 orders, Sept 2016 to Aug 2018. Tool: MySQL 8.
Valid orders = all orders except canceled and unavailable.

## Day 1: Business size

### Q1: Overall KPIs
**Need:** How big is the business and what is a typical order worth?
**Approach:** Counted distinct orders and summed price from master_sql, excluding canceled and unavailable orders.
**Insight:** 98,199 valid orders generated 13.49M in product revenue. Average order value (AOV) is 137.42.

### Q2: Revenue by order status
**Need:** Does excluding canceled and unavailable orders change revenue much?
**Approach:** Grouped all orders by status.
**Insight:** Delivered orders make up 97.7% of revenue. Canceled and unavailable orders carry 97,243 in price and are excluded from KPIs.

### Q3: State-wise revenue
**Need:** Which states drive revenue, and do they spend differently?
**Approach:** Grouped valid orders by customer state.
**Insight:** SP contributes 38.2% of revenue. AOV ranges from 125.57 to 151.65 across the top 10 states.

### Q4: AOV by state (1,000+ orders)
**Need:** Compare AOV only where the sample is reliable.
**Approach:** Used HAVING to keep states with at least 1,000 orders.
**Insight:** CE has the highest AOV (171.02) and SP the lowest (125.57). SP has the most orders but the smallest basket.

### Q5: INNER vs LEFT JOIN
**Need:** Show how the JOIN type changes results.
**Approach:** Counted orders without items using a LEFT JOIN.
**Insight:** 775 orders have no items, mostly canceled or unavailable. An INNER JOIN would silently drop them.

### Q6: Order-level value
**Need:** What does a typical order look like?
**Approach:** Summed price per order in a subquery, then took average, minimum and maximum.
**Insight:** Orders range from 0.85 to 13,440 with an average of 137.42, matching Q1. A few large orders pull the average up.

## Day 2: Categories, freight, payments

### Q1: Top categories by revenue
**Need:** Which categories drive revenue?
**Approach:** Grouped valid orders by category and calculated each share of total revenue.
**Insight:** health_beauty leads with 9.31% of revenue. The top 10 categories bring 62.38% together.

### Q2: Orders vs revenue
**Need:** Is the category with most orders also the top earner?
**Approach:** Ranked categories by order count and compared AOV.
**Insight:** bed_bath_table has the most orders, but health_beauty earns more because its AOV is higher (142.69 vs 110.22).

### Q3: Freight burden by category
**Need:** Where does shipping cost weigh most on the price?
**Approach:** Freight as a percentage of price, for categories with 500+ items.
**Insight:** In furniture_living_room, shipping costs 26.11% of the item price. Low-priced and bulky categories carry the highest freight burden.

### Q4: Freight by state
**Need:** Which states pay the most for shipping?
**Approach:** Average freight per customer state, 500+ items.
**Insight:** Customers in PB pay the highest average freight (42.75), while SP pays the lowest (13.83).

### Q5: Same state vs different state
**Need:** Does distance affect shipping cost?
**Approach:** Used CASE WHEN to compare same-state and cross-state items.
**Insight:** 63% of items ship across states. They pay 23.69 freight on average vs 13.45 for same-state items.

### Q6: Payment methods
**Need:** How do customers pay?
**Approach:** Joined payments to valid orders and counted distinct orders per payment type.
**Insight:** Credit card is the main method, with 75,618 orders and 78.46% of paid value. Boleto is second with 19,539 orders.

### Q7: Credit card installments
**Need:** Do installments relate to payment size?
**Approach:** Grouped credit card payments into installment buckets with CASE WHEN.
**Insight:** Payments in 11+ installments average 358.34, versus 95.87 for single payments. Installments help customers afford bigger purchases.

## Day 3: Trends and rankings

### Q1: Monthly revenue
**Need:** How did revenue change over time?
**Approach:** Grouped valid orders by month, from January 2017 to August 2018 (2016 has too few orders).
**Insight:** Revenue grew from 120,098 in January 2017 to a peak of 1.00M in November 2017 (Black Friday). Through 2018 it stayed between about 850K and 990K per month.

### Q2: Month-over-month growth
**Need:** How fast is revenue growing month to month?
**Approach:** Used LAG() in a CTE to get the previous month, from 2017 onward, because percentage growth on the tiny 2016 base is misleading.
**Insight:** The biggest jump was +103.97% in February 2017, followed by +52.06% in November 2017. The first decline was April 2017 (-3.94%), and the biggest drop was December 2017 (-26.07%), right after the Black Friday spike.

### Q3: Running total
**Need:** What is the cumulative revenue over time?
**Approach:** SUM() OVER (ORDER BY month).
**Insight:** Cumulative revenue passed 1 million by 2017-04.

### Q4: Category ranking
**Need:** Rank categories by revenue.
**Approach:** RANK() over category revenue.
**Insight:** health_beauty ranks first with 1.26M revenue.

### Q5: Top 3 categories per state
**Need:** Do top categories differ by state?
**Approach:** ROW_NUMBER() with PARTITION BY state, filtered to rank 3 or less.
**Insight:** bed_bath_table and watches_gifts each lead in 2 of the 5 biggest states, while MG is led by health_beauty.

## Day 4: Customers and delivery

### Q1: Repeat customer rate
**Need:** What share of customers come back?
**Approach:** Counted distinct orders per customer_unique_id in a CTE, then measured customers with 2 or more orders.
**Insight:** Only 3.04% of customers placed more than one order, so most revenue comes from first-time buyers.

### Q2: Orders per customer
**Need:** How many times do repeat customers buy?
**Approach:** Grouped customers by their number of orders.
**Insight:** 92,096 customers ordered once and 2,651 ordered twice. Only 236 ordered three or more times.


### Q3: Repeat vs one-time customers
**Need:** How much do repeat customers matter for revenue?
**Approach:** Used two chained CTEs to label each customer as Repeat or One-time, then compared revenue.
**Insight:** Repeat customers are 3.04% of buyers but bring 5.56% of revenue. They spend 259.95 per customer vs 138.38 for one-time buyers.

### Q4: Delivery performance
**Need:** How often is delivery late?
**Approach:** Reduced the data to one row per order first, so multi-item orders are not counted several times, then compared delivered and estimated dates.
**Insight:** 8.11% of delivered orders arrived after the estimated date. Orders take about 12.5 days on average, but arrive about 11.9 days before the estimate, so estimates are generous overall.

### Q5: Late delivery by state
**Need:** Where is delivery weakest?
**Approach:** Late % and average delivery days per state, for states with 1,000+ orders.
**Insight:** CE has the highest late rate (15.32%) and the longest delivery time (21.2 days). BA (14.04%) and RJ (13.47%) follow. PR has 5.00%.

### Q6: Delay vs review score
**Need:** Does late delivery hurt customer reviews?
**Approach:** Grouped orders into delay buckets with CASE WHEN and compared average review and 1-star share.
**Insight:** On-time orders average 4.29 stars. Orders 8+ days late average only 1.70, and 69.83% of them are 1-star.

### Q7: First order late vs on time
**Need:** Do customers with a late first order come back less?
**Approach:** Used ROW_NUMBER() to find each customer's first order, then compared repeat rates.
**Insight:** Customers whose first order was late came back 2.51% of the time, compared with 3.04% for on-time first orders. The gap is small, so late delivery alone does not explain low repeat rates.

## Day 5: Sellers and RFM

### Q1: Top sellers
**Need:** Does revenue depend on a few sellers?
**Approach:** Revenue per seller with share of total.
**Insight:** The top 10 sellers bring 13.2% of revenue, so revenue is spread across many sellers.

### Q2: Top 3 sellers per state
**Need:** Who leads in each seller state?
**Approach:** ROW_NUMBER() with PARTITION BY seller_state, top 3 for the 5 biggest states.
**Insight:** In SP, the top seller earns 229,238 vs 192,842 for the third. Top sellers in smaller states earn far less.

### Q3: Seller quality
**Need:** Do big sellers give good service?
**Approach:** Average review per seller, for sellers with 100+ orders.
**Insight:** 2 sellers with 100+ orders average below 3 stars, a risk for customer satisfaction.

### Q4: RFM base
**Need:** Describe the customer base.
**Approach:** Recency (days since last order), frequency and monetary value per customer, with a snapshot date one day after the last order.
**Insight:** Customers average 288 days since their last order and 1.03 orders each.

### Q5 and Q6: RFM segments
**Need:** Which customer groups matter most?
**Approach:** NTILE(5) for recency and monetary value, simple rules for frequency (97% ordered once), then CASE WHEN segments in a 4-step CTE chain.
**Insight:** 3,784 customers score 5 on both recency and monetary value.
**Insight:** Champions are 16.78% of customers and bring 31.71% of revenue. Together with Big Spenders (11.06% of customers, 30.95% of revenue), 27.8% of customers bring 62.7% of revenue. Lost / Low is 55.46% of customers but only 22.29% of revenue, a retention opportunity.

## Day 6: Query optimization

### Q1 to Q4: Indexes and EXPLAIN
**Need:** Show why a slow query is slow and prove the fix.
**Approach:** Used EXPLAIN on a single-order lookup, before and after adding an index on master_sql.order_id.
**Insight:** Without an index, MySQL scanned about 111,568 rows. With an index it read 1.

### Q5: Timing test
**Need:** Does the index also reduce real time?
**Approach:** Timed a filter query three times before and after an index on customer_state.
**Insight:** Time stayed around 0.2 s either way. On 112K rows the gain is not measurable, but it grows with table size.

### Q6: My JOIN timeout
**Need:** Explain and fix my first big JOIN that timed out.
**Approach:** Changed TEXT IDs to VARCHAR(32), added indexes on join columns, and moved the window function into helper tables.
**Insight:** These three changes made the master table build finish without timeout.