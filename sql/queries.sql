-- =========================================================
-- SupplyChain360: SQL Analytics Query Pack (Milestone 3)
-- =========================================================

-- 1) Overall KPIs
SELECT
  COUNT(*) AS total_lines,
  COUNT(DISTINCT order_id) AS total_orders,
  ROUND(SUM(sales), 2) AS total_sales,
  ROUND(SUM(profit), 2) AS total_profit,
  ROUND(AVG(order_to_ship_days), 2) AS avg_order_to_ship_days,
  ROUND(AVG(fuel_price_usd_per_gallon), 3) AS avg_fuel_price
FROM fact_orders;

-- 2) Sales & Profit by Category
SELECT
  p.category,
  ROUND(SUM(f.sales), 2) AS sales,
  ROUND(SUM(f.profit), 2) AS profit,
  ROUND(SUM(f.profit) / NULLIF(SUM(f.sales),0), 4) AS profit_margin
FROM fact_orders f
JOIN dim_product p ON f.product_id = p.product_id
GROUP BY p.category
ORDER BY sales DESC;

-- 3) Top 10 Products by Sales
SELECT
  p.product_name,
  p.category,
  ROUND(SUM(f.sales), 2) AS sales
FROM fact_orders f
JOIN dim_product p ON f.product_id = p.product_id
GROUP BY p.product_name, p.category
ORDER BY sales DESC
LIMIT 10;

-- 4) Regions: Sales, Profit, Avg Delay
SELECT
  f.region,
  ROUND(SUM(f.sales), 2) AS sales,
  ROUND(SUM(f.profit), 2) AS profit,
  ROUND(AVG(f.order_to_ship_days), 2) AS avg_order_to_ship_days
FROM fact_orders f
GROUP BY f.region
ORDER BY sales DESC;

-- 5) Ship Mode performance
SELECT
  ship_mode,
  COUNT(*) AS lines,
  ROUND(AVG(order_to_ship_days), 2) AS avg_order_to_ship_days,
  ROUND(AVG(transit_days), 2) AS avg_transit_days,
  ROUND(SUM(sales), 2) AS sales
FROM vw_tableau_orders
GROUP BY ship_mode
ORDER BY avg_order_to_ship_days ASC;

-- 6) Stockout rate overall
SELECT
  COUNT(*) AS lines,
  SUM(stockout) AS stockout_lines,
  ROUND(1.0 * SUM(stockout) / COUNT(*), 4) AS stockout_rate
FROM fact_orders;

-- 7) Stockout rate by Category
SELECT
  p.category,
  COUNT(*) AS lines,
  SUM(f.stockout) AS stockout_lines,
  ROUND(1.0 * SUM(f.stockout) / COUNT(*), 4) AS stockout_rate
FROM fact_orders f
JOIN dim_product p ON f.product_id = p.product_id
GROUP BY p.category
ORDER BY stockout_rate DESC;

-- 8) Profit impact of Stockout
SELECT
  stockout,
  COUNT(*) AS lines,
  ROUND(SUM(sales), 2) AS sales,
  ROUND(SUM(profit), 2) AS profit,
  ROUND(AVG(order_to_ship_days), 2) AS avg_order_to_ship_days
FROM fact_orders
GROUP BY stockout;

-- 9) Holiday vs Non-holiday: Order delay
SELECT
  order_on_holiday,
  COUNT(*) AS lines,
  ROUND(AVG(order_to_ship_days), 2) AS avg_order_to_ship_days
FROM fact_orders
GROUP BY order_on_holiday;

-- 10) Ship on holiday impact
SELECT
  ship_on_holiday,
  COUNT(*) AS lines,
  ROUND(AVG(order_to_ship_days), 2) AS avg_order_to_ship_days
FROM fact_orders
GROUP BY ship_on_holiday;

-- 11) Near-holiday effect
SELECT
  order_near_holiday,
  COUNT(*) AS lines,
  ROUND(AVG(order_to_ship_days), 2) AS avg_order_to_ship_days,
  ROUND(SUM(sales), 2) AS sales
