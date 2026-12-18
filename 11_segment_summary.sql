-- 11_segment_summary
-- Purpose: customers, kept revenue and leaked value per RFM segment.
-- Finding: 35,205 customers (30.5%) never had a single order kept, after trying to spend PKR 1.11 bn
--          (a third of all leaked value). Champions + Loyal (4.8% of customers) bring 35.6% of kept revenue.
--          'At risk' customers hold the largest share of kept revenue (37.9%).

SELECT
  segment,
  COUNT(*) AS customers,
  ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)            AS pct_customers,
  ROUND(SUM(monetary))                                        AS kept_value_pkr,
  ROUND(100 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1)  AS pct_kept_value,
  ROUND(AVG(frequency), 1)                                    AS avg_kept_orders,
  ROUND(SUM(all_value - monetary))                            AS leaked_value_pkr
FROM `cod-portfolio.ecommerce.customer_rfm`
GROUP BY segment
ORDER BY kept_value_pkr DESC;
