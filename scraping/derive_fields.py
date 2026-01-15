import pandas as pd
import numpy as np
import os
from pathlib import Path

# -------------------------------
# 0. File Paths
# -------------------------------

INPUT_FILE = "/Users/ponnigithav/Desktop/supplychain360/data/raw/Retail-Supply-Chain-Sales-Dataset.xlsx"
OUTPUT_FILE = "/Users/ponnigithav/Desktop/supplychain360/data/processed/supplychain_enriched.csv"

# Ensure output directory exists
os.makedirs(Path(OUTPUT_FILE).parent, exist_ok=True)

# -------------------------------
# 1. Load Raw Retail Dataset (Excel)
# -------------------------------

df = pd.read_excel(INPUT_FILE)

print("✅ Loaded file successfully")
print("Columns:", df.columns.tolist())

# -------------------------------
# 2. Standardize / Validate Required Columns
# -------------------------------

required_cols = [
    "Order Date", "Ship Date", "Ship Mode",
    "Region", "Category", "Sales", "Quantity", "Product ID"
]

missing = [c for c in required_cols if c not in df.columns]
if missing:
    raise ValueError(
        f"❌ These required columns are missing in your file: {missing}\n"
        f"Available columns: {df.columns.tolist()}"
    )

# -------------------------------
# 3. Convert Dates (robust)
# -------------------------------

# If your dates are like 11/08/2016 (could be ambiguous), dayfirst=True helps in Indian format.
# If you are sure it's US format (MM/DD/YYYY), you can set dayfirst=False.
df["Order Date"] = pd.to_datetime(df["Order Date"])
df["Ship Date"] = pd.to_datetime(df["Ship Date"])

# Drop rows where critical dates are invalid
df = df.dropna(subset=["Order Date", "Ship Date"])
# Flag abnormal delays (likely backorders or data issues)
df["Backorder_Flag"] = (df["Order_to_Ship_Days"] > 14).astype(int)

# -------------------------------
# 4. Create Delivery Date (Derived)
# -------------------------------

ship_mode_days = {
    "Same Day": 0,
    "First Class": 1,
    "Second Class": 3,
    "Standard Class": 5
}

# Handle unknown ship modes safely by defaulting to 5 days
df["Transit_Days"] = df["Ship Mode"].map(ship_mode_days).fillna(5).astype(int)
df["Delivery Date"] = df["Ship Date"] + pd.to_timedelta(df["Transit_Days"], unit="D")

# -------------------------------
# 5. Assign Warehouses by Region (Derived)
# -------------------------------

warehouse_map = {
    "West": "Los Angeles DC",
    "East": "New York DC",
    "South": "Atlanta DC",
    "Central": "Chicago DC"
}

df["Warehouse"] = df["Region"].map(warehouse_map).fillna("Unknown DC")

# -------------------------------
# 6. Assign Suppliers by Category (Derived)
# -------------------------------

supplier_map = {
    "Furniture": "Supplier_FUR",
    "Technology": "Supplier_TEC",
    "Office Supplies": "Supplier_OFF"
}

df["Supplier"] = df["Category"].map(supplier_map).fillna("Supplier_OTHER")

# -------------------------------
# 7. Create Unit Price (Derived)
# -------------------------------

# Avoid division by zero
df["Quantity"] = pd.to_numeric(df["Quantity"], errors="coerce")
df["Sales"] = pd.to_numeric(df["Sales"], errors="coerce")

df = df.dropna(subset=["Quantity", "Sales"])
df = df[df["Quantity"] > 0]

df["Unit Price"] = df["Sales"] / df["Quantity"]

# -------------------------------
# 8. Simulate Starting Inventory (Derived)
# -------------------------------

np.random.seed(42)
starting_inventory = {
    product: np.random.randint(50, 200)
    for product in df["Product ID"].unique()
}
df["Starting Inventory"] = df["Product ID"].map(starting_inventory)

# -------------------------------
# 9. Create Inventory Over Time + Stockout Flag
# -------------------------------

df = df.sort_values(by=["Product ID", "Order Date"]).reset_index(drop=True)

df["Inventory_Level"] = 0
df["Stockout"] = 0

inventory_tracker = {}

for i, row in df.iterrows():
    product = row["Product ID"]
    qty = int(row["Quantity"])

    if product not in inventory_tracker:
        inventory_tracker[product] = int(row["Starting Inventory"])

    inventory_tracker[product] -= qty

    if inventory_tracker[product] <= 0:
        df.at[i, "Stockout"] = 1
        inventory_tracker[product] = 0

    df.at[i, "Inventory_Level"] = inventory_tracker[product]

# -------------------------------
# 10. Save Enriched Dataset
# -------------------------------

print("\n✅ Preview of enriched data:")
print(df.head(5))

df["Order_to_Ship_Days"] = (df["Ship Date"] - df["Order Date"]).dt.days

print("\nOrder→Ship days summary:")
print(df["Order_to_Ship_Days"].describe())

print("\nTop 10 largest Order→Ship gaps:")
print(df[["Order Date","Ship Date","Ship Mode","Order_to_Ship_Days"]].sort_values("Order_to_Ship_Days", ascending=False).head(10))

df.to_csv(OUTPUT_FILE, index=False)

print("\n🚀 SupplyChain360 enrichment complete.")
print(f"✅ Saved to: {OUTPUT_FILE}")