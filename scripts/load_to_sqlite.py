import sqlite3
import pandas as pd
from pathlib import Path
import os

CSV_PATH = Path("data/processed/supplychain_final.csv")
DB_PATH = Path("data/db/supplychain360.db")

os.makedirs(DB_PATH.parent, exist_ok=True)

df = pd.read_csv(
    CSV_PATH,
    parse_dates=["Order Date", "Ship Date", "Delivery Date"],
    low_memory=False
)

# SQLite stores dates best as ISO strings
for c in ["Order Date", "Ship Date", "Delivery Date"]:
    df[c] = pd.to_datetime(df[c], errors="coerce").dt.strftime("%Y-%m-%d")

con = sqlite3.connect(DB_PATH)
cur = con.cursor()

cur.execute("DROP TABLE IF EXISTS orders_raw;")
con.commit()

df.to_sql("orders_raw", con, index=False)

# Indexes to make queries fast
cur.execute('CREATE INDEX IF NOT EXISTS idx_orders_raw_orderdate ON orders_raw("Order Date");')
cur.execute('CREATE INDEX IF NOT EXISTS idx_orders_raw_shipdate ON orders_raw("Ship Date");')
cur.execute('CREATE INDEX IF NOT EXISTS idx_orders_raw_customer ON orders_raw("Customer ID");')
cur.execute('CREATE INDEX IF NOT EXISTS idx_orders_raw_product ON orders_raw("Product ID");')
cur.execute('CREATE INDEX IF NOT EXISTS idx_orders_raw_region ON orders_raw("Region");')
con.commit()

print("✅ Loaded CSV into SQLite")
print("DB:", DB_PATH.resolve())
print("Table: orders_raw")
print("Rows:", len(df), "Cols:", len(df.columns))

con.close()