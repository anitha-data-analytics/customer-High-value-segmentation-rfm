-- ============================================================
-- Customer Value Segmentation using RFM (Lending / NBFC)
-- Step 1: Create the 6 tables (star schema)
-- Database: PostgreSQL
-- ============================================================

-- Drop in reverse order of dependency (safe to re-run)
DROP TABLE IF EXISTS repayments;
DROP TABLE IF EXISTS loans;
DROP TABLE IF EXISTS campaign;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS product;
DROP TABLE IF EXISTS date_table;

-- Calendar table
CREATE TABLE date_table (
    date_id     DATE PRIMARY KEY,
    month       INT,
    month_name  VARCHAR(15),
    quarter     INT,
    year        INT
);

-- Loan products
CREATE TABLE product (
    product_id      INT PRIMARY KEY,
    product_name    VARCHAR(50),
    product_type    VARCHAR(30),
    interest_range  VARCHAR(20)
);

-- Customers
CREATE TABLE customers (
    customer_id        INT PRIMARY KEY,
    customer_name      VARCHAR(100),
    age                INT,
    phone_number       VARCHAR(15),
    address            VARCHAR(200),
    city               VARCHAR(50),
    income             NUMERIC(12,2),
    registration_date  DATE
);

-- Marketing campaigns (offers and channels for each segment)
CREATE TABLE campaign (
    campaign_id     INT PRIMARY KEY,
    campaign_name   VARCHAR(100),
    offer           VARCHAR(50),
    channel         VARCHAR(30),
    target_segment  VARCHAR(30)
);

-- Loans (fact table)
CREATE TABLE loans (
    loan_id            INT PRIMARY KEY,
    customer_id        INT REFERENCES customers(customer_id),
    product_id         INT REFERENCES product(product_id),
    disbursement_date  DATE REFERENCES date_table(date_id),
    loan_amount        NUMERIC(12,2),
    interest_rate      NUMERIC(5,2),
    tenure_months      INT,
    emi_amount         NUMERIC(12,2),
    loan_status        VARCHAR(20)      -- Active, Closed, Defaulted
);

-- Repayments / EMI payments (fact table)
CREATE TABLE repayments (
    payment_id      INT PRIMARY KEY,
    loan_id         INT REFERENCES loans(loan_id),
    customer_id     INT REFERENCES customers(customer_id),
    due_date        DATE,
    payment_date    DATE REFERENCES date_table(date_id),   -- NULL if the EMI was missed
    amount_paid     NUMERIC(12,2),
    overdue_days    INT,
    payment_status  VARCHAR(20)         -- On Time, Late, Partial, Missed
);
