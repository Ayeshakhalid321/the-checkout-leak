-- 07_leak_by_month
-- Purpose: how the leak changes month by month, and around campaigns.
-- Finding: normal months leak 63–76%. Blessed Friday months leak less (Nov 2016: 63.5%, Nov 2017: 54.8%).
--          Ramadan months do not. Leak peaked at 87.8% in Jul 2018 as average order value jumped.

SELECT
  DATE_TRUNC(DATE(created_at), MONTH) AS month,
  COUNT(DISTINCT increment_id) AS orders,
  ROUND(SUM(grand_total)) AS total_value_pkr,
  ROUND(SUM(IF(order_outcome != 'Kept sale', grand_total, 0))) AS leaked_pkr,
  ROUND(100 * SAFE_DIVIDE(SUM(IF(order_outcome != 'Kept sale', grand_total, 0)), SUM(grand_total)), 1) AS leak_pct
FROM `cod-portfolio.ecommerce.orders_clean`
GROUP BY month
ORDER BY month;
