-- Berka Bank (PKDD'99) Relational Schema & Bulk Data Load
-- Engine: PostgreSQL 18
-- Note: Update the local file path before executing COPY commands.

-- 1. Create tables in foreign-key dependency order
CREATE TABLE IF NOT EXISTS district (
    a1 INT PRIMARY KEY,
    a2 TEXT,
    a3 TEXT,
    a4 INT,
    a5 INT,
    a6 INT,
    a7 INT,
    a8 INT,
    a9 INT,
    a10 NUMERIC(6,2),
    a11 INT,
    a12_raw TEXT,          -- Stored as TEXT due to '?' placeholder values
    a13 NUMERIC(6,2),
    a14 INT,
    a15_raw TEXT,          -- Stored as TEXT due to '?' placeholder values
    a16 INT
);

CREATE TABLE IF NOT EXISTS account (
    account_id INT PRIMARY KEY,
    district_id INT REFERENCES district(a1),
    frequency TEXT,
    date_raw TEXT          -- Raw YYMMDD format
);

CREATE TABLE IF NOT EXISTS client (
    client_id INT PRIMARY KEY,
    birth_number TEXT,     -- Czech YYMMDD format (+50 month offset for female clients)
    district_id INT REFERENCES district(a1)
);

CREATE TABLE IF NOT EXISTS disp (
    disp_id INT PRIMARY KEY,
    client_id INT REFERENCES client(client_id),
    account_id INT REFERENCES account(account_id),
    type TEXT
);

CREATE TABLE IF NOT EXISTS card (
    card_id INT PRIMARY KEY,
    disp_id INT REFERENCES disp(disp_id),
    type TEXT,
    issued_raw TEXT        -- Raw 'YYMMDD 00:00:00' format
);

CREATE TABLE IF NOT EXISTS loan (
    loan_id INT PRIMARY KEY,
    account_id INT REFERENCES account(account_id),
    date_raw TEXT,         -- Raw YYMMDD format
    amount NUMERIC(12,2),
    duration INT,
    payments NUMERIC(12,2),
    status TEXT
);

CREATE TABLE IF NOT EXISTS orders (
    order_id INT PRIMARY KEY,
    account_id INT REFERENCES account(account_id),
    bank_to TEXT,
    account_to TEXT,
    amount NUMERIC(12,2),
    k_symbol TEXT
);

CREATE TABLE IF NOT EXISTS trans (
    trans_id INT PRIMARY KEY,
    account_id INT REFERENCES account(account_id),
    date_raw TEXT,         -- Raw YYMMDD format
    type TEXT,
    operation TEXT,
    amount NUMERIC(12,2),
    balance NUMERIC(12,2),
    k_symbol TEXT,
    bank TEXT,
    account TEXT
);

-- 2. Bulk load raw semicolon-delimited CSV files
COPY district FROM 'path/to/berka_bank_data/district.csv' WITH (FORMAT csv, HEADER true, DELIMITER ';', QUOTE '"');
COPY account  FROM 'path/to/berka_bank_data/account.csv'  WITH (FORMAT csv, HEADER true, DELIMITER ';', QUOTE '"');
COPY client   FROM 'path/to/berka_bank_data/client.csv'   WITH (FORMAT csv, HEADER true, DELIMITER ';', QUOTE '"');
COPY disp     FROM 'path/to/berka_bank_data/disp.csv'     WITH (FORMAT csv, HEADER true, DELIMITER ';', QUOTE '"');
COPY card     FROM 'path/to/berka_bank_data/card.csv'     WITH (FORMAT csv, HEADER true, DELIMITER ';', QUOTE '"');
COPY loan     FROM 'path/to/berka_bank_data/loan.csv'     WITH (FORMAT csv, HEADER true, DELIMITER ';', QUOTE '"');
COPY orders   FROM 'path/to/berka_bank_data/order.csv'    WITH (FORMAT csv, HEADER true, DELIMITER ';', QUOTE '"');
COPY trans    FROM 'path/to/berka_bank_data/trans.csv'    WITH (FORMAT csv, HEADER true, DELIMITER ';', QUOTE '"');
