"""
Phase 1: Load the 6 Favorita CSV files from data/raw into MySQL.

Before running:
  1. Run sql/00_create_tables.sql in MySQL Workbench.
  2. Create a .env file in the project folder (copy .env.example) and put your MySQL password in it.

Run from the project folder:
  python sql/load_to_mysql.py
"""

import os
import time
from pathlib import Path
from urllib.parse import quote_plus

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text

PROJECT_DIR = Path(__file__).resolve().parent.parent
RAW_DIR = PROJECT_DIR / "data" / "raw"

load_dotenv(PROJECT_DIR / ".env")
user = os.getenv("MYSQL_USER", "root")
password = os.getenv("MYSQL_PASSWORD")
host = os.getenv("MYSQL_HOST", "localhost")
port = os.getenv("MYSQL_PORT", "3306")
db = os.getenv("MYSQL_DB", "store_sales")

if not password:
    raise SystemExit("MYSQL_PASSWORD is missing. Put it in the .env file in the project folder.")

engine = create_engine(
    f"mysql+pymysql://{user}:{quote_plus(password)}@{host}:{port}/{db}"
)

# file name -> (table name, columns parsed as dates)
FILES = {
    "stores.csv": ("stores", []),
    "oil.csv": ("oil", ["date"]),
    "holidays_events.csv": ("holidays_events", ["date"]),
    "transactions.csv": ("transactions", ["date"]),
    "test.csv": ("test", ["date"]),
    "train.csv": ("train", ["date"]),
}


def load_file(file_name, table, date_cols):
    path = RAW_DIR / file_name
    if not path.exists():
        print(f"  SKIPPED: {path} not found")
        return

    start = time.time()
    df = pd.read_csv(path, parse_dates=date_cols)
    if table == "holidays_events":
        df["transferred"] = df["transferred"].astype(bool)

    with engine.begin() as conn:
        conn.execute(text(f"DELETE FROM `{table}`"))  # makes the script safe to re-run

    df.to_sql(table, engine, if_exists="append", index=False,
              chunksize=5_000, method="multi")

    with engine.connect() as conn:
        count = conn.execute(text(f"SELECT COUNT(*) FROM `{table}`")).scalar()

    status = "OK" if count == len(df) else "MISMATCH"
    print(f"  {table:<16} csv rows = {len(df):>9,}  mysql rows = {count:>9,}  "
          f"{status}  ({time.time() - start:.0f}s)")


if __name__ == "__main__":
    print(f"Loading from {RAW_DIR} into MySQL database '{db}'")
    print("train.csv is 3 million rows, so that one takes a few minutes.\n")
    for file_name, (table, date_cols) in FILES.items():
        load_file(file_name, table, date_cols)
    print("\nDone.")
