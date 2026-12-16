-- 06_leak_by_category
-- Purpose: which product categories lose the most money to cancellations and refunds.
-- Finding: Mobiles & Tablets alone leaked PKR 1.83 bn (74.9%) — over half of all leaked value.
--          Mobiles, Appliances and Entertainment together ≈ 77% of the leak.

SELECT
  category_name_1 AS category,
  COUNT(DISTINCT increment_id) AS orders,
  ROUND(SUM(grand_total)) AS total_value_pkr,
  ROUND(SUM(IF(order_outcome != 'Kept sale', grand_total, 0))) AS leaked_pkr,
  ROUND(100 * SAFE_DIVIDE(SUM(IF(order_outcome != 'Kept sale', grand_total, 0)), SUM(grand_total)), 1) AS leak_pct
FROM `cod-portfolio.ecommerce.orders_clean`
GROUP BY category
ORDER BY leaked_pkr DESC;
