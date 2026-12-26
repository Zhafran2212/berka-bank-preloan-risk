-- 1. Baseline portfolio summary (correlation framing: n = 76 bad loans)
SELECT
    COUNT(*) AS total_loans,
    SUM(is_bad_loan) AS bad_loans,
    COUNT(*) - SUM(is_bad_loan) AS good_loans,
    ROUND(100.0 * SUM(is_bad_loan) / COUNT(*), 2) AS baseline_bad_loan_rate_pct
FROM vw_preloan_account_profile;

-- 2. Negative balance history & pre-loan credit card correlation
SELECT
    had_neg_balance_preloan,
    has_preloan_card,
    COUNT(*) AS total_loans,
    SUM(is_bad_loan) AS bad_loans,
    ROUND(100.0 * SUM(is_bad_loan) / COUNT(*), 2) AS bad_loan_rate_pct
FROM vw_preloan_account_profile
GROUP BY had_neg_balance_preloan, has_preloan_card
ORDER BY bad_loan_rate_pct DESC, total_loans DESC;

-- 3. Pre-loan average balance quartiles (CTE + Window Functions)
WITH balance_quartiles AS (
    SELECT
        loan_id,
        is_bad_loan,
        preloan_avg_balance,
        NTILE(4) OVER (ORDER BY preloan_avg_balance) AS balance_quartile
    FROM vw_preloan_account_profile
)
SELECT
    balance_quartile,
    ROUND(MIN(preloan_avg_balance), 2) AS min_avg_balance_czk,
    ROUND(MAX(preloan_avg_balance), 2) AS max_avg_balance_czk,
    COUNT(*) AS total_loans,
    SUM(is_bad_loan) AS bad_loans,
    ROUND(100.0 * SUM(is_bad_loan) / COUNT(*), 2) AS bad_loan_rate_pct,
    ROUND(100.0 * SUM(is_bad_loan) / SUM(SUM(is_bad_loan)) OVER (), 2) AS share_of_all_bad_loans_pct
FROM balance_quartiles
GROUP BY balance_quartile
ORDER BY balance_quartile;

-- 4. Account structure: statement frequency & joint users (disponent)
SELECT
    statement_frequency,
    CASE WHEN has_disponent = 1 THEN 'Joint Account (Has Disponent)' ELSE 'Single Owner' END AS account_ownership,
    COUNT(*) AS total_loans,
    SUM(is_bad_loan) AS bad_loans,
    ROUND(100.0 * SUM(is_bad_loan) / COUNT(*), 2) AS bad_loan_rate_pct
FROM vw_preloan_account_profile
GROUP BY statement_frequency, has_disponent
ORDER BY bad_loan_rate_pct DESC, total_loans DESC;

-- 5. Regional correlation ranking (minimum 30 loans per region)
WITH region_stats AS (
    SELECT
        region,
        COUNT(*) AS total_loans,
        SUM(is_bad_loan) AS bad_loans,
        ROUND(100.0 * SUM(is_bad_loan) / COUNT(*), 2) AS bad_loan_rate_pct,
        ROUND(AVG(district_avg_salary), 0) AS avg_district_salary_czk
    FROM vw_preloan_account_profile
    GROUP BY region
    HAVING COUNT(*) >= 30
)
SELECT
    RANK() OVER (ORDER BY bad_loan_rate_pct DESC) AS risk_rank,
    region,
    total_loans,
    bad_loans,
    bad_loan_rate_pct,
    avg_district_salary_czk
FROM region_stats
ORDER BY risk_rank;
