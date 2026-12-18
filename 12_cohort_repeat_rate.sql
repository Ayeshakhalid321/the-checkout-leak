-- 12_cohort_repeat_rate
-- Purpose: cohort retention. For customers whose FIRST kept order was in a given month,
--          what share placed another kept order within 90 days? Cohorts after Apr 2018 excluded
--          (not enough time to return).
-- Finding: repeat rate fell from 23–35% (2016) to 13.6% (Mar 2018). Blessed Friday cohorts were
--          4–6x larger than normal months and returned at a normal rate.

WITH kept AS (
  SELECT customer_id, increment_id, MIN(DATE(created_at)) AS order_date
  FROM `cod-portfolio.ecommerce.orders_clean`
  WHERE order_outcome = 'Kept sale' AND customer_id IS NOT NULL
  GROUP BY customer_id, increment_id
),
first_order AS (
  SELECT customer_id, MIN(order_date) AS first_date
  FROM kept
  GROUP BY customer_id
),
flagged AS (
  SELECT
    f.customer_id,
    DATE_TRUNC(f.first_date, MONTH) AS cohort_month,
    COUNTIF(k.order_date > f.first_date
            AND k.order_date <= DATE_ADD(f.first_date, INTERVAL 90 DAY)) > 0 AS came_back_90d
  FROM first_order f
  JOIN kept k USING (customer_id)
  GROUP BY f.customer_id, cohort_month
)
SELECT
  cohort_month,
  COUNT(*) AS new_customers,
  ROUND(100 * COUNTIF(came_back_90d) / COUNT(*), 1) AS repeat_within_90d_pct
FROM flagged
WHERE cohort_month <= DATE '2018-04-01'
GROUP BY cohort_month
ORDER BY cohort_month;
