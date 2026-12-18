-- 15_create_order_features
-- Purpose: one row per order with only the information known at checkout, plus the target 'lost'
--          (1 = nothing in the order was kept). Customer history counts ONLY earlier orders,
--          to avoid data leakage. Used by 02_cancellation_model.ipynb.
-- Check: 408,781 orders, 49.4% lost (see 15b_check_order_features).

CREATE OR REPLACE VIEW `cod-portfolio.ecommerce.order_features` AS
WITH orders AS (
  SELECT
    increment_id,
    ANY_VALUE(customer_id)     AS customer_id,
    MIN(DATE(created_at))      AS order_date,
    ANY_VALUE(payment_method)  AS payment_method,
    COUNT(*)                   AS n_items,
    SUM(grand_total)           AS order_value,
    SUM(discount_amount)       AS discount,
    ARRAY_AGG(IFNULL(category_name_1, 'Unknown') ORDER BY grand_total DESC LIMIT 1)[OFFSET(0)] AS main_category,
    MAX(IF(order_outcome = 'Kept sale', 1, 0)) AS any_kept
  FROM `cod-portfolio.ecommerce.orders_clean`
  GROUP BY increment_id
)
SELECT
  increment_id,
  order_date,
  payment_method,
  main_category,
  n_items,
  order_value,
  discount,
  EXTRACT(DAYOFWEEK FROM order_date) AS day_of_week,
  CASE
    WHEN FORMAT_DATE('%Y-%m', order_date) IN ('2016-11', '2017-11') THEN 'Blessed Friday'
    WHEN order_date BETWEEN '2017-05-27' AND '2017-06-25'
      OR order_date BETWEEN '2018-05-17' AND '2018-06-15' THEN 'Ramadan'
    ELSE 'Normal'
  END AS period,
  IF(customer_id IS NULL, 0,
     COUNT(*) OVER (PARTITION BY customer_id ORDER BY SAFE_CAST(increment_id AS INT64)
                    ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING)) AS prior_orders,
  IF(customer_id IS NULL, 0,
     IFNULL(SUM(any_kept) OVER (PARTITION BY customer_id ORDER BY SAFE_CAST(increment_id AS INT64)
                    ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING), 0)) AS prior_kept_orders,
  1 - any_kept AS lost
FROM orders;