FROM fact_orders
GROUP BY order_near_holiday;

-- 12) Fuel price buckets vs delay (proxy correlation)
SELECT
  CASE
    WHEN fuel_price_usd_per_gallon < 3.0 THEN "<3.0"
    WHEN fuel_price_usd_per_gallon < 3.5 THEN "3.0-3.5"
    WHEN fuel_price_usd_per_gallon < 4.0 THEN "3.5-4.0"
    ELSE ">=4.0"
  END AS fuel_bucket,
  COUNT(*) AS lines,
  ROUND(AVG(order_to_ship_days), 2) AS avg_order_to_ship_days,
  ROUND(AVG(profit), 2) AS avg_profit
FROM fact_orders
GROUP BY fuel_bucket
ORDER BY fuel_bucket;

-- 13) Monthly trend: sales, profit, delay
SELECT
  substr(order_date, 1, 7) AS order_month,
  ROUND(SUM(sales), 2) AS sales,
  ROUND(SUM(profit), 2) AS profit,
  ROUND(AVG(order_to_ship_days), 2) AS avg_order_to_ship_days
FROM fact_orders
GROUP BY order_month
ORDER BY order_month;

-- 14) Return rate overall (Returned = "Yes")
SELECT
  COUNT(*) AS lines,
  SUM(CASE WHEN returned_flag = 'Yes' THEN 1 ELSE 0 END) AS returned_lines,
  ROUND(1.0 * SUM(CASE WHEN returned_flag = 'Yes' THEN 1 ELSE 0 END) / COUNT(*), 4) AS return_rate
FROM fact_orders;

-- 15) Return rate by category
SELECT
  p.category,
  COUNT(*) AS lines,
  ROUND(1.0 * SUM(CASE WHEN f.returned_flag='Yes' THEN 1 ELSE 0 END) / COUNT(*), 4) AS return_rate
FROM fact_orders f
JOIN dim_product p ON f.product_id = p.product_id
GROUP BY p.category
ORDER BY return_rate DESC;

-- 16) Loss-making products (top 15 by negative profit)
SELECT
  p.product_name,
  p.category,
  ROUND(SUM(f.sales), 2) AS sales,
  ROUND(SUM(f.profit), 2) AS profit
FROM fact_orders f
JOIN dim_product p ON f.product_id = p.product_id
GROUP BY p.product_name, p.category
HAVING SUM(f.profit) < 0
ORDER BY profit ASC
LIMIT 15;

-- 17) Customers with highest sales
SELECT
  c.customer_name,
  c.segment,
  ROUND(SUM(f.sales), 2) AS sales,
  ROUND(SUM(f.profit), 2) AS profit
FROM fact_orders f
JOIN dim_customer c ON f.customer_id = c.customer_id
GROUP BY c.customer_name, c.segment
ORDER BY sales DESC
LIMIT 15;

-- 18) Region + Category performance matrix
SELECT
  f.region,
  p.category,
  ROUND(SUM(f.sales), 2) AS sales,
  ROUND(SUM(f.profit), 2) AS profit
FROM fact_orders f
JOIN dim_product p ON f.product_id = p.product_id
GROUP BY f.region, p.category
ORDER BY f.region, sales DESC;

-- 19) Identify extreme delays (top 20 order_to_ship_days)
SELECT
  order_id,
  order_date,
  ship_date,
  ship_mode,
  order_to_ship_days,
  region,
  ROUND(sales,2) AS sales,
  ROUND(profit,2) AS profit
FROM fact_orders
ORDER BY order_to_ship_days DESC
LIMIT 20;

-- 20) Stockout hot-spots by product
SELECT
  p.product_name,
  p.category,
  COUNT(*) AS lines,
  SUM(f.stockout) AS stockout_lines,
  ROUND(1.0 * SUM(f.stockout) / COUNT(*), 4) AS stockout_rate
FROM fact_orders f
JOIN dim_product p ON f.product_id = p.product_id
GROUP BY p.product_name, p.category
HAVING COUNT(*) >= 20
ORDER BY stockout_rate DESC
LIMIT 20;