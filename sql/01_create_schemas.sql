USE Practice2;
GO

-- Create schema for raw ERP data
IF SCHEMA_ID('staging') IS NULL
    EXEC('CREATE SCHEMA staging');
GO

-- Create schema for cleaned and validated data
IF SCHEMA_ID('core') IS NULL
    EXEC('CREATE SCHEMA core');
GO

-- Create schema for business reporting
IF SCHEMA_ID('reporting') IS NULL
    EXEC('CREATE SCHEMA reporting');
GO



SELECT name
FROM sys.schemas
WHERE name IN ('staging', 'core', 'reporting');