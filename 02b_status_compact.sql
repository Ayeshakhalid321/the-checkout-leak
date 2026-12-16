-- 02b_status_compact
-- Purpose: same crosstab as 02, squeezed into one row per bi_status using STRING_AGG so it fits on one screen.

SELECT
  bi_status,
  STRING_AGG(
    CONCAT(IFNULL(status, '(blank)'), ' (', CAST(items AS STRING), ')'),
    ', '
    ORDER BY items DESC
  ) AS statuses_inside
FROM (
  SELECT bi_status, status, COUNT(*) AS items
  FROM `cod-portfolio.ecommerce.orders_raw`
  GROUP BY bi_status, status
)
GROUP BY bi_status
ORDER BY bi_status;
