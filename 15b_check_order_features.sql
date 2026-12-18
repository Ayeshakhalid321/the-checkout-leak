-- 15b_check_order_features
-- Purpose: sanity check on the order-level table.
-- Result: 408,781 orders, 49.4% lost — matches Chapter 1 (408,781 - 206,817 kept = 201,964 lost).

SELECT COUNT(*) AS orders, ROUND(100 * AVG(lost), 1) AS lost_pct
FROM `cod-portfolio.ecommerce.order_features`;
