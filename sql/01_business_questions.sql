-- =====================================================
-- Phase 1: 10 business questions on Favorita store sales
-- Run ONE query at a time: click inside the query, then press Ctrl + Enter.
-- After each result, write a one-line insight in the "Insight:" line.
-- =====================================================

USE store_sales;

-- Speeds up the date-based queries below (run once, takes ~20 seconds).
CREATE INDEX idx_train_date ON train(date);


-- -----------------------------------------------------
-- Q1. Data overview: how big is the business and how much of the data is zero?
-- -----------------------------------------------------
SELECT
    MIN(date)                        AS first_date,
    MAX(date)                        AS last_date,
    COUNT(*)                         AS total_rows,
    COUNT(DISTINCT store_nbr)        AS stores,
    COUNT(DISTINCT family)           AS product_families,
    ROUND(SUM(sales))                AS total_sales,
    ROUND(100 * AVG(sales = 0), 1)   AS pct_rows_zero_sales
FROM train;
-- Insight: 4.6 years (Jan 2013 - Aug 2017), 54 stores x 33 families, 1.07 billion units sold.
--          31.3% of rows have zero sales, so zero-sales handling is critical before modeling.

-- -----------------------------------------------------
-- Q2. Is the business growing year over year?
-- 2017 only has data until 15 Aug, so compare AVERAGE DAILY sales, not yearly totals.
-- (Days with zero total sales = stores closed, e.g. 1 January, are left out.)
-- -----------------------------------------------------
WITH daily AS (
    SELECT date, SUM(sales) AS total
    FROM train
    GROUP BY date
    HAVING SUM(sales) > 0
),
yearly AS (
    SELECT YEAR(date)        AS yr,
           COUNT(*)          AS open_days,
           SUM(total)        AS total_sales,
           AVG(total)        AS avg_daily_sales
    FROM daily
    GROUP BY YEAR(date)
)
SELECT
    yr,
    open_days,
    ROUND(total_sales)       AS total_sales,
    ROUND(avg_daily_sales)   AS avg_daily_sales,
    ROUND(100 * (avg_daily_sales - LAG(avg_daily_sales) OVER (ORDER BY yr))
              / LAG(avg_daily_sales) OVER (ORDER BY yr), 1) AS yoy_growth_pct
FROM yearly
ORDER BY yr;
-- Insight: Avg daily sales grew every year, 2.2x from 2013 (385,767) to 2017 (855,582).
--          Growth is slowing (49% -> 15% -> 19.5% -> 8.2%). 2017 total looks lower only
--          because it has 227 days, so compare daily averages, not yearly totals.

-- -----------------------------------------------------
-- Q3. Which product families bring the most sales? (Top 10 + share of total)
-- -----------------------------------------------------
SELECT
    family,
    ROUND(SUM(sales))                                          AS total_sales,
    ROUND(100 * SUM(sales) / (SELECT SUM(sales) FROM train), 2) AS pct_of_total
FROM train
GROUP BY family
ORDER BY total_sales DESC
LIMIT 10;
-- Insight: Sales are highly concentrated: top 3 families (Grocery I, Beverages, Produce)
--          = 63.6% and top 10 = 93% of all units. Perishables (produce, dairy, bakery,
--          poultry, meats, deli) = ~29.5%, where forecast errors cause the most waste.

-- -----------------------------------------------------
-- Q4. Which are the top 10 stores, and where are they?
-- -----------------------------------------------------
SELECT
    t.store_nbr,
    s.city,
    s.state,
    s.`type`          AS store_type,
    ROUND(SUM(t.sales)) AS total_sales
FROM train t
JOIN stores s ON s.store_nbr = t.store_nbr
GROUP BY t.store_nbr, s.city, s.state, s.`type`
ORDER BY total_sales DESC
LIMIT 10;
-- Insight: 8 of the top 10 stores are in Quito; Quito has 18 of 54 stores (33%) but
--          51.9% of all units sold. 8 of the 9 Type A stores are in the top 10.
--          The #1 store (44) sells 2.2x the #10 store (50).

-- -----------------------------------------------------
-- Q5. Which store type (A-E) sells the most per store per day?
-- -----------------------------------------------------
WITH store_daily AS (
    SELECT store_nbr, date, SUM(sales) AS day_sales
    FROM train
    GROUP BY store_nbr, date
    HAVING SUM(sales) > 0          -- leave out days the store was closed
)
SELECT
    s.`type`                        AS store_type,
    COUNT(DISTINCT sd.store_nbr)    AS stores,
    ROUND(AVG(sd.day_sales))        AS avg_daily_sales_per_store
FROM store_daily sd
JOIN stores s ON s.store_nbr = sd.store_nbr
GROUP BY s.`type`
ORDER BY avg_daily_sales_per_store DESC;
-- Insight: A Type A store sells 26,055 units/day, 2.1x Type B and 3.8x Type C.
--          Type D has the most stores (18) but mid-level sales. Store type is a
--          strong driver and should be a model feature.

-- -----------------------------------------------------
-- Q6. Do promotions go with higher sales? (by family)
-- Promotion data starts on 2014-04-01, so earlier rows are left out.
-- Note: this shows association, not proof that promotions CAUSE the extra sales.
-- -----------------------------------------------------
SELECT
    family,
    ROUND(AVG(CASE WHEN onpromotion > 0 THEN sales END), 1) AS avg_sales_on_promo,
    ROUND(AVG(CASE WHEN onpromotion = 0 THEN sales END), 1) AS avg_sales_no_promo,
    ROUND(AVG(CASE WHEN onpromotion > 0 THEN sales END)
        / NULLIF(AVG(CASE WHEN onpromotion = 0 THEN sales END), 0), 2) AS promo_lift_x
