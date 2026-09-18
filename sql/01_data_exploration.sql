-- ============================================
-- DATA EXPLORATION & SANITY CHECKS
-- Purpose: Verify data quality before building
-- cohort and RFM analyses
-- Dataset: Olist Brazilian E-Commerce (Kaggle)
-- ============================================

-- Check the date range of orders in the dataset
SELECT MIN(order_purchase_timestamp), MAX(order_purchase_timestamp) 
FROM orders;

-- Check for nulls in the timestamp column (critical for cohort analysis)
SELECT COUNT(*) 
FROM orders 
WHERE order_purchase_timestamp IS NULL;

-- Check for nulls in price (critical for RFM monetary calculation)
SELECT COUNT(*) 
FROM order_items 
WHERE price IS NULL;

-- Peek at actual rows to confirm data shape looks correct
SELECT * FROM orders LIMIT 10;
SELECT * FROM order_items LIMIT 10;

-- Row count sanity checks across all imported tables
SELECT COUNT(*) FROM customers;
SELECT COUNT(*) FROM orders;
SELECT COUNT(*) FROM order_items;
SELECT COUNT(*) FROM products;

-- Important data quirk: customer_id is unique PER ORDER in this dataset,
-- while customer_unique_id is the real, permanent customer identifier.
-- Confirmed below - customer_unique_id count is lower than customer_id count,
-- proving repeat customers exist under multiple customer_id values.
SELECT COUNT(DISTINCT customer_id) FROM customers;
SELECT COUNT(DISTINCT customer_unique_id) FROM customers;
