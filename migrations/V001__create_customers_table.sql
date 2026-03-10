-- =============================================================================
-- Migration: V001 — Create Customers Table
-- =============================================================================
-- Author:      Your Name
-- Date:        2026-03-10
-- Description: Creates the Customers table in the target database.
--
-- IDEMPOTENCY: This script checks IF NOT EXISTS before creating.
-- Why? In CI/CD, a script might run more than once (retries, re-deploys).
-- If the table already exists, this script does nothing — no errors.
-- This is called being "idempotent" (same result no matter how many times
-- you run it). Always write migrations this way.
-- =============================================================================

-- Check if the table already exists before creating it
IF NOT EXISTS (
    SELECT 1
    FROM sys.tables
    WHERE name = 'Customers'
      AND schema_id = SCHEMA_ID('dbo')
)
BEGIN
    CREATE TABLE dbo.Customers
    (
        CustomerID    INT           IDENTITY(1,1) NOT NULL,
        FirstName     NVARCHAR(100) NOT NULL,
        LastName      NVARCHAR(100) NOT NULL,
        Email         NVARCHAR(255) NULL,
        PhoneNumber   NVARCHAR(20)  NULL,
        CreatedDate   DATETIME2     NOT NULL DEFAULT GETDATE(),
        IsActive      BIT           NOT NULL DEFAULT 1,

        -- Primary key constraint with a meaningful name
        -- Naming convention: PK_TableName
        CONSTRAINT PK_Customers PRIMARY KEY CLUSTERED (CustomerID)
    );

    PRINT 'Table dbo.Customers created successfully.';
END
ELSE
BEGIN
    PRINT 'Table dbo.Customers already exists. Skipping creation.';
END
GO
