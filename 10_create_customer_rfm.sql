-- 10_create_customer_rfm
-- Purpose: one row per customer with Recency, Frequency and Monetary value, counting ONLY kept sales,
--          plus a rule-based segment. Recency is measured against the last date in the data (2018-08-28).
-- Finding: see 11_segment_summary.

CREATE OR REPLACE VIEW `cod-portfolio.ecommerce.customer_rfm` AS
WITH per_customer AS (
  SELECT
    customer_id,
    COUNT(DISTINCT IF(order_outcome = 'Kept sale', increment_id, NULL)) AS frequency,
    SUM(IF(order_outcome = 'Kept sale', grand_total, 0))                AS monetary,
    MAX(IF(order_outcome = 'Kept sale', DATE(created_at), NULL))        AS last_kept_date,
    MIN(DATE(created_at))                                               AS first_order_date,
    COUNT(DISTINCT increment_id)                                        AS all_orders,
    SUM(grand_total)                                                    AS all_value
  FROM `cod-portfolio.ecommerce.orders_clean`
  WHERE customer_id IS NOT NULL
  GROUP BY customer_id
),
with_recency AS (
  SELECT *,
    DATE_DIFF(DATE '2018-08-28', last_kept_date, DAY) AS recency_days
  FROM per_customer
)
SELECT *,
  CASE
    WHEN frequency = 0                              THEN 'Never converted'
    WHEN frequency >= 5 AND recency_days <= 90      THEN 'Champions'
    WHEN frequency >= 3 AND recency_days <= 180     THEN 'Loyal'
    WHEN frequency >= 2 AND recency_days > 180      THEN 'At risk'
    WHEN frequency = 1  AND recency_days <= 90      THEN 'New'
    WHEN frequency = 1  AND recency_days > 180      THEN 'One-time, lapsed'
    ELSE 'Needs attention'
  END AS segment
FROM with_recency;
