use olist;

SELECT table_name, index_name, column_name
FROM information_schema.statistics
WHERE table_schema = 'olist'
ORDER BY table_name, index_name;

# "My join columns have [22] indexes. master_sql has none, so filters on it scan the full table.

SELECT * FROM order_items
WHERE order_id = '00010242fe8c5a6d1ba2dd792cb16213';

# With an index, MySQL reads 1 row instead of scanning 112K.

SELECT * FROM master_sql
WHERE order_id = '00010242fe8c5a6d1ba2dd792cb16214';

# Without an index, MySQL scans about 111,568 rows to find one order.

SELECT * FROM master_sql
WHERE order_id = '00010242fe8c5a6d1ba2dd792cb16214';

# After adding an index, rows scanned dropped from 111568 to 1.

# Before index: [0.259, 0.227, 0.238]
# done in 0.9 sec
# After index : [0.288, 0.205, 0.207]

EXPLAIN
SELECT o.order_id, oi.price
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered';

# My first big join timed out. Fixing data types,
# adding indexes and splitting the window function into a helper table made it finish.