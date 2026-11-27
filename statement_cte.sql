
-- ==========================================
-- SET 1: TASK 4
-- MONTHLY BANK STATEMENT
-- CTE, ROW_NUMBER(), LAG()
-- ==========================================

USE BankDB;

-- Step 1: Create transaction ledger
DROP TABLE IF EXISTS AccountLedger;

CREATE TABLE AccountLedger (
    ledger_id INT AUTO_INCREMENT PRIMARY KEY,
    account_id INT,
    transaction_date DATETIME,
    description VARCHAR(100),
    amount DECIMAL(12,2)
) ENGINE=InnoDB;


-- Step 2: Insert sample transactions
INSERT INTO AccountLedger
(account_id, transaction_date, description, amount)
VALUES
(101, '2026-11-01 09:00:00', 'ATM Withdrawal', -500),
(101, '2026-11-05 10:00:00', 'Salary Credit', 3000),
(101, '2026-11-10 11:00:00', 'Online Payment', -1000),
(101, '2026-11-15 12:00:00', 'Cash Deposit', 2000),
(102, '2026-11-02 09:00:00', 'Cash Deposit', 2000),
(102, '2026-11-08 10:00:00', 'Shopping', -500),
(102, '2026-11-15 12:00:00', 'Money Received', 1000);


-- Step 3: Generate monthly statement using CTE
WITH MonthlyTransactions AS (

    SELECT
        account_id,
        ledger_id,
        transaction_date,
        description,
        amount
    FROM AccountLedger
    WHERE transaction_date >= '2026-11-01'
      AND transaction_date < '2026-12-01'

),

RunningBalance AS (

    SELECT
        account_id,
        ledger_id,
        transaction_date,
        description,
        amount,

        SUM(amount) OVER (
            PARTITION BY account_id
            ORDER BY transaction_date, ledger_id
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS current_balance

    FROM MonthlyTransactions

),

Statement AS (

    SELECT
        account_id,

        ROW_NUMBER() OVER (
            PARTITION BY account_id
            ORDER BY transaction_date, ledger_id
        ) AS transaction_number,

        transaction_date,
        description,
        amount,
        current_balance,

        LAG(current_balance) OVER (
            PARTITION BY account_id
            ORDER BY transaction_date, ledger_id
        ) AS previous_balance

    FROM RunningBalance

)

SELECT
    account_id,
    transaction_number,
    transaction_date,
    description,
    amount,
    current_balance,
    COALESCE(previous_balance, 0) AS previous_balance

FROM Statement
ORDER BY account_id, transaction_number;
