# Retail Store Sales Demand Forecasting & Analytics System

> Work in progress. Sections fill in as each phase is completed.

## Problem
Retailers lose money two ways: overstock (waste, blocked cash) and stockouts (lost sales).
This project forecasts daily sales for 1,782 store–product series of an Ecuadorian grocery chain
(Corporación Favorita), and applies the same pipeline to recent US retail data (1992–2026)
to forecast 2027 category-level sales.

## Data
| Dataset | Level | Period | Source |
|---|---|---|---|
| Corporación Favorita store sales | Daily, 54 stores × 33 product families (3,000,888 rows) | 2013-01-01 to 2017-08-15 | [Kaggle: Store Sales – Time Series Forecasting](https://www.kaggle.com/competitions/store-sales-time-series-forecasting) |
| US Advance Retail Sales (5 categories) | Monthly, millions of USD | 1992-01 to 2026-08 | [FRED / US Census Bureau](https://fred.stlouisfed.org/) |

Data files are not stored in this repo. Download them from the links above into `data/raw/`.

## Project Structure
```
data/raw/         raw downloads (not on GitHub)
data/processed/   cleaned files (not on GitHub)
sql/              MySQL table setup + business questions
notebooks/        EDA, baseline, model
dashboard/        Power BI file + screenshots
app/              Streamlit app
```

## Progress
- [x] Phase 0: Setup
- [ ] Phase 1: SQL business questions
- [ ] Phase 2: Cleaning + EDA
- [ ] Phase 3: Baseline
- [ ] Phase 4: Forecasting model
- [ ] Phase 4B: US retail 2027 forecast
- [ ] Phase 5: Power BI dashboard
- [ ] Phase 6: Streamlit app

## Tools
MySQL · Python (Pandas, LightGBM, SHAP, statsmodels) · Power BI (DAX) · Streamlit · GenAI

## Results
Coming after Phase 4.
