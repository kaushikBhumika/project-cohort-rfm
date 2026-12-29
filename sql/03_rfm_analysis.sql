-- 03_rfm_analysis.sql
-- Business question: Which customers are worth re-engaging?
--   Most customers buy only once, so we split them by how recently they bought
--   and how much they spent, to decide where marketing effort should go.
-- Method: RFM segmentation (delivered orders only).
-- R: quartile of last purchase date (4 = most recent)
-- F: fixed rule (1 order = 1, 2 orders = 2, 3+ = 3), not NTILE, because ~97% have 1 order
-- M: quartile of total item price (4 = highest spend), freight excluded
-- See README for definitions and decisions.

WITH rfm_base AS (
  -- Step 1: one row per customer with Recency, Frequency, Monetary raw values
  -- COUNT(DISTINCT order_id) because joining order_items repeats an order once per item
  SELECT c.customer_unique_id,
         MAX(o.order_purchase_timestamp) AS last_purchase_date,   -- Recency
         COUNT(DISTINCT o.order_id) AS frequency,                  -- Frequency
         SUM(oi.price) AS monetary                                 -- Monetary (freight excluded)
  FROM orders o
  JOIN customers c ON o.customer_id = c.customer_id
  JOIN order_items oi ON o.order_id = oi.order_id
  WHERE o.order_status = 'delivered'
  GROUP BY c.customer_unique_id
),
rfm_scores AS (
  -- Step 2: convert raw values into scores
  SELECT customer_unique_id, last_purchase_date, frequency, monetary,
         -- R: ASC so the most recent customers get 4 (higher = better)
         NTILE(4) OVER (ORDER BY last_purchase_date ASC) AS r_score,
         -- F: fixed rule instead of NTILE, because ~97% of customers have frequency = 1
         CASE
           WHEN frequency = 1 THEN 1
           WHEN frequency = 2 THEN 2
           ELSE 3
         END AS f_score,
         -- M: ASC so the highest spenders get 4 (higher = better)
         NTILE(4) OVER (ORDER BY monetary ASC) AS m_score
  FROM rfm_base
),
rfm_segments AS (
  -- Step 3: combine scores into segments
  -- Repeaters (F >= 2) are split by recency only.
  -- One-time buyers (F = 1) are split by recency and spend.
  -- CASE WHEN stops at the first match, and F >= 2 is fully covered by the first two rules,
  -- so the final ELSE only catches one-time buyers with mixed recency/spend.
  SELECT *,
    CASE
      WHEN f_score >= 2 AND r_score >= 3 THEN 'Loyal Repeaters'
      WHEN f_score >= 2 AND r_score <= 2 THEN 'Lapsed Repeaters'
      WHEN f_score = 1 AND r_score >= 3 AND m_score >= 3 THEN 'One-time, Warm'
      WHEN f_score = 1 AND r_score <= 2 AND m_score <= 2 THEN 'One-time, Dormant'
      ELSE 'One-time, Other'
    END AS customer_segment
  FROM rfm_scores
)
-- Final: segment size and quality
-- avg_orders is a sanity check: one-time segments must show exactly 1.00
SELECT customer_segment,
       COUNT(*) AS num_customers,
       ROUND(AVG(monetary), 2) AS avg_spend,
       ROUND(AVG(frequency), 2) AS avg_orders
FROM rfm_segments
GROUP BY customer_segment
ORDER BY num_customers DESC;
