DROP VIEW IF EXISTS vw_tableau_orders;

CREATE VIEW vw_tableau_orders AS
SELECT
  f.row_id,
  f.order_id,
  f.order_date,
  f.ship_date,
  f.delivery_date,

  c.customer_name,
  c.segment,

  p.product_name,
  p.category,
  p.sub_category,
  p.supplier,

  f.city,
  f.state,
  f.postal_code,
  f.region,

  s.ship_mode,
  s.transit_days,

  f.sales,
  f.quantity,
  f.discount,
  f.profit,
  f.unit_price,

  f.inventory_level,
  f.starting_inventory,
  f.stockout,

  f.order_to_ship_days,

  f.order_on_holiday,
  f.ship_on_holiday,
  f.order_near_holiday,

  f.fuel_price_usd_per_gallon,

  f.returned_flag
FROM fact_orders f
LEFT JOIN dim_customer c ON f.customer_id = c.customer_id
LEFT JOIN dim_product  p ON f.product_id  = p.product_id
LEFT JOIN dim_shipmode s ON f.ship_mode   = s.ship_mode;