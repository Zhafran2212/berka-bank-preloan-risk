-- 1. Build a leakage-free pre-loan account profile view (one row per loan)
CREATE OR REPLACE VIEW vw_preloan_account_profile AS
WITH owner_info AS (
    SELECT
        d.account_id,
        c.client_id,
        c.gender,
        c.birth_date,
        d.disp_id
    FROM disp d
    INNER JOIN client c
        ON c.client_id = d.client_id
    WHERE d.type = 'OWNER'
),
account_users AS (
    SELECT
        account_id,
        COUNT(*) AS total_account_users,
        MAX(CASE WHEN type = 'DISPONENT' THEN 1 ELSE 0 END) AS has_disponent
    FROM disp
    GROUP BY account_id
),
preloan_tx AS (
    SELECT
        l.loan_id,
        COUNT(t.trans_id) AS preloan_tx_count,
        ROUND(AVG(t.balance)::NUMERIC, 2) AS preloan_avg_balance,
        ROUND(MIN(t.balance)::NUMERIC, 2) AS preloan_min_balance,
        ROUND(MAX(t.balance)::NUMERIC, 2) AS preloan_max_balance,
        ROUND(AVG(t.amount)::NUMERIC, 2) AS preloan_avg_tx_amount,
        SUM(CASE WHEN t.balance < 0 THEN 1 ELSE 0 END) AS preloan_neg_balance_count,
        SUM(CASE WHEN t.type = 'PRIJEM' THEN t.amount ELSE 0 END) AS preloan_total_inflow,
        SUM(CASE WHEN t.type IN ('VYDAJ', 'VYBER') THEN t.amount ELSE 0 END) AS preloan_total_outflow
    FROM loan l
    LEFT JOIN trans t
        ON t.account_id = l.account_id
       AND t.trans_date < l.loan_date  -- strict pre-loan cutoff
    GROUP BY l.loan_id
),
preloan_cards AS (
    SELECT
        l.loan_id,
        COUNT(cd.card_id) AS preloan_card_count
    FROM loan l
    INNER JOIN disp d
        ON d.account_id = l.account_id
    INNER JOIN card cd
        ON cd.disp_id = d.disp_id
       AND cd.issued_date < l.loan_date  -- strict pre-loan cutoff
    GROUP BY l.loan_id
),
non_loan_orders AS (
    SELECT
        account_id,
        COUNT(*) AS non_loan_order_count,
        ROUND(SUM(amount)::NUMERIC, 2) AS non_loan_order_amount
    FROM orders
    WHERE k_symbol IS DISTINCT FROM 'UVER'  -- exclude loan repayment orders
    GROUP BY account_id
)
SELECT
    l.loan_id,
    l.account_id,
    l.loan_date,
    l.amount AS loan_amount,
    l.duration AS loan_duration_months,
    l.payments AS monthly_payment,
    l.status AS loan_status,
    l.is_bad_loan,
    CASE
        WHEN l.is_bad_loan = 1 THEN 'Problem Loan (B/D)'
        ELSE 'Good / OK Loan (A/C)'
    END AS loan_outcome,
    CASE a.frequency
        WHEN 'POPLATEK MESICNE' THEN 'Monthly'
        WHEN 'POPLATEK TYDNE' THEN 'Weekly'
        WHEN 'POPLATEK PO OBRATU' THEN 'After Transaction'
        ELSE a.frequency
    END AS statement_frequency,
    a.opened_date AS account_opened_date,
    (l.loan_date - a.opened_date) AS account_age_days,
    o.gender AS owner_gender,
    EXTRACT(YEAR FROM AGE(l.loan_date, o.birth_date))::INT AS owner_age_at_loan,
    au.total_account_users,
    au.has_disponent,
    COALESCE(pc.preloan_card_count, 0) AS preloan_card_count,
    CASE WHEN COALESCE(pc.preloan_card_count, 0) > 0 THEN 'Yes' ELSE 'No' END AS has_preloan_card,
    pt.preloan_tx_count,
    pt.preloan_avg_balance,
    pt.preloan_min_balance,
    pt.preloan_max_balance,
    pt.preloan_avg_tx_amount,
    pt.preloan_neg_balance_count,
    CASE WHEN pt.preloan_neg_balance_count > 0 THEN 'Yes' ELSE 'No' END AS had_neg_balance_preloan,
    pt.preloan_total_inflow,
    pt.preloan_total_outflow,
    COALESCE(nlo.non_loan_order_count, 0) AS non_loan_order_count,
    COALESCE(nlo.non_loan_order_amount, 0) AS non_loan_order_amount,
    dist.a2 AS district_name,
    dist.a3 AS region,
    dist.a11 AS district_avg_salary,
    dist.unemployment_95 AS district_unemployment_95,
    dist.a13 AS district_unemployment_96
FROM loan l
INNER JOIN account a
    ON a.account_id = l.account_id
INNER JOIN owner_info o
    ON o.account_id = l.account_id
INNER JOIN account_users au
    ON au.account_id = l.account_id
INNER JOIN district dist
    ON dist.a1 = a.district_id
LEFT JOIN preloan_tx pt
    ON pt.loan_id = l.loan_id
LEFT JOIN preloan_cards pc
    ON pc.loan_id = l.loan_id
LEFT JOIN non_loan_orders nlo
    ON nlo.account_id = l.account_id;
