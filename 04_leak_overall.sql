-- 04_leak_overall
-- Purpose: how total order value splits into kept sales, refunds and cancellations.
-- Finding: Cancelled 58.4% (PKR 2.91 bn), Kept 32.7% (PKR 1.63 bn), Refunded 8.9% (PKR 0.44 bn).

SELECT
  order_outcome,
  COUNT(DISTINCT increment_id) AS orders,
  ROUND(SUM(grand_total)) AS value_pkr,
  ROUND(100 * SUM(grand_total) / SUM(SUM(grand_total)) OVER (), 1) AS pct_of_value
FROM `cod-portfolio.ecommerce.orders_clean`
GROUP BY order_outcome
ORDER BY value_pkr DESC;
