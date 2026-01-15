import os
from pathlib import Path
import requests
import pandas as pd
from io import StringIO

OUT_FILE = Path("../data/external/fuel_us_weekly.csv")
os.makedirs(OUT_FILE.parent, exist_ok=True)

FRED_CSV_URL = "https://fred.stlouisfed.org/graph/fredgraph.csv?id=GASREGW"

headers = {
    "User-Agent": "Mozilla/5.0",
    "Accept-Language": "en-US,en;q=0.9",
}

resp = requests.get(FRED_CSV_URL, headers=headers, timeout=30)
resp.raise_for_status()

df_raw = pd.read_csv(StringIO(resp.text))

print("✅ Raw columns from FRED:", df_raw.columns.tolist())
print(df_raw.head(3))

# Identify date and value columns robustly
cols = df_raw.columns.tolist()
if len(cols) < 2:
    raise RuntimeError("FRED CSV did not return expected 2 columns.")

date_col = None
for c in cols:
    if str(c).strip().upper() == "DATE":
        date_col = c
        break
if date_col is None:
    date_col = cols[0]  # fallback

value_col = [c for c in cols if c != date_col][0]

df = df_raw.rename(columns={date_col: "week_date", value_col: "price_usd_per_gallon"}).copy()

df["week_date"] = pd.to_datetime(df["week_date"], errors="coerce")
df["price_usd_per_gallon"] = pd.to_numeric(df["price_usd_per_gallon"], errors="coerce")

df = df.dropna(subset=["week_date", "price_usd_per_gallon"]).sort_values("week_date")

df["region"] = "US Average"
df["fuel_type"] = "Gasoline – Regular"

df = df[(df["week_date"].dt.year >= 2013) & (df["week_date"].dt.year <= 2018)]

df.to_csv(OUT_FILE, index=False)

print("\n✅ Fuel prices saved to:", OUT_FILE.resolve())
print(df.head(10))
print("Rows:", len(df))