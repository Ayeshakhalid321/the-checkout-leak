-- 05_leak_by_payment_method
-- Purpose: does cash on delivery lose more money than other payment methods?
-- Finding: No. COD leaks the least of the major methods (47.6%); card, bank and wallet payments leak 75–87%.

SELECT
  payment_method,
  COUNT(DISTINCT increment_id) AS orders,
  ROUND(SUM(grand_total)) AS total_value_pkr,
  ROUND(SUM(IF(order_outcome = 'Cancelled', grand_total, 0))) AS cancelled_pkr,
  ROUND(SUM(IF(order_outcome = 'Refunded',  grand_total, 0))) AS refunded_pkr,
  ROUND(100 * SAFE_DIVIDE(SUM(IF(order_outcome != 'Kept sale', grand_total, 0)), SUM(grand_total)), 1) AS leak_pct
FROM `cod-portfolio.ecommerce.orders_clean`
GROUP BY payment_method
ORDER BY total_value_pkr DESC;