FROM train
WHERE date >= '2014-04-01'
GROUP BY family
HAVING avg_sales_on_promo IS NOT NULL
ORDER BY promo_lift_x DESC;
-- Insight: Main families sell ~2x on promotion days (Beverages 2.57x, Grocery I 2.21x,
--          Produce 2.12x). School supplies' 32.8x is misleading: its promos fall in
--          back-to-school months (Apr-May, Aug-Sep), when sales peak anyway.
--          This is association, not proof that promotions cause the lift.

-- -----------------------------------------------------
-- Q7. Which day of the week sells the most?
-- -----------------------------------------------------
WITH daily AS (
    SELECT date, SUM(sales) AS total
    FROM train
    GROUP BY date
    HAVING SUM(sales) > 0
)
SELECT
    DAYNAME(date)        AS weekday,
    ROUND(AVG(total))    AS avg_daily_sales
FROM daily
GROUP BY DAYNAME(date), DAYOFWEEK(date)
ORDER BY DAYOFWEEK(date);
-- Insight: Weekends sell ~39% more than weekdays (avg 798.7k vs 573.1k units/day).
--          Sunday is the peak (825,218) and Thursday the lowest (505,269), a 1.63x gap.
--          Restock before the weekend; day of week is a key model feature.

-- -----------------------------------------------------
-- Q8. Do national holidays sell more than normal days?
-- Transferred holidays were NOT celebrated on that date, and "Work Day" is a normal
-- working day, so both are left out of the holiday list.
-- -----------------------------------------------------
WITH daily AS (
    SELECT date, SUM(sales) AS total
    FROM train
    GROUP BY date
    HAVING SUM(sales) > 0
),
national_holidays AS (
    SELECT DISTINCT date
    FROM holidays_events
    WHERE locale = 'National'
      AND transferred = FALSE
      AND `type` <> 'Work Day'
)
SELECT
    CASE WHEN h.date IS NULL THEN 'Normal day' ELSE 'National holiday' END AS day_type,
    COUNT(*)              AS days,
    ROUND(AVG(d.total))   AS avg_daily_sales
FROM daily d
LEFT JOIN national_holidays h ON h.date = d.date
GROUP BY day_type;
-- Insight: National holidays sell 19.5% more than normal days (750,472 vs 628,032).
--          25 of the 131 holiday days fall in December; excluding December the gap is
--          13.6%, so part of the lift is Christmas season. Holidays must be a model feature.

-- -----------------------------------------------------
-- Q9. Do sales go up around payday? (Public sector wages: 15th and last day of month)
-- -----------------------------------------------------
WITH daily AS (
    SELECT date, SUM(sales) AS total
    FROM train
    GROUP BY date
    HAVING SUM(sales) > 0
)
SELECT
    CASE
        WHEN DAY(date) = 15 OR date = LAST_DAY(date) THEN '1. Payday'
        WHEN DAY(date) IN (16, 1)                    THEN '2. Day after payday'
        ELSE                                              '3. Other days'
    END                   AS day_group,
    COUNT(*)              AS days,
    ROUND(AVG(total))     AS avg_daily_sales
FROM daily
GROUP BY day_group
ORDER BY day_group;
-- Insight: Payday itself adds only +1.9%, but the day after payday sells +7.1% more
--          (678,861 vs 633,782). A small effect compared with weekends (+39%) and
--          holidays (+13.6%), but still useful as a model feature.

-- -----------------------------------------------------
-- Q10. How do oil prices and sales move together? (Ecuador's economy depends on oil)
-- Part A: month by month.  Part B: one correlation number (-1 to +1).
-- -----------------------------------------------------
-- Part A
WITH daily AS (
    SELECT date, SUM(sales) AS total
    FROM train
    GROUP BY date
    HAVING SUM(sales) > 0
),
monthly_sales AS (
    SELECT DATE_FORMAT(date, '%Y-%m') AS ym, AVG(total) AS avg_daily_sales
    FROM daily
    GROUP BY ym
),
monthly_oil AS (
    SELECT DATE_FORMAT(date, '%Y-%m') AS ym, AVG(dcoilwtico) AS avg_oil_price
    FROM oil
    GROUP BY ym
)
SELECT ms.ym, ROUND(mo.avg_oil_price, 2) AS avg_oil_price, ROUND(ms.avg_daily_sales) AS avg_daily_sales
FROM monthly_sales ms
JOIN monthly_oil mo ON mo.ym = ms.ym
ORDER BY ms.ym;

-- Part B
WITH daily AS (
    SELECT date, SUM(sales) AS total
    FROM train
    GROUP BY date
    HAVING SUM(sales) > 0
),
monthly AS (
    SELECT DATE_FORMAT(d.date, '%Y-%m') AS ym,
           AVG(d.total)                 AS y_sales,
           AVG(o.dcoilwtico)            AS x_oil
    FROM daily d
    JOIN oil o ON o.date = d.date
    GROUP BY ym
)
SELECT ROUND((AVG(x_oil * y_sales) - AVG(x_oil) * AVG(y_sales))
             / (STDDEV_POP(x_oil) * STDDEV_POP(y_sales)), 3) AS oil_sales_correlation
FROM monthly;
-- Insight: Oil and sales have a strong negative correlation (-0.774): oil fell from
--          $97.9 (2013) to $30.3 (Feb 2016) while sales kept growing. This is likely
--          spurious, because both follow a time trend. Check detrended changes in Phase 2.