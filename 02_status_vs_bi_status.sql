-- 02_status_vs_bi_status
-- Purpose: crosstab of order status against the company's own BI label (bi_status),
--          so the definition of "leak" follows the company's logic, not my guess.
-- Finding: Gross = never went through; Net = complete/closed; Valid = went through but includes refunds.
--          1 row carries an Excel '#REF!' error in bi_status.

SELECT
  bi_status,
  status,
  COUNT(*) AS items
FROM `cod-portfolio.ecommerce.orders_raw`
GROUP BY bi_status, status
ORDER BY bi_status, items DESC;
