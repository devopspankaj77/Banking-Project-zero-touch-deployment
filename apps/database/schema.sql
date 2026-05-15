-- Banking platform sample schema for Azure SQL Database
-- Run this against your Azure SQL instance when using real DB (connection string from Key Vault / ESO).

IF NOT EXISTS (SELECT * FROM sys.databases WHERE name = 'BankingDb')
  CREATE DATABASE BankingDb;
GO

USE BankingDb;
GO

-- Accounts (sample structure; link to identity in production)
IF OBJECT_ID('dbo.Accounts', 'U') IS NULL
CREATE TABLE dbo.Accounts (
  Id           NVARCHAR(32)  NOT NULL PRIMARY KEY,
  CustomerId   NVARCHAR(64)  NOT NULL,
  Name         NVARCHAR(256) NOT NULL,
  Type         NVARCHAR(32)  NOT NULL DEFAULT 'checking',
  Currency     CHAR(3)       NOT NULL DEFAULT 'USD',
  Balance      DECIMAL(18,2) NOT NULL DEFAULT 0,
  CreatedAt    DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
  UpdatedAt    DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

-- Transactions (payments, transfers, credits, debits)
IF OBJECT_ID('dbo.Transactions', 'U') IS NULL
CREATE TABLE dbo.Transactions (
  Id              NVARCHAR(64)  NOT NULL PRIMARY KEY,
  AccountId       NVARCHAR(32)  NOT NULL,
  Amount          DECIMAL(18,2) NOT NULL,
  Currency        CHAR(3)       NOT NULL DEFAULT 'USD',
  Type            NVARCHAR(16)  NOT NULL,  -- 'debit' | 'credit' | 'transfer_out' | 'transfer_in'
  Description     NVARCHAR(512) NULL,
  RelatedAccountId NVARCHAR(32) NULL,
  ConfirmationId  NVARCHAR(128) NULL,
  CreatedAt       DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
  CONSTRAINT FK_Transactions_Account FOREIGN KEY (AccountId) REFERENCES dbo.Accounts(Id)
);
GO

CREATE INDEX IX_Transactions_AccountId ON dbo.Transactions(AccountId);
CREATE INDEX IX_Transactions_ConfirmationId ON dbo.Transactions(ConfirmationId);
CREATE INDEX IX_Transactions_CreatedAt ON dbo.Transactions(CreatedAt DESC);
GO

-- Seed sample accounts (optional, for demo):
-- INSERT INTO dbo.Accounts (Id, CustomerId, Name, Type, Currency, Balance)
-- VALUES
--   ('ACC001', 'CUST001', 'Primary Checking', 'checking', 'USD', 12500.00),
--   ('ACC002', 'CUST001', 'Savings', 'savings', 'USD', 50000.00);
