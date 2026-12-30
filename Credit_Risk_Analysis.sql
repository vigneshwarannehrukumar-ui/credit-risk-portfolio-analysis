-- Credit Risk & Loan Portfolio Analysis
-- Vigneshwaran Nehrukumar | MySQL 8
-- Consolidated from the analytical queries used in the project.
-- Prerequisite: bank_loan table already imported; adjust schema if needed.
-- Rates exclude current loans unless explicitly labelled all-loan share.
-- Charged-off lending is original principal, NOT actual realised loss.
-- Dataset provenance and redistribution licence are unverified.
-- No source records or credentials are included in this script.

USE credit_analysis;

-- 01. Data quality checks
SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT id) AS unique_loan_ids,
    SUM(CASE WHEN id IS NULL THEN 1 ELSE 0 END) AS missing_ids,
    COUNT(id) - COUNT(DISTINCT id) AS duplicate_ids,
    SUM(CASE WHEN annual_income IS NULL THEN 1 ELSE 0 END) AS missing_income,
    SUM(CASE WHEN dti IS NULL THEN 1 ELSE 0 END) AS missing_dti,
    SUM(CASE WHEN loan_amount IS NULL OR loan_amount <= 0 THEN 1 ELSE 0 END) AS invalid_loan_amount,
    SUM(CASE WHEN grade IS NULL THEN 1 ELSE 0 END) AS missing_grade,
    SUM(CASE WHEN loan_status IS NULL THEN 1 ELSE 0 END) AS missing_loan_status
FROM bank_loan;

-- 02. Portfolio KPIs and reconciliation
SELECT
    COUNT(*) AS total_loans,
    COUNT(DISTINCT id) AS unique_loans,
    SUM(loan_amount) AS total_lending,
    ROUND(AVG(loan_amount), 2) AS average_loan_amount,
    SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) AS charged_off_loans,
    SUM(CASE WHEN loan_status IN ('Fully Paid', 'Charged Off') THEN 1 ELSE 0 END) AS resolved_loans,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN loan_status IN ('Fully Paid', 'Charged Off') THEN 1 ELSE 0 END), 0), 2) AS resolved_charge_off_rate_pct,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2) AS all_loan_charge_off_share_pct,
    SUM(CASE WHEN loan_status = 'Charged Off' THEN loan_amount ELSE 0 END) AS charged_off_lending,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN loan_amount ELSE 0 END) / NULLIF(SUM(loan_amount), 0), 2) AS charged_off_amount_share_pct
FROM bank_loan;

-- 03. Loan status distribution
SELECT loan_status, COUNT(*) AS total_loans,
       SUM(loan_amount) AS total_lending,
       ROUND(100.0 * COUNT(*) / NULLIF((SELECT COUNT(*) FROM bank_loan), 0), 2) AS share_pct
FROM bank_loan
GROUP BY loan_status
ORDER BY total_loans DESC;

-- 04. Charge-off rate by credit grade
SELECT
    grade AS credit_grade,
    COUNT(*) AS resolved_loans,
    SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) AS charged_off_loans,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2) AS charge_off_rate_pct
FROM bank_loan
WHERE loan_status IN ('Fully Paid', 'Charged Off')
GROUP BY credit_grade
ORDER BY credit_grade;

-- 05. Charge-off rate by loan term
SELECT
    TRIM(term) AS loan_term,
    COUNT(*) AS resolved_loans,
    SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) AS charged_off_loans,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2) AS charge_off_rate_pct
FROM bank_loan
WHERE loan_status IN ('Fully Paid', 'Charged Off')
GROUP BY loan_term
ORDER BY loan_term;

-- 06. Charge-off rate by annual income
SELECT
    CASE
        WHEN annual_income < 25000 THEN 'Below 25K'
        WHEN annual_income < 50000 THEN '25K - 49,999'
        WHEN annual_income < 75000 THEN '50K - 74,999'
        WHEN annual_income < 100000 THEN '75K - 99,999'
        ELSE '100K and above'
    END AS income_band,
    COUNT(*) AS resolved_loans,
    SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) AS charged_off_loans,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2) AS charge_off_rate_pct
FROM bank_loan
WHERE loan_status IN ('Fully Paid', 'Charged Off') AND annual_income IS NOT NULL
GROUP BY income_band
ORDER BY MIN(annual_income);

-- 07. Charge-off rate by interest rate
SELECT
    CASE
        WHEN int_rate < 0.1 THEN 'Below 10%'
        WHEN int_rate < 0.15 THEN '10% - 14.99%'
        WHEN int_rate < 0.2 THEN '15% - 19.99%'
        ELSE '20% and above'
    END AS interest_rate_band,
    COUNT(*) AS resolved_loans,
    SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) AS charged_off_loans,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2) AS charge_off_rate_pct
FROM bank_loan
WHERE loan_status IN ('Fully Paid', 'Charged Off') AND int_rate IS NOT NULL
GROUP BY interest_rate_band
ORDER BY MIN(int_rate);

-- 08. Charge-off rate by debt-to-income ratio
SELECT
    CASE
        WHEN dti < 0.1 THEN 'Below 10%'
        WHEN dti < 0.2 THEN '10% - 19.99%'
        WHEN dti < 0.3 THEN '20% - 29.99%'
        ELSE '30% and above'
    END AS dti_band,
    COUNT(*) AS resolved_loans,
    SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) AS charged_off_loans,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2) AS charge_off_rate_pct
