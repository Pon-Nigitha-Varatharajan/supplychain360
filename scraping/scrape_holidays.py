import os
from pathlib import Path
import time
import pandas as pd
from bs4 import BeautifulSoup

from selenium import webdriver
from selenium.webdriver.chrome.options import Options
from selenium.webdriver.chrome.service import Service
from webdriver_manager.chrome import ChromeDriverManager

OUT_FILE = Path("../data/external/holidays_us.csv")
os.makedirs(OUT_FILE.parent, exist_ok=True)

def get_driver():
    chrome_options = Options()
    chrome_options.add_argument("--lang=en-US")
    chrome_options.add_argument("--headless=new")
    chrome_options.add_argument("--window-size=1920,1080")

    service = Service(ChromeDriverManager().install())
    driver = webdriver.Chrome(service=service, options=chrome_options)
    return driver

def scrape_year(driver, year):
    url = f"https://www.timeanddate.com/holidays/us/{year}"
    driver.get(url)
    time.sleep(3)

    soup = BeautifulSoup(driver.page_source, "lxml")
    table = soup.find("table", {"id": "holidays-table"})
    if not table:
        raise RuntimeError(f"No holidays table found for {year}")

    rows = table.find("tbody").find_all("tr")

    data = []

    for r in rows:
        th = r.find("th")
        tds = r.find_all("td")

        if not th or len(tds) < 2:
            continue

        date_text = th.text.strip()            # e.g. "1 Jan"
        holiday_name = tds[1].text.strip()     # e.g. "New Year's Day"
        holiday_type = tds[2].text.strip() if len(tds) >= 3 else None

        try:
            holiday_date = pd.to_datetime(f"{date_text} {year}", format="%d %b %Y")
        except:
            continue

        data.append({
            "holiday_date": holiday_date,
            "holiday_name": holiday_name,
            "holiday_type": holiday_type,
            "country": "United States",
            "source_year": year
        })

    return pd.DataFrame(data)

driver = get_driver()

dfs = []
for year in [2014, 2015, 2016, 2017]:
    print("Scraping", year)
    dfy = scrape_year(driver, year)
    print("Rows:", len(dfy))
    dfs.append(dfy)

driver.quit()

df = pd.concat(dfs, ignore_index=True)
df = df.drop_duplicates(subset=["holiday_date", "holiday_name"])
df = df.sort_values("holiday_date")

df.to_csv(OUT_FILE, index=False)

print("\n✅ Holidays saved to", OUT_FILE.resolve())
print(df.head(10))
print("Total rows:", len(df))