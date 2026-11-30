SET search_path TO cle_lab, public;

-- 1. Table sizes and basic column completeness
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items;

SELECT
    COUNT(*) AS customer_rows,
    COUNT(*) FILTER (WHERE email IS NULL OR btrim(email) = '') AS missing_email,
    COUNT(*) FILTER (WHERE city IS NULL OR btrim(city) = '') AS missing_city
FROM customers;

-- Duplicate source identifiers and duplicate email values
SELECT source_customer_id, COUNT(*) AS row_count
FROM customers
WHERE source_customer_id IS NOT NULL
GROUP BY source_customer_id HAVING COUNT(*) > 1;

SELECT lower(btrim(email)) AS normalized_email, COUNT(*) AS row_count
FROM customers WHERE email IS NOT NULL
GROUP BY lower(btrim(email)) HAVING COUNT(*) > 1;

SELECT source_order_id, COUNT(*) AS row_count
FROM orders GROUP BY source_order_id HAVING COUNT(*) > 1;

-- Invalid/missing dates and suspicious quantities/prices
SELECT order_id, source_order_id, raw_order_date, order_date
FROM orders WHERE order_date IS NULL;

SELECT order_item_id, order_id, product_id, quantity, unit_price
FROM order_items
WHERE quantity IS NULL OR quantity <= 0 OR unit_price IS NULL OR unit_price < 0;

-- Late arrivals: source business update was older than the warehouse load.
SELECT order_id, source_order_id, order_date, source_updated_at, loaded_at,
       loaded_at::date - source_updated_at::date AS arrival_lag_days
FROM orders
WHERE source_updated_at IS NOT NULL
  AND loaded_at::date > source_updated_at::date + 1
ORDER BY loaded_at;

-- 2. Daily revenue, excluding cancelled/returned orders and invalid quantities.
SELECT order_date, SUM(line_revenue)::NUMERIC(12,2) AS daily_revenue
FROM v_order_line_analytics
WHERE order_status NOT IN ('cancelled', 'returned')
  AND quantity > 0
GROUP BY order_date ORDER BY order_date;

-- 3. Top products by valid net sales
SELECT product_id, product_name, SUM(quantity) AS units_sold,
       SUM(line_revenue)::NUMERIC(12,2) AS revenue
FROM v_order_line_analytics
WHERE order_status NOT IN ('cancelled', 'returned')
  AND quantity > 0
GROUP BY product_id, product_name
ORDER BY revenue DESC, product_id
LIMIT 5;

-- 4. Repeat customers; use distinct order_id so multiple lines do not inflate counts.
SELECT customer_id, customer_name, COUNT(DISTINCT order_id) AS order_count,
       SUM(line_revenue)::NUMERIC(12,2) AS valid_line_revenue
FROM v_order_line_analytics
WHERE order_status NOT IN ('cancelled', 'returned')
  AND quantity > 0
GROUP BY customer_id, customer_name
HAVING COUNT(DISTINCT order_id) > 1
ORDER BY order_count DESC, customer_id;

-- 5. Order status distribution
SELECT order_status, COUNT(*) AS order_count,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_orders
FROM orders GROUP BY order_status ORDER BY order_count DESC, order_status;

-- 6. Average order value: sum line totals per qualifying order, then average.
WITH order_totals AS (
    SELECT order_id, SUM(line_revenue)::NUMERIC(12,2) AS order_revenue
    FROM v_order_line_analytics
    WHERE order_status NOT IN ('cancelled', 'returned')
      AND quantity > 0
    GROUP BY order_id
)
SELECT ROUND(AVG(order_revenue), 2) AS average_order_value,
       COUNT(*) AS qualifying_orders
FROM order_totals;

-- 7. Window example: rank products within each category by revenue.
WITH product_sales AS (
    SELECT category, product_id, product_name,
           SUM(line_revenue)::NUMERIC(12,2) AS revenue
    FROM v_order_line_analytics
    WHERE order_status NOT IN ('cancelled', 'returned') AND quantity > 0
    GROUP BY category, product_id, product_name
)
SELECT category, product_name, revenue,
       RANK() OVER (PARTITION BY category ORDER BY revenue DESC) AS category_rank
FROM product_sales ORDER BY category, category_rank, product_name;

-- 8. Window example: customer order sequence and previous order date.
WITH customer_orders AS (
    SELECT DISTINCT customer_id, order_id, order_date
    FROM v_order_line_analytics
    WHERE order_status NOT IN ('cancelled', 'returned')
)
SELECT customer_id, order_id, order_date,
       ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_date, order_id) AS order_sequence,
       LAG(order_date) OVER (PARTITION BY customer_id ORDER BY order_date, order_id) AS previous_order_date
FROM customer_orders ORDER BY customer_id, order_date, order_id;

-- 9. View spot check
SELECT * FROM v_order_line_analytics ORDER BY order_date, order_id, order_item_id LIMIT 12;
