-- 09_true_leak
-- Purpose: remove double counting from checkout retries — split cancelled value into
--          'recovered by a later kept order' vs 'truly lost'.
-- Finding: PKR 0.45 bn (15%) of cancelled value was recovered on a later try; PKR 2.47 bn was truly lost.
--          Real leak incl. refunds ≈ PKR 2.91 bn (~58% of order value).

WITH cancelled AS (
  SELECT increment_id, customer_id, sku,
         DATE(created_at) AS order_date,
         SUM(grand_total) AS value_pkr
  FROM `cod-portfolio.ecommerce.orders_clean`
  WHERE order_outcome = 'Cancelled'
  GROUP BY increment_id, customer_id, sku, order_date
),
kept AS (
  SELECT DISTINCT increment_id, customer_id, sku,
         DATE(created_at) AS order_date
  FROM `cod-portfolio.ecommerce.orders_clean`
  WHERE order_outcome = 'Kept sale'
),
flagged AS (
  SELECT c.*,
    EXISTS (
      SELECT 1 FROM kept k
      WHERE k.customer_id = c.customer_id
        AND k.sku = c.sku
        AND SAFE_CAST(k.increment_id AS INT64) > SAFE_CAST(c.increment_id AS INT64)
        AND k.order_date BETWEEN c.order_date AND DATE_ADD(c.order_date, INTERVAL 2 DAY)
    ) AS recovered
  FROM cancelled c
)
SELECT
  IF(recovered, 'Recovered by a later kept order', 'Truly lost') AS cancel_type,
  COUNT(DISTINCT increment_id) AS orders,
  ROUND(SUM(value_pkr)) AS value_pkr
FROM flagged
GROUP BY cancel_type;
