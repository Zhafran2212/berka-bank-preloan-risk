# Berka Bank Pre-Loan Risk Analysis (SQL + Power BI)

An end-to-end relational SQL and Power BI analysis examining which pre-loan account profiles correlate most strongly with problem loans (statuses B and D), using strict pre-issuance cutoffs to prevent data leakage.

## Business Question
Which account characteristics observed **strictly before loan issuance** are most closely associated with subsequent problem loans?

## Key Findings (Correlation Only, n = 76 Problem Loans)
- **Portfolio Baseline:** 682 total loans across 8 Czech regions (606 good/OK loans in statuses A/C, 76 problem loans in statuses B/D; **11.14%** problem-loan rate; **15.58M CZK** exposure).
- **Pre-Loan Negative Balance:** All **27 accounts** that recorded at least one negative balance strictly before `loan_date` ended up as problem loans (**100.00%** vs. **7.48%** for accounts without prior negative balances).
- **Pre-Loan Credit Card Ownership:** None of the **36 accounts** with a credit card issued before `loan_date` entered problem status (**0.00%** vs. **11.76%** for accounts without a pre-loan card).
- **Statement Frequency & Region:** Accounts with post-transaction statements showed higher problem-loan rates (**18.75%**, 6/32) than weekly (**12.09%**, 11/91) or monthly (**10.55%**, 59/559) statements. Regionally, west Bohemia (**15.79%**, 9/57) and north Moravia (**15.38%**, 18/117) had the highest rates, while north Bohemia had the lowest (**1.64%**, 1/61).

> **Note:** Because the dataset contains only **76 problem loans** from a **1999 Czech bank (PKDD'99)**, all findings represent historical correlations, not causal predictions.

## Data & Methodology
- **Source:** Berka Bank / PKDD'99 Financial Dataset (8 relational tables, 1,056,320 transactions, 4,500 accounts, 5,369 clients).
- **Cleaning (`sql/02_data_cleaning.sql`):** Converted raw `YYMMDD` Czech dates, decoded gender (+50 month offset in `birth_number`), converted `?` placeholders in `district` to `NULL`, and trimmed blank `k_symbol` entries.
- **Validation:** Verified zero duplicate primary keys and zero orphan foreign keys across all 8 tables.
- **Leakage Prevention (`sql/03_preloan_view.sql`):**
  - Included only transactions with `trans_date < loan_date`.
  - Included only credit cards with `issued_date < loan_date`.
  - Excluded permanent loan repayment orders (`k_symbol = 'UVER'`).

### 1. Executive Overview
![Executive Overview](images/page1_overview.jpg.jpg)

### 2. Pre-Loan Risk Signals
![Pre-Loan Risk Signals](images/page2_signals.jpg.jpg)

### 3. Loan Explorer & Methodology
![Loan Explorer and Methodology](images/page3_explorer.jpg.jpg)
## Tools Used
- **PostgreSQL 18:** Relational schema design, bulk `COPY`, data cleaning, CTEs, window functions (`NTILE`, `RANK`, `SUM() OVER`), and views.
- **Power BI Desktop:** DAX measures, interactive cross-filtering, and executive dashboard design.
