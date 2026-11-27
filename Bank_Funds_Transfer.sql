
-- =====================================================
-- SET 1: BANK FUNDS TRANSFER
-- TASKS 1, 2, 3 AND 5
-- MYSQL 8.0+
-- =====================================================

DROP DATABASE IF EXISTS BankDB;
CREATE DATABASE IF NOT EXISTS BankDB;
USE BankDB;

DROP PROCEDURE IF EXISTS TestRollback;
DROP TABLE IF EXISTS Transactions;
DROP TABLE IF EXISTS Accounts;

CREATE TABLE Accounts (
    account_id INT PRIMARY KEY,
    account_holder VARCHAR(50),
    balance DECIMAL(12,2),
    status VARCHAR(20)
) ENGINE=InnoDB;

CREATE TABLE Transactions (
    transaction_id INT AUTO_INCREMENT PRIMARY KEY,
    from_account INT,
    to_account INT,
    amount DECIMAL(12,2),
    fee DECIMAL(12,2) DEFAULT 0,
    transaction_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

INSERT INTO Accounts VALUES
(101,'Arun',10000,'ACTIVE'),
(102,'Priya',5000,'ACTIVE'),
(103,'Kumar',2000,'BLOCKED');


-- =====================================================
-- TASK 1: SUCCESSFUL FUND TRANSFER
-- =====================================================

START TRANSACTION;

UPDATE Accounts
SET balance = balance - 2000
WHERE account_id = 101
AND status = 'ACTIVE'
AND balance >= 2000;

UPDATE Accounts
SET balance = balance + 2000
WHERE account_id = 102
AND status = 'ACTIVE';

INSERT INTO Transactions
(from_account,to_account,amount,fee)
VALUES (101,102,2000,0);

COMMIT;

SELECT 'TASK 1: SUCCESSFUL TRANSFER' AS Result;
SELECT * FROM Accounts;


-- =====================================================
-- TASK 2: DELIBERATE FAILURE AND ROLLBACK
-- =====================================================

DELIMITER //

CREATE PROCEDURE TestRollback()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'Failure detected. ROLLBACK successful.'
        AS Rollback_Result;
    END;

    START TRANSACTION;

    -- Temporary debit
    UPDATE Accounts
    SET balance = balance - 1000
    WHERE account_id = 101;

    -- Deliberate duplicate primary key error
    INSERT INTO Accounts
    VALUES (101,'Duplicate',5000,'ACTIVE');

    COMMIT;
END //

DELIMITER ;

SELECT 'TASK 2: BEFORE ROLLBACK' AS Result;
SELECT * FROM Accounts;

CALL TestRollback();

SELECT 'TASK 2: AFTER ROLLBACK' AS Result;
SELECT * FROM Accounts;
SELECT * FROM Transactions;


-- =====================================================
-- TASK 3: SAVEPOINT AND ROLLBACK TO SAVEPOINT
-- =====================================================

START TRANSACTION;

-- Debit sender
UPDATE Accounts
SET balance = balance - 1000
WHERE account_id = 101
AND status = 'ACTIVE'
AND balance >= 1000;

-- Credit receiver
UPDATE Accounts
SET balance = balance + 1000
WHERE account_id = 102
AND status = 'ACTIVE';

-- Record transfer
INSERT INTO Transactions
(from_account,to_account,amount,fee)
VALUES (101,102,1000,0);

-- Create savepoint
SAVEPOINT before_fee;

-- Post fee
UPDATE Accounts
SET balance = balance - 50
WHERE account_id = 101;

-- Undo fee only
ROLLBACK TO SAVEPOINT before_fee;

-- Retain transfer
COMMIT;

SELECT 'TASK 3: TRANSFER RETAINED, FEE REVERSED' AS Result;
SELECT * FROM Accounts;
SELECT * FROM Transactions;


-- =====================================================
-- TASK 5A: AUTOCOMMIT
-- =====================================================

SET autocommit = 1;

START TRANSACTION;

UPDATE Accounts
SET balance = balance - 100
WHERE account_id = 101;

COMMIT;

SELECT 'AUTOCOMMIT ON: CHANGE SAVED' AS Result;
SELECT * FROM Accounts;

SET autocommit = 0;

START TRANSACTION;

UPDATE Accounts
SET balance = balance - 100
WHERE account_id = 101;

ROLLBACK;

SELECT 'AUTOCOMMIT OFF: CHANGE ROLLED BACK' AS Result;
SELECT * FROM Accounts;

SET autocommit = 1;


-- =====================================================
-- TASK 5B: ISOLATION LEVELS
-- =====================================================

-- READ COMMITTED
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;

SELECT @@transaction_isolation AS Isolation_Level;

-- REPEATABLE READ
SET SESSION TRANSACTION ISOLATION LEVEL REPEATABLE READ;

SELECT @@transaction_isolation AS Isolation_Level;

-- Final account balances
SELECT * FROM Accounts;

SELECT 'ALL TASKS COMPLETED' AS Final_Result;
