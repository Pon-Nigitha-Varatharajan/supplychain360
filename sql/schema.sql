-- Drop existing tables (reload friendly)
DROP TABLE IF EXISTS fact_orders;
DROP TABLE IF EXISTS dim_customer;
DROP TABLE IF EXISTS dim_product;
DROP TABLE IF EXISTS dim_location;
DROP TABLE IF EXISTS dim_shipmode;
DROP TABLE IF EXISTS dim_date;

-- CUSTOMER
CREATE TABLE dim_customer AS
SELECT DISTINCT
  "Customer ID" AS customer_id,
  "Customer Name" AS customer_name,
  "Segment" AS segment
FROM orders_raw;

-- PRODUCT
CREATE TABLE dim_product AS
SELECT DISTINCT
  "Product ID" AS product_id,
  "Product Name" AS product_name,
  "Category" AS category,
  "Sub-Category" AS sub_category,
  "Supplier" AS supplier
FROM orders_raw;

-- LOCATION
CREATE TABLE dim_location AS
SELECT DISTINCT
  "City" AS city,
  "State" AS state,
  "Postal Code" AS postal_code,
  "Region" AS region,
  "Country" AS country,
  "Warehouse" AS warehouse
FROM orders_raw;

-- SHIPMODE
CREATE TABLE dim_shipmode AS
SELECT DISTINCT
  "Ship Mode" AS ship_mode,
  "Transit_Days" AS transit_days
FROM orders_raw;

-- DATE DIM (from order + ship + delivery)
CREATE TABLE dim_date AS
WITH d AS (
  SELECT "Order Date" AS dt FROM orders_raw
  UNION
  SELECT "Ship Date"  AS dt FROM orders_raw
  UNION
  SELECT "Delivery Date" AS dt FROM orders_raw
)
SELECT DISTINCT
  dt AS date,
  CAST(strftime('%Y', dt) AS INTEGER) AS year,
  CAST(strftime('%m', dt) AS INTEGER) AS month,
  CAST(strftime('%d', dt) AS INTEGER) AS day,
  strftime('%W', dt) AS week_of_year,
  CASE WHEN strftime('%w', dt) IN ('0','6') THEN 1 ELSE 0 END AS is_weekend
FROM d
WHERE dt IS NOT NULL;

-- FACT TABLE
CREATE TABLE fact_orders AS
SELECT
  "Row ID" AS row_id,
  "Order ID" AS order_id,

  "Order Date" AS order_date,
  "Ship Date" AS ship_date,
  "Delivery Date" AS delivery_date,

  "Customer ID" AS customer_id,
  "Product ID" AS product_id,

  "City" AS city,
  "State" AS state,
  "Postal Code" AS postal_code,
  "Region" AS region,

  "Ship Mode" AS ship_mode,

  "Sales" AS sales,
  "Quantity" AS quantity,
  "Discount" AS discount,
  "Profit" AS profit,
  "Unit Price" AS unit_price,

  "Inventory_Level" AS inventory_level,
  "Starting Inventory" AS starting_inventory,
  "Stockout" AS stockout,

  "Order_to_Ship_Days" AS order_to_ship_days,

  "Order_On_Holiday" AS order_on_holiday,
  "Ship_On_Holiday" AS ship_on_holiday,
  "Order_Near_Holiday" AS order_near_holiday,

  "Fuel_Price_USD_per_Gallon" AS fuel_price_usd_per_gallon,

  "Returned" AS returned_flag
FROM orders_raw;

-- Indexes for joins
CREATE INDEX IF NOT EXISTS idx_fact_customer ON fact_orders(customer_id);
CREATE INDEX IF NOT EXISTS idx_fact_product ON fact_orders(product_id);
CREATE INDEX IF NOT EXISTS idx_fact_orderdate ON fact_orders(order_date);
CREATE INDEX IF NOT EXISTS idx_fact_shipdate ON fact_orders(ship_date);
CREATE INDEX IF NOT EXISTS idx_fact_region ON fact_orders(region);