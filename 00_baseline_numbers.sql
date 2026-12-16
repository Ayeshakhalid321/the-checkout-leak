-- 00_baseline_numbers
-- Purpose: size of the dataset before any analysis — rows, orders, customers, date range, total order value.
-- Finding: 584,524 order lines, 408,782 orders, 115,326 customers, 1 Jul 2016 – 28 Aug 2018, ~PKR 4.99 bn.
-- Note: one row = one product inside an order, so orders are counted with COUNT(DISTINCT increment_id).

SELECT
  COUNT(*)                      AS total_rows,
  COUNT(DISTINCT increment_id)  AS total_orders,
  COUNT(DISTINCT customer_id)   AS total_customers,
  MIN(created_at)               AS first_date,
  MAX(created_at)               AS last_date,
  ROUND(SUM(grand_total))       AS total_value_pkr
FROM `cod-portfolio.ecommerce.orders_raw`;
