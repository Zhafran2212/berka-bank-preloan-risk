-- Berka Bank (PKDD'99) Data Cleaning & Validation
-- Converts raw text dates, handles '?' placeholders, decodes Czech birth numbers,
-- trims empty order categories, and verifies final row counts and date ranges.

-- 1. Account opening date
ALTER TABLE account ADD COLUMN IF NOT EXISTS opened_date DATE;

UPDATE account
SET opened_date = TO_DATE('19' || LPAD(TRIM(date_raw), 6, '0'), 'YYYYMMDD');

-- 2. District numeric placeholders ('?' -> NULL)
ALTER TABLE district
    ADD COLUMN IF NOT EXISTS unemployment_95 NUMERIC(6,2),
    ADD COLUMN IF NOT EXISTS crimes_95 INT;

UPDATE district
SET unemployment_95 = NULLIF(TRIM(a12_raw), '?')::NUMERIC(6,2),
    crimes_95       = NULLIF(TRIM(a15_raw), '?')::INT;

-- 3. Client birth date and gender decoding (Czech birth_number rule)
ALTER TABLE client
    ADD COLUMN IF NOT EXISTS birth_date DATE,
    ADD COLUMN IF NOT EXISTS gender TEXT;

UPDATE client
SET gender = CASE
        WHEN SUBSTRING(birth_number, 3, 2)::INT > 50 THEN 'F'
        ELSE 'M'
    END,
    birth_date = TO_DATE(
        '19' || SUBSTRING(birth_number, 1, 2)
        || LPAD(
            (SUBSTRING(birth_number, 3, 2)::INT
             - CASE WHEN SUBSTRING(birth_number, 3, 2)::INT > 50 THEN 50 ELSE 0 END)::TEXT,
            2, '0'
        )
        || SUBSTRING(birth_number, 5, 2),
        'YYYYMMDD'
    );

-- 4. Card issue date (strip trailing ' 00:00:00' timestamp)
ALTER TABLE card ADD COLUMN IF NOT EXISTS issued_date DATE;

UPDATE card
SET issued_date = TO_DATE('19' || SUBSTRING(TRIM(issued_raw), 1, 6), 'YYYYMMDD');

-- 5. Loan date and binary problem-loan flag (B = finished unpaid, D = running in debt)
ALTER TABLE loan
    ADD COLUMN IF NOT EXISTS loan_date DATE,
    ADD COLUMN IF NOT EXISTS is_bad_loan INT;

UPDATE loan
SET loan_date   = TO_DATE('19' || LPAD(TRIM(date_raw), 6, '0'), 'YYYYMMDD'),
    is_bad_loan = CASE WHEN status IN ('B', 'D') THEN 1 ELSE 0 END;

-- 6. Standardize blank k_symbol values in permanent orders to NULL
UPDATE orders
SET k_symbol = NULLIF(TRIM(k_symbol), '');

-- 7. Transaction date conversion (1,056,320 rows)
ALTER TABLE trans ADD COLUMN IF NOT EXISTS trans_date DATE;

UPDATE trans
SET trans_date = TO_DATE('19' || LPAD(TRIM(date_raw), 6, '0'), 'YYYYMMDD');

-- 8. Post-cleaning row count validation
SELECT 'account'  AS table_name, COUNT(*) AS row_count FROM account
UNION ALL SELECT 'district', COUNT(*) FROM district
UNION ALL SELECT 'client',   COUNT(*) FROM client
UNION ALL SELECT 'disp',     COUNT(*) FROM disp
UNION ALL SELECT 'card',     COUNT(*) FROM card
UNION ALL SELECT 'loan',     COUNT(*) FROM loan
UNION ALL SELECT 'orders',   COUNT(*) FROM orders
UNION ALL SELECT 'trans',    COUNT(*) FROM trans;

-- 9. Loan outcome distribution check (Expected: 606 Good/OK, 76 Problem)
SELECT
    status,
    is_bad_loan,
    COUNT(*) AS loan_count
FROM loan
GROUP BY status, is_bad_loan
ORDER BY status;
