-- ============================================
-- COHORT ANALYSIS
-- Purpose: Measure how many customers return
-- in the months following their first purchase
-- Dataset: Olist Brazilian E-Commerce (Kaggle)
-- ============================================

-- Note: customer_unique_id is used throughout instead of customer_id,
-- since Olist generates a new customer_id per order, while
-- customer_unique_id is the real, permanent customer identifier.

WITH first_purchase AS (
  -- FLOOR 1: Find each customer's first purchase month (their cohort)
  SELECT c.customer_unique_id, 
         DATE_TRUNC('month', MIN(o.order_purchase_timestamp)) AS cohort_month
  FROM orders o
  JOIN customers c ON o.customer_id = c.customer_id
  GROUP BY c.customer_unique_id
),

orders_with_cohort AS (
  -- FLOOR 2: Attach each customer's cohort_month to every one of their orders
  -- Produces one row per order (not per customer)
  SELECT c.customer_unique_id,
         fp.cohort_month,
         DATE_TRUNC('month', o.order_purchase_timestamp) AS order_month
  FROM orders o
  JOIN customers c ON o.customer_id = c.customer_id
  JOIN first_purchase fp ON c.customer_unique_id = fp.customer_unique_id
),

cohort_data AS (
  -- FLOOR 3: Calculate month_number (months since cohort start)
  -- and count unique customers per (cohort_month, month_number)
  SELECT cohort_month,
         order_month,
         (DATE_PART('year', order_month) - DATE_PART('year', cohort_month)) * 12 +
         (DATE_PART('month', order_month) - DATE_PART('month', cohort_month)) AS month_number,
         COUNT(DISTINCT customer_unique_id) AS num_customers
  FROM orders_with_cohort
  GROUP BY cohort_month, order_month
)

-- Final output: cohort retention data, ready to pivot into a
-- retention table (rows = cohort month, columns = month number)
SELECT cohort_month, month_number, num_customers
FROM cohort_data
ORDER BY cohort_month, month_number;
