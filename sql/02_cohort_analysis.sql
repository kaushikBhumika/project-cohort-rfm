-- Business question: Do customers come back after their first purchase?
--   If few return, growth depends entirely on acquiring new customers, so we need
--   to know what % of each month's new customers buy again, and how soon they drop off.
-- Method: cohort retention (delivered orders only).
-- Customer = customer_unique_id (customer_id changes with every order).
-- Cohorts under 200 customers excluded (Sep, Dec 2016: 1 customer each).
-- month_number 0 = first purchase month.
-- See README for definitions and decisions.


WITH first_purchase AS (
  -- Step 1: one row per customer, with the month of their first purchase
  SELECT c.customer_unique_id,
         DATE_TRUNC('month', MIN(o.order_purchase_timestamp)) AS cohort_month
  FROM orders o
  JOIN customers c ON o.customer_id = c.customer_id
  WHERE o.order_status = 'delivered'
  GROUP BY c.customer_unique_id
),
orders_with_cohort AS (
  -- Step 2: one row per order, with the customer's cohort attached
  SELECT c.customer_unique_id,
         fp.cohort_month,
         DATE_TRUNC('month', o.order_purchase_timestamp) AS order_month
  FROM orders o
  JOIN customers c ON o.customer_id = c.customer_id
  JOIN first_purchase fp ON c.customer_unique_id = fp.customer_unique_id
  WHERE o.order_status = 'delivered'
),
cohort_data AS (
  -- Step 3: months since first purchase, and unique customers active
  -- in each (cohort, month_number) combination
  SELECT cohort_month,
         (DATE_PART('year', order_month) - DATE_PART('year', cohort_month)) * 12 +
         (DATE_PART('month', order_month) - DATE_PART('month', cohort_month)) AS month_number,
         COUNT(DISTINCT customer_unique_id) AS num_customers
  FROM orders_with_cohort
  GROUP BY cohort_month, order_month
),
with_pct AS (
  -- Step 4: cohort size (= month 0 count) and retention %
  -- 100.0 (not 100) forces decimal division in PostgreSQL
  SELECT cohort_month,
         month_number,
         num_customers,
         FIRST_VALUE(num_customers) OVER (
           PARTITION BY cohort_month ORDER BY month_number
         ) AS cohort_size,
         ROUND(100.0 * num_customers /
               FIRST_VALUE(num_customers) OVER (
                 PARTITION BY cohort_month ORDER BY month_number
               ), 2) AS retention_pct
  FROM cohort_data
)
SELECT cohort_month,
       month_number,
       num_customers,
       retention_pct
FROM with_pct
WHERE cohort_size >= 200   -- exclude tiny cohorts
ORDER BY cohort_month, month_number;
