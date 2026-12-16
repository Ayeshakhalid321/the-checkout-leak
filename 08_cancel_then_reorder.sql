-- 08_cancel_then_reorder
-- Purpose: test whether "cancelled" digital orders were failed checkouts rather than customers walking away.
--          For each cancelled order: did the same customer order the same product again within 2 days?
-- Finding: ~57% of card and wallet cancellations were retried (COD: 33%). Many retries failed again.

WITH cancelled AS (
  SELECT DISTINCT increment_id, customer_id, sku, payment_method,
         DATE(created_at) AS order_date
  FROM `cod-portfolio.ecommerce.orders_clean`
  WHERE order_outcome = 'Cancelled'
),
all_orders AS (
  SELECT DISTINCT increment_id, customer_id, sku, order_outcome,
         DATE(created_at) AS order_date
  FROM `cod-portfolio.ecommerce.orders_clean`
)
SELECT
  c.payment_method,
  COUNT(DISTINCT c.increment_id) AS cancelled_orders,
  COUNT(DISTINCT IF(a.increment_id IS NOT NULL, c.increment_id, NULL)) AS reordered_within_2_days,
  COUNT(DISTINCT IF(a.order_outcome = 'Kept sale', c.increment_id, NULL)) AS reorder_was_kept,
  ROUND(100 * SAFE_DIVIDE(
    COUNT(DISTINCT IF(a.increment_id IS NOT NULL, c.increment_id, NULL)),
    COUNT(DISTINCT c.increment_id)), 1) AS reorder_pct
FROM cancelled c
LEFT JOIN all_orders a
  ON  a.customer_id = c.customer_id
  AND a.sku = c.sku
  AND SAFE_CAST(a.increment_id AS INT64) > SAFE_CAST(c.increment_id AS INT64)
  AND a.order_date BETWEEN c.order_date AND DATE_ADD(c.order_date, INTERVAL 2 DAY)
GROUP BY c.payment_method
ORDER BY cancelled_orders DESC;
