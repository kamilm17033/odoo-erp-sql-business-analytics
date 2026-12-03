USE Practice2;
GO

-- ============================================================
-- Project: ABC Meble ERP & Business Analytics
-- File: 03_import_data.sql
-- Purpose: Document and verify the ERP data import process
-- ============================================================

/*
    DATA IMPORT DOCUMENTATION

    Source system: Odoo ERP
    Destination database: Practice2
    Destination schema: staging

    Import method:
    SQL Server Import and Export Wizard

    Source files and destination tables:

    customers.xlsx
        -> staging.customers

    products.xlsx
        -> staging.products

    orders.xlsx
        -> staging.orders

    order_lines.xlsx
        -> staging.order_lines

    03_quotations_corrected.csv
        -> staging.original_quotations

    Import settings:
    - Append rows to existing destination tables
    - Manual column mapping
    - Automatic generation of staging_row_id
    - UTF-8 encoding for the CSV file
    - Fail on conversion errors or data truncation

    Most source values are stored as NVARCHAR
    to support subsequent validation and transformation.

    Note:
    This script documents the manual import process.
    It does not import the source files automatically.
*/


-- ============================================================
-- 1. INITIAL DATA PREVIEW
-- ============================================================

-- Inspect the first 10 rows of each staging table
-- to verify column mapping and imported values.

SELECT TOP (10) *
FROM staging.customers
ORDER BY staging_row_id;

SELECT TOP (10) *
FROM staging.products
ORDER BY staging_row_id;

SELECT TOP (10) *
FROM staging.orders
ORDER BY staging_row_id;

SELECT TOP (10) *
FROM staging.order_lines
ORDER BY staging_row_id;

SELECT TOP (10) *
FROM staging.original_quotations
ORDER BY staging_row_id;


-- ============================================================
-- 2. EMPTY CUSTOMER ROW REMOVAL
-- ============================================================

-- An empty row was imported after the administrator
-- record had been removed from the source Excel file.
-- Inspect the affected record before removing it.

SELECT *
FROM staging.customers
WHERE staging_row_id = 31;


-- Remove the empty row.
-- Additional conditions prevent accidental deletion
-- of a valid customer record.

DELETE FROM staging.customers
WHERE staging_row_id = 31
    AND external_id IS NULL
    AND customer_name IS NULL
    AND city IS NULL
    AND country IS NULL
    AND tags IS NULL
    AND pricelist IS NULL;


-- Verify the number of remaining customer records.
-- Expected result: 30 customers.

SELECT COUNT(*) AS customer_count
FROM staging.customers;


-- ============================================================
-- 3. CUSTOMER IMPORT VERIFICATION
-- ============================================================

-- Compare the total number of customer records
-- with the number of distinct customer identifiers.

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT external_id) AS unique_customers
FROM staging.customers;


-- Verify the distribution of customer segments.
-- Expected distribution:
-- B2B: 18 customers
-- B2C: 12 customers

SELECT
    tags AS customer_segment,
    COUNT(*) AS customer_count
FROM staging.customers
GROUP BY tags
ORDER BY customer_count DESC;


-- ============================================================
-- 4. PRODUCT IMPORT VERIFICATION
-- ============================================================

-- Odoo exports additional product tags as separate rows.
-- These rows may contain NULL values in product-related
-- columns but still contain valid tag information.

-- Compare the total number of imported rows
-- with the number of unique products.

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT external_id) AS unique_products,
    COUNT(*) - COUNT(external_id) AS rows_without_id
FROM staging.products;


-- Inspect rows without product identifiers.
-- Do not remove these rows because they may contain
-- additional product tags required for transformation.

SELECT *
FROM staging.products
WHERE external_id IS NULL
ORDER BY staging_row_id;


-- ============================================================
-- 5. SALES ORDER IMPORT VERIFICATION
-- ============================================================

-- Compare the total number of imported sales documents
-- with the number of distinct external identifiers
-- and order references.

SELECT
    COUNT(*) AS total_orders,
    COUNT(DISTINCT external_id) AS unique_orders,
    COUNT(DISTINCT order_reference) AS unique_order_references
FROM staging.orders;


-- Verify the distribution of sales document statuses.
-- The dataset includes confirmed sales orders,
-- open quotations and cancelled documents.

SELECT
    order_status,
    COUNT(*) AS order_count
FROM staging.orders
GROUP BY order_status
ORDER BY order_count DESC;


-- ============================================================
-- 6. ORDER LINE IMPORT VERIFICATION
-- ============================================================

-- Verify the number of imported order lines,
-- distinct line identifiers and related order references.
--
-- Expected results:
-- Total rows: 320
-- Unique lines: 320
-- Unique orders: 122

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT line_external_id) AS unique_lines,
    COUNT(DISTINCT line_order_reference) AS unique_orders
FROM staging.order_lines;


-- Inspect order lines with missing header identifiers.
-- This is caused by the hierarchical Odoo export format.
--
-- The line_order_reference column can be used
-- to associate these rows with their order headers.

SELECT *
FROM staging.order_lines
WHERE order_external_id IS NULL
ORDER BY staging_row_id;


-- ============================================================
-- 7. ORIGINAL QUOTATION IMPORT VERIFICATION
-- ============================================================

-- The original CSV file contains simulated historical
-- quotation dates that were used during the Odoo import.
--
-- These dates will be recovered during transformation
-- because manual order confirmation changed the dates
-- stored in the ERP system.

-- Verify the number of original order lines
-- and distinct order identifiers.
--
-- Expected results:
-- Total rows: 318
-- Unique orders: 120

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT NULLIF(external_id, '')) AS unique_orders
FROM staging.original_quotations;


-- Inspect records containing original order dates.
-- Only the first line of each original quotation
-- contains the order identifier and date.

SELECT
    external_id,
    customer_external_id,
    original_order_date
FROM staging.original_quotations
WHERE NULLIF(external_id, '') IS NOT NULL
ORDER BY staging_row_id;


-- ============================================================
-- 8. FINAL IMPORT SUMMARY
-- ============================================================

-- Return the number of imported records
-- for all five staging tables in a single result set.

SELECT 'customers' AS table_name, COUNT(*) AS row_count
FROM staging.customers

UNION ALL

SELECT 'products', COUNT(*)
FROM staging.products

UNION ALL

SELECT 'orders', COUNT(*)
FROM staging.orders

UNION ALL

SELECT 'order_lines', COUNT(*)
FROM staging.order_lines

UNION ALL

SELECT 'original_quotations', COUNT(*)
FROM staging.original_quotations;


-- ============================================================
-- END OF SCRIPT
-- Next step: 04_data_validation.sql
-- ============================================================