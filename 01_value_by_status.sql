-- 01_value_by_status
-- Purpose: how much order value sits in each order status, and its share of the total.
-- Finding: 'canceled' holds 58.3% of all order value but only ~34% of order lines — cancelled orders are the expensive ones.

SELECT
  status,
  COUNT(DISTINCT increment_id)  AS orders,
  ROUND(SUM(grand_total))       AS value_pkr,
  ROUND(100 * SUM(grand_total) / SUM(SUM(grand_total)) OVER (), 1) AS pct_of_value
FROM `cod-portfolio.ecommerce.orders_raw`
GROUP BY status
ORDER BY value_pkr DESC;
