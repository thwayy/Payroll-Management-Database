-- creating the table
CREATE TABLE orders_data (
	order_id SERIAL PRIMARY KEY,
	user_id INT,
	product_category VARCHAR(255),
	units_sold INT,
	unit_price NUMERIC(10,3),
	order_date DATE
);
-- generating over 120,000 records of random data
INSERT INTO orders_data(user_id, product_category, units_sold, unit_price, order_date)
	SELECT
		(RANDOM() * 90000)::INT + 10000 AS user_id, --10,000-99,999 users
		CASE (1 + (RANDOM() * 9)::INT)
			WHEN 1 THEN 'Furniture'
			WHEN 2 THEN 'Toys & Recreation'
			WHEN 3 THEN 'Clothing'
			WHEN 4 THEN 'Books'
			WHEN 5 THEN 'Electronics'
			WHEN 6 THEN 'Groceries'
			WHEN 7 THEN 'Drinks'
			WHEN 8 THEN 'Pets'
			ELSE 'Beauty & Health'
		END AS product_category,
		(RANDOM() * 50)::INT + 1 AS units_sold, --1 to 50 units sold
		(RANDOM() * 5000)::NUMERIC(10,2) AS unit_price, --Price up to €5000
		NOW() - (RANDOM() * 365)::INT * INTERVAL '1 day' AS order_date --Dates from last year
	FROM generate_series(1, 125000); --over 120,000 records

-- for video demo purposes
SELECT * FROM orders_data;

-- show user_id range
SELECT * FROM orders_data ORDER BY user_id;

-- show product_categories
SELECT DISTINCT product_category FROM orders_data; 

-- show date range
SELECT MIN(order_date) AS start_date, MAX(order_date) AS end_date FROM orders_data; 

-- Queries
-- a)  top 5 categories by total revenue
SELECT product_category, SUM(units_sold * unit_price) AS total_revenue 
FROM orders_data 
GROUP BY product_category
ORDER BY total_revenue DESC LIMIT 5;

-- b)  average number of units sold per order for each product_category
SELECT product_category, ROUND(AVG(units_sold),2) AS avg_units_sold FROM orders_data 
GROUP BY product_category;

-- c)  the total revenue generated per day for the last 7 days
SELECT order_date, SUM(units_sold * unit_price) AS total_revenue 
FROM orders_data 
GROUP BY order_date
ORDER BY order_date DESC LIMIT 7;

-- d)  using index to optimize queries that frequently use order_date and user_id
-- explain analyze to describe how indexing affects query performance

-- create index
CREATE INDEX idx_order_date ON orders_data(order_date);
CREATE INDEX idx_user_id ON orders_data(user_id);

-- explain analyze to get 
EXPLAIN ANALYZE SELECT * FROM orders_data WHERE order_date = '2025-11-03';
EXPLAIN ANALYZE SELECT * FROM orders_data WHERE user_id = '99999';

DROP INDEX IF EXISTS idx_order_date;
DROP INDEX IF EXISTS idx_user_id;

-- e)  count of orders where the total order value exceeds €2000 
SELECT COUNT(order_id) AS order_value_over_2000
FROM orders_data WHERE (units_sold * unit_price) > 2000;