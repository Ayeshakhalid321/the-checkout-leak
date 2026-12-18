-- 14_payment_by_period
-- Purpose: each payment method's share of orders and leak rate on Blessed Friday, in Feb-Mar 2018
--          and on normal days, side by side (conditional aggregation as a pivot).
-- Finding: vouchers were 22% of Blessed Friday orders vs 4% normally, and leaked least (38.8%).
--          In Feb-Mar 2018, card and Easypay leaked ~61% vs 82-84% normally.
--          COD is steady (46-55%) in every period; digital methods swing between 60% and 88%.

WITH labelled AS (
  SELECT *,
    CASE
      WHEN FORMAT_DATE('%Y-%m', DATE(created_at)) IN ('2016-11', '2017-11') THEN 'bf'
      WHEN FORMAT_DATE('%Y-%m', DATE(created_at)) IN ('2018-02', '2018-03') THEN 'febmar'
      WHEN DATE(created_at) BETWEEN '2017-05-27' AND '2017-06-25'
        OR DATE(created_at) BETWEEN '2018-05-17' AND '2018-06-15' THEN 'ramadan'
      ELSE 'normal'
    END AS period
  FROM `cod-portfolio.ecommerce.orders_clean`
),
by_method AS (
  SELECT
    period,
    payment_method,
    COUNT(DISTINCT increment_id) AS orders,
    100 * COUNT(DISTINCT increment_id) / SUM(COUNT(DISTINCT increment_id)) OVER (PARTITION BY period) AS share_pct,
    100 * SAFE_DIVIDE(SUM(IF(order_outcome != 'Kept sale', grand_total, 0)), SUM(grand_total)) AS leak_pct
  FROM labelled
  GROUP BY period, payment_method
)
SELECT
  payment_method,
  ROUND(MAX(IF(period = 'bf',     share_pct, NULL)), 1) AS bf_share,
  ROUND(MAX(IF(period = 'febmar', share_pct, NULL)), 1) AS febmar_share,
  ROUND(MAX(IF(period = 'normal', share_pct, NULL)), 1) AS normal_share,
  ROUND(MAX(IF(period = 'bf',     leak_pct,  NULL)), 1) AS bf_leak,
  ROUND(MAX(IF(period = 'febmar', leak_pct,  NULL)), 1) AS febmar_leak,
  ROUND(MAX(IF(period = 'normal', leak_pct,  NULL)), 1) AS normal_leak
FROM by_method
WHERE payment_method IN ('cod', 'Payaxis', 'Easypay', 'easypay_voucher', 'jazzvoucher', 'jazzwallet', 'bankalfalah')
GROUP BY payment_method
ORDER BY normal_share DESC;
