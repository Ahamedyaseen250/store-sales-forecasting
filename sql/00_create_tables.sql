-- =====================================================
-- Phase 1: Create database and tables for Favorita data
-- Run this in MySQL Workbench (File > Open SQL Script, then the lightning button)
-- =====================================================

CREATE DATABASE IF NOT EXISTS store_sales;
USE store_sales;

-- Daily sales per store and product family (3,000,888 rows)
DROP TABLE IF EXISTS train;
CREATE TABLE train (
    id           INT PRIMARY KEY,
    date         DATE        NOT NULL,
    store_nbr    INT         NOT NULL,
    family       VARCHAR(40) NOT NULL,
    sales        DOUBLE      NOT NULL,
    onpromotion  INT         NOT NULL
);

-- 16 days to forecast (28,512 rows)
DROP TABLE IF EXISTS test;
CREATE TABLE test (
    id           INT PRIMARY KEY,
    date         DATE        NOT NULL,
    store_nbr    INT         NOT NULL,
    family       VARCHAR(40) NOT NULL,
    onpromotion  INT         NOT NULL
);

-- Store details (54 rows)
DROP TABLE IF EXISTS stores;
CREATE TABLE stores (
    store_nbr  INT PRIMARY KEY,
    city       VARCHAR(40),
    state      VARCHAR(60),
    `type`     CHAR(1),
    cluster    INT
);

-- Daily oil price (1,218 rows, 43 missing values kept as NULL)
DROP TABLE IF EXISTS oil;
CREATE TABLE oil (
    date        DATE PRIMARY KEY,
    dcoilwtico  DOUBLE NULL
);

-- Holidays and events (350 rows)
DROP TABLE IF EXISTS holidays_events;
CREATE TABLE holidays_events (
    hid          INT AUTO_INCREMENT PRIMARY KEY,
    date         DATE        NOT NULL,
    `type`       VARCHAR(20),
    locale       VARCHAR(20),
    locale_name  VARCHAR(60),
    description  VARCHAR(120),
    transferred  BOOLEAN
);

-- Daily number of transactions per store
DROP TABLE IF EXISTS transactions;
CREATE TABLE transactions (
    date          DATE NOT NULL,
    store_nbr     INT  NOT NULL,
    transactions  INT,
    PRIMARY KEY (date, store_nbr)
);