FROM bank_loan
WHERE loan_status IN ('Fully Paid', 'Charged Off') AND dti IS NOT NULL
GROUP BY dti_band
ORDER BY MIN(dti);

-- 09. Charge-off rate by home ownership
SELECT
    home_ownership AS housing_status,
    COUNT(*) AS resolved_loans,
    SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) AS charged_off_loans,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2) AS charge_off_rate_pct
FROM bank_loan
WHERE loan_status IN ('Fully Paid', 'Charged Off')
GROUP BY housing_status
ORDER BY charge_off_rate_pct DESC;

-- 10. Charge-off rate by employment length
SELECT
    emp_length AS employment_length,
    COUNT(*) AS resolved_loans,
    SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) AS charged_off_loans,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2) AS charge_off_rate_pct
FROM bank_loan
WHERE loan_status IN ('Fully Paid', 'Charged Off')
GROUP BY employment_length
ORDER BY charge_off_rate_pct DESC;

-- 11. Charge-off rate by loan purpose
SELECT
    purpose AS loan_purpose,
    COUNT(*) AS resolved_loans,
    SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) AS charged_off_loans,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2) AS charge_off_rate_pct
FROM bank_loan
WHERE loan_status IN ('Fully Paid', 'Charged Off')
GROUP BY loan_purpose
ORDER BY charge_off_rate_pct DESC;

-- 12. Combined credit grade and DTI analysis
SELECT
    grade,
    CASE
        WHEN dti < 0.1 THEN 'Below 10%'
        WHEN dti < 0.2 THEN '10% - 19.99%'
        WHEN dti < 0.3 THEN '20% - 29.99%'
        ELSE '30% and above'
    END AS dti_band,
    COUNT(*) AS resolved_loans,
    SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) AS charged_off_loans,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2) AS charge_off_rate_pct
FROM bank_loan
WHERE loan_status IN ('Fully Paid', 'Charged Off') AND dti IS NOT NULL
GROUP BY grade, dti_band
ORDER BY grade, MIN(dti);

-- 13. Combined annual income and loan term analysis
SELECT
    CASE
        WHEN annual_income < 25000 THEN 'Below 25K'
        WHEN annual_income < 50000 THEN '25K - 49,999'
        WHEN annual_income < 75000 THEN '50K - 74,999'
        WHEN annual_income < 100000 THEN '75K - 99,999'
        ELSE '100K and above'
    END AS income_band,
    TRIM(term) AS loan_term,
    COUNT(*) AS resolved_loans,
    SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) AS charged_off_loans,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2) AS charge_off_rate_pct
FROM bank_loan
WHERE loan_status IN ('Fully Paid', 'Charged Off') AND annual_income IS NOT NULL
GROUP BY income_band, TRIM(term)
ORDER BY MIN(annual_income), loan_term;

-- 14. Financial amounts by credit grade
SELECT
    grade,
    COUNT(*) AS total_loans,
    SUM(loan_amount) AS total_lending,
    SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) AS charged_off_loans,
    SUM(CASE WHEN loan_status = 'Charged Off' THEN loan_amount ELSE 0 END) AS charged_off_loan_amount,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN loan_amount ELSE 0 END) / NULLIF(SUM(loan_amount), 0), 2) AS charged_off_amount_share_pct,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN loan_amount ELSE 0 END) / NULLIF((SELECT SUM(loan_amount)
        FROM bank_loan WHERE loan_status = 'Charged Off'), 0), 2) AS portfolio_concentration_pct
FROM bank_loan
GROUP BY grade
ORDER BY grade;

-- 15. Concentration of original lending associated with charge-offs by purpose
SELECT
    purpose,
    COUNT(*) AS total_loans,
    SUM(loan_amount) AS total_lending,
    SUM(CASE WHEN loan_status = 'Charged Off' THEN 1 ELSE 0 END) AS charged_off_loans,
    SUM(CASE WHEN loan_status = 'Charged Off' THEN loan_amount ELSE 0 END) AS charged_off_loan_amount,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN loan_amount ELSE 0 END) / NULLIF(SUM(loan_amount), 0), 2) AS charged_off_amount_share_pct,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 'Charged Off' THEN loan_amount ELSE 0 END) / NULLIF((SELECT SUM(loan_amount)
        FROM bank_loan WHERE loan_status = 'Charged Off'), 0), 2) AS portfolio_concentration_pct
FROM bank_loan
GROUP BY purpose
ORDER BY charged_off_loan_amount DESC;

-- 16. Original lending by loan term
SELECT TRIM(term) AS loan_term, COUNT(*) AS total_loans,
       SUM(loan_amount) AS total_lending,
       ROUND(100.0 * SUM(loan_amount) / NULLIF((SELECT SUM(loan_amount) FROM bank_loan), 0), 2) AS lending_share_pct
FROM bank_loan
GROUP BY TRIM(term)
ORDER BY loan_term;

-- 17. Top ten states by original lending
SELECT address_state, SUM(loan_amount) AS total_lending
FROM bank_loan
GROUP BY address_state
ORDER BY total_lending DESC
LIMIT 10;
