-- 03_create_orders_clean
-- Purpose: clean view used by every later query.
--   * Labels each row as 'Kept sale', 'Refunded' or 'Cancelled'
--   * Refunds are treated as leak (no revenue, delivery already paid), unlike the BI team's 'Valid' label
--   * Removes the 1 corrupted '#REF!' row

CREATE OR REPLACE VIEW `cod-portfolio.ecommerce.orders_clean` AS
SELECT
  *,
  CASE
    WHEN status IN ('complete','closed','received','cod','paid','exchange') THEN 'Kept sale'
    WHEN status IN ('order_refunded','refund') THEN 'Refunded'
    ELSE 'Cancelled'
  END AS order_outcome
FROM `cod-portfolio.ecommerce.orders_raw`
WHERE COALESCE(bi_status, '') != '#REF!';
