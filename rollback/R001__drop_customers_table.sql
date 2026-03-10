-- =============================================================================
-- Rollback: R001 — Drop Customers Table
-- =============================================================================
-- Author:      Your Name
-- Date:        2026-03-10
-- Description: Reverses migration V001 by dropping the Customers table.
--
-- ROLLBACK PHILOSOPHY:
-- Every migration (V###) should have a matching rollback (R###).
-- The rollback undoes EXACTLY what the migration did — nothing more.
--
-- WHEN TO USE THIS:
-- If V001 was deployed and something went wrong, run this rollback
-- to return the database to its previous state.
--
-- WARNING: This will DROP the table and ALL its data.
-- In production, you'd want a more careful approach (backup first).
-- For Dev/Test, dropping is acceptable.
-- =============================================================================

-- Only drop if the table exists (idempotent — safe to run multiple times)
IF EXISTS (
    SELECT 1
    FROM sys.tables
    WHERE name = 'Customers'
      AND schema_id = SCHEMA_ID('dbo')
)
BEGIN
    DROP TABLE dbo.Customers;
    PRINT 'Table dbo.Customers dropped successfully (rollback complete).';
END
ELSE
BEGIN
    PRINT 'Table dbo.Customers does not exist. Nothing to roll back.';
END
GO
