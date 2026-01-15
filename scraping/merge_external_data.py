import pandas as pd
import os
from pathlib import Path

ENRICHED = Path("../data/processed/supplychain_enriched.csv")
HOLIDAYS = Path("../data/external/holidays_us.csv")
FUEL = Path("../data/external/fuel_us_weekly.csv")
OUT = Path("../data/processed/supplychain_final.csv")

os.makedirs(OUT.parent, exist_ok=True)

# Load main dataset
df = pd.read_csv(
    ENRICHED,
    parse_dates=["Order Date", "Ship Date", "Delivery Date"],
    low_memory=False
)

# Load scraped holidays + fuel
hol = pd.read_csv(HOLIDAYS, parse_dates=["holiday_date"])
fuel = pd.read_csv(FUEL, parse_dates=["week_date"])

# ---------------------------
# 1) Holiday Flags
# ---------------------------
holiday_dates = set(hol["holiday_date"].dt.date)

df["Order_On_Holiday"] = df["Order Date"].dt.date.isin(holiday_dates).astype(int)
df["Ship_On_Holiday"] = df["Ship Date"].dt.date.isin(holiday_dates).astype(int)

# (Optional) Also flag if order is within +/- 1 day of a holiday (holiday rush effect)
df["Order_Near_Holiday"] = (
    df["Order Date"].dt.date.isin(hol["holiday_date"].dt.date) |
    (df["Order Date"] - pd.Timedelta(days=1)).dt.date.isin(holiday_dates) |
    (df["Order Date"] + pd.Timedelta(days=1)).dt.date.isin(holiday_dates)
).astype(int)

# ---------------------------
# 2) Fuel Merge (asof merge)
# ---------------------------
fuel = fuel.sort_values("week_date")
df = df.sort_values("Ship Date")

df = pd.merge_asof(
    df,
    fuel[["week_date", "price_usd_per_gallon"]],
    left_on="Ship Date",
    right_on="week_date",
    direction="backward"
)

df = df.rename(columns={"price_usd_per_gallon": "Fuel_Price_USD_per_Gallon"})
df = df.drop(columns=["week_date"])

# ---------------------------
# 3) Final sanity checks
# ---------------------------
print("✅ Rows in final:", len(df))
print("✅ Missing fuel values:", df["Fuel_Price_USD_per_Gallon"].isna().sum())

# Save final dataset
df.to_csv(OUT, index=False)

print("\n✅ Final dataset saved to:", OUT.resolve())
print(df[["Order Date", "Ship Date", "Fuel_Price_USD_per_Gallon", "Order_On_Holiday", "Ship_On_Holiday"]].head(10))