DROP TABLE IF EXISTS dim_customer_fix;
DROP TABLE IF EXISTS dim_product_fix;
DROP TABLE IF EXISTS dim_shipmode_fix;

-- CUSTOMER (one row per customer_id)
CREATE TABLE dim_customer_fix AS
SELECT
  "Customer ID" AS customer_id,
  MAX("Customer Name") AS customer_name,
  MAX("Segment") AS segment
FROM orders_raw
GROUP BY "Customer ID";

-- PRODUCT (one row per product_id)
CREATE TABLE dim_product_fix AS
SELECT
  "Product ID" AS product_id,
  MAX("Product Name") AS product_name,
  MAX("Category") AS category,
  MAX("Sub-Category") AS sub_category,
  MAX("Supplier") AS supplier
FROM orders_raw
GROUP BY "Product ID";

-- SHIPMODE (one row per ship_mode)
CREATE TABLE dim_shipmode_fix AS
SELECT
  "Ship Mode" AS ship_mode,
  MAX("Transit_Days") AS transit_days
FROM orders_raw
GROUP BY "Ship Mode";

-- Swap tables (rename)
DROP TABLE IF EXISTS dim_customer;
ALTER TABLE dim_customer_fix RENAME TO dim_customer;

DROP TABLE IF EXISTS dim_product;
ALTER TABLE dim_product_fix RENAME TO dim_product;

DROP TABLE IF EXISTS dim_shipmode;
ALTER TABLE dim_shipmode_fix RENAME TO dim_shipmode;sqlite3 data/db/supplychain360.db < sql/fix_dims.sql