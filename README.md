# Retail Store Sales Demand Forecasting & Analytics System

End-to-end retail analytics project: SQL business analysis, data cleaning and EDA in Python,
a LightGBM demand-forecasting model compared against a baseline, a 2027 forecast on recent
US retail data, and a 5-page Power BI dashboard.

## Problem
Retailers lose money two ways: overstock (waste, blocked cash) and stockouts (lost sales).
This project forecasts daily sales for 1,782 store–product series of an Ecuadorian grocery chain
(Corporación Favorita), and applies the same forecasting approach to recent US retail data
(up to Oct 2026) to forecast category-level sales for 2027.

## Data
| Dataset | Level | Period | Source |
|---|---|---|---|
| Corporación Favorita store sales | Daily, 54 stores × 33 product families (3,000,888 rows) | 2013-01-01 to 2017-08-15 | [Kaggle: Store Sales – Time Series Forecasting](https://www.kaggle.com/competitions/store-sales-time-series-forecasting) |
| US Advance Retail Sales, not seasonally adjusted (5 categories) | Monthly, millions of USD | 1992-01 to 2026-10 | [FRED / US Census Bureau](https://fred.stlouisfed.org/) |

Data files are not stored in this repo. Download them from the links above into `data/raw/`.

## Project Structure
```
data/raw/         raw downloads (not on GitHub)
data/processed/   cleaned files (not on GitHub)
sql/              MySQL table setup, loader, 10 business questions
notebooks/        01 EDA · 02 LightGBM model · 03 US retail 2027 · 04 Power BI export
dashboard/        Power BI file (.pbix), DAX measures, screenshots
```

## What I did
1. **SQL (MySQL 8):** loaded 6 tables (~3M rows) with Python, answered 10 business questions
   using CTEs, window functions (LAG), joins and CASE.
2. **Cleaning + EDA (Pandas):** found data traps before modelling:
   - Recording gaps: many product families were under-recorded until mid-2015, so the reliable period starts 2015-06-01.
   - Zero sales (31.3% of rows) split into real zeros, store-not-open-yet, never-sold and closed days.
   - Oil price looked strongly linked to sales (corr −0.79) but this was spurious: on monthly changes the correlation was only +0.05.
   - 2016 earthquake: sales up to +91% vs the same weekday.
3. **Forecasting model:** global LightGBM model on log sales, leakage-safe lag features (≥16 days),
   3 rolling 16-day backtests, explained with SHAP. Compared against a 4-week same-weekday average baseline.
4. **US retail 2027 forecast:** ETS model (damped trend + seasonality) on 5 US retail categories,
   15 backtests, 2027 forecast with an 80% range.
5. **Power BI dashboard:** star schema (2 fact tables + date, store, family dimensions), 29 DAX measures,
   5 pages: Executive Overview, Store Performance, Sales Drivers, Forecast vs Actual, 2027 Outlook.

## Results
| Model | Metric | Baseline | Model | Improvement |
|---|---|---|---|---|
| LightGBM (Favorita, 3 backtests) | RMSLE | 0.466 | 0.399 | 14.3% better |
| LightGBM (Favorita, 3 backtests) | WAPE | 14.9% | 13.4% | lower error |
| ETS (US retail, 15 backtests) | 12-month WAPE | 3.6% | 3.1% | 15% better, won 11 of 15 |

- US retail is forecast to grow about **3.1% from 2025 to 2027**.
- Weekends and holidays have higher daily sales than normal weekdays.
- Limitation: for Electronics & appliances the model did not beat the baseline, so its 2027 number is less reliable.

## Dashboard
Screenshots are in `dashboard/screenshots/`.

![Executive Overview](dashboard/screenshots/1_executive_overview.png)

## Tools
MySQL · Python (Pandas, LightGBM, SHAP, statsmodels) · Power BI (DAX, Power Query) · Git/GitHub

## How to run
1. Download the data into `data/raw/`.
2. Copy `.env.example` to `.env` and add your MySQL details.
3. `pip install -r requirements.txt`
4. Run `sql/00_create_tables.sql`, then `python sql/load_to_mysql.py`.
5. Run the notebooks in order (01 → 04), then open `dashboard/Store_Sales_Dashboard.pbix`.
