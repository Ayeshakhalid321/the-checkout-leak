-- 16_create_dashboard_views
-- Purpose: save the cohort (12) and campaign (13) results as views so Power BI can load them directly
--          for dashboard pages 2 and 3. Run as one script.

CREATE OR REPLACE VIEW `cod-portfolio.ecommerce.cohort_repeat` AS
WITH kept AS (
  SELECT customer_id, increment_id, MIN(DATE(created_at)) AS order_date
  FROM `cod-portfolio.ecommerce.orders_clean`
  WHERE order_outcome = 'Kept sale' AND customer_id IS NOT NULL
  GROUP BY customer_id, increment_id
),
first_order AS (
  SELECT customer_id, MIN(order_date) AS first_date
  FROM kept
  GROUP BY customer_id
),
flagged AS (
  SELECT
    f.customer_id,
    DATE_TRUNC(f.first_date, MONTH) AS cohort_month,
    COUNTIF(k.order_date > f.first_date
            AND k.order_date <= DATE_ADD(f.first_date, INTERVAL 90 DAY)) > 0 AS came_back_90d
  FROM first_order f
  JOIN kept k USING (customer_id)
  GROUP BY f.customer_id, cohort_month
)
SELECT
  cohort_month,
  COUNT(*) AS new_customers,
  ROUND(100 * COUNTIF(came_back_90d) / COUNT(*), 1) AS repeat_within_90d_pct
FROM flagged
WHERE cohort_month <= DATE '2018-04-01'
GROUP BY cohort_month
ORDER BY cohort_month;

CREATE OR REPLACE VIEW `cod-portfolio.ecommerce.campaign_comparison` AS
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
