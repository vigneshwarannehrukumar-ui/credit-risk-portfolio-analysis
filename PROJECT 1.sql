SELECT
    term,
    COUNT(*) AS resolved_loans,
    SUM(CASE WHEN loan_status = 'Charged Off'
        THEN 1 ELSE 0 END) AS charged_off_loans,
    ROUND(
        100.0 * SUM(CASE
            WHEN loan_status = 'Charged Off'
            THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS charge_off_rate
FROM bank_loan
WHERE loan_status IN ('Fully Paid', 'Charged Off')
GROUP BY term
ORDER BY term;