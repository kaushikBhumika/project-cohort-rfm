-- ============================================
-- RFM ANALYSIS
-- Purpose: Score customers on Recency, Frequency,
-- and Monetary value to identify customer segments
-- Dataset: Olist Brazilian E-Commerce (Kaggle)
-- ============================================

WITH rfm_base AS (
  -- Calculate raw R, F, M values per customer
  SELECT 
    c.customer_unique_id,
    MAX(o.order_purchase_timestamp) AS last_purchase_date,  -- most recent order date
    COUNT(DISTINCT o.order_id) AS frequency,                 -- total unique orders placed
    SUM(oi.price) AS monetary                                -- total amount spent
  FROM orders o
  JOIN customers c ON o.customer_id = c.customer_id
  JOIN order_items oi ON o.order_id = oi.order_id
  GROUP BY c.customer_unique_id
),

rfm_scores AS (
  -- Split customers into quartiles (1-4) for each of R, F, M
  -- NOTE: r_score uses DESC, so 1 = best (most recent).
  -- f_score and m_score: 4 = best (most frequent / highest spend).
  SELECT
    customer_unique_id,
    last_purchase_date,
    frequency,
    monetary,
    NTILE(4) OVER (ORDER BY last_purchase_date DESC) AS r_score,
    NTILE(4) OVER (ORDER BY frequency) AS f_score,
    NTILE(4) OVER (ORDER BY monetary) AS m_score
  FROM rfm_base
),

rfm_segments AS (
  -- Assign a segment label based on the combination of scores
  SELECT *,
    CASE 
      WHEN r_score = 1 AND f_score >= 3 AND m_score >= 3 THEN 'Champions'
      WHEN r_score = 1 AND (f_score < 3 OR m_score < 3) THEN 'Promising'
      WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'At Risk'
      WHEN r_score >= 3 AND (f_score < 3 AND m_score < 3) THEN 'Lost'
      ELSE 'Needs Attention'
    END AS customer_segment
  FROM rfm_scores
)

-- Final output: every customer with their RFM scores and segment label
SELECT * FROM rfm_segments;


-- ============================================
-- RFM SEGMENT SUMMARY
-- Count of customers per segment
-- ============================================

-- (Re-run with the same CTEs above, or execute as one block)
-- SELECT customer_segment, COUNT(*) AS num_customers
-- FROM rfm_segments
-- GROUP BY customer_segment
-- ORDER BY num_customers DESC;


-- ============================================
-- VALIDATION QUERY: One-time vs. repeat buyers per segment
-- Purpose: Confirms that NTILE's quartile split for Frequency
-- is distorted by the extremely low repeat-purchase rate -
-- most "Champions" turn out to be one-time buyers, not
-- genuinely loyal repeat customers. See README for full discussion.
-- ============================================

-- SELECT 
--   customer_segment,
--   SUM(CASE WHEN frequency = 1 THEN 1 ELSE 0 END) AS one_time_buyers,
--   SUM(CASE WHEN frequency > 1 THEN 1 ELSE 0 END) AS repeat_buyers
-- FROM rfm_segments
-- GROUP BY customer_segment;
