-- 13_campaign_comparison
-- Purpose: compare sale periods with normal days on volume, basket size, leak, payment mix,
--          phone share and discount depth. Ramadan dates are approximate for Pakistan.
-- Finding: Blessed Friday sells 5.3x more per day with the lowest leak (57.0%) and deepest discounts (10.5%).
--          Ramadan has the biggest baskets (PKR 22,314), the most phones (67%), the smallest discounts
--          and the highest leak (75.6%).

WITH labelled AS (
  SELECT *,
    CASE
      WHEN FORMAT_DATE('%Y-%m', DATE(created_at)) IN ('2016-11', '2017-11')
        THEN 'Blessed Friday (Nov)'
      WHEN DATE(created_at) BETWEEN '2017-05-27' AND '2017-06-25'
        OR DATE(created_at) BETWEEN '2018-05-17' AND '2018-06-15'
        THEN 'Ramadan'
      WHEN FORMAT_DATE('%Y-%m', DATE(created_at)) IN ('2018-02', '2018-03')
        THEN 'Feb-Mar 2018 spike'
      ELSE 'Normal days'
    END AS period
  FROM `cod-portfolio.ecommerce.orders_clean`
)
SELECT
  period,
  COUNT(DISTINCT DATE(created_at)) AS days,
  COUNT(DISTINCT increment_id) AS orders,
  ROUND(COUNT(DISTINCT increment_id) / COUNT(DISTINCT DATE(created_at))) AS orders_per_day,
  ROUND(SUM(grand_total) / COUNT(DISTINCT increment_id)) AS avg_order_value_pkr,
  ROUND(100 * SAFE_DIVIDE(SUM(IF(order_outcome != 'Kept sale', grand_total, 0)), SUM(grand_total)), 1) AS leak_pct,
  ROUND(100 * COUNT(DISTINCT IF(payment_method = 'cod', increment_id, NULL)) / COUNT(DISTINCT increment_id), 1) AS cod_share_pct,
  ROUND(100 * SUM(IF(category_name_1 = 'Mobiles & Tablets', grand_total, 0)) / SUM(grand_total), 1) AS phones_share_pct,
  ROUND(100 * SAFE_DIVIDE(SUM(discount_amount), SUM(grand_total)), 1) AS discount_pct
FROM labelled
GROUP BY period
ORDER BY orders_per_day DESC;
