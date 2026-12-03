USE Practice2;
GO

-- ============================================================
-- Project: ABC Meble ERP & Business Analytics
-- File: 04_data_validation.sql
-- Purpose: Validate ERP data quality before transformation
-- ============================================================

/*
    Validation scope:
    - Primary identifier uniqueness
    - Required field completeness
    - Referential integrity
    - Data type conversion
    - Business rule compliance
    - Financial consistency
    - Historical date recovery

    This script is read-only.
    No source data is modified during validation.
*/


-- ============================================================
-- 1. IDENTIFIER UNIQUENESS
-- ============================================================

-- 1.1. Identify duplicate customer identifiers

SELECT
    external_id,
    COUNT(*) AS duplicate_count
FROM staging.customers
WHERE NULLIF(external_id, '') IS NOT NULL
GROUP BY external_id
HAVING COUNT(*) > 1;


-- 1.2. Identify duplicate product identifiers

SELECT
    external_id,
    COUNT(*) AS duplicate_count
FROM staging.products
WHERE NULLIF(external_id, '') IS NOT NULL
GROUP BY external_id
HAVING COUNT(*) > 1;


-- 1.3. Identify duplicate product SKUs

SELECT
    internal_reference,
    COUNT(*) AS duplicate_count
FROM staging.products
WHERE NULLIF(internal_reference, '') IS NOT NULL
GROUP BY internal_reference
HAVING COUNT(*) > 1;


-- 1.4. Identify duplicate sales order identifiers

SELECT
    external_id,
    COUNT(*) AS duplicate_count
FROM staging.orders
WHERE NULLIF(external_id, '') IS NOT NULL
GROUP BY external_id
HAVING COUNT(*) > 1;


-- 1.5. Identify duplicate order references

SELECT
    order_reference,
    COUNT(*) AS duplicate_count
FROM staging.orders
WHERE NULLIF(order_reference, '') IS NOT NULL
GROUP BY order_reference
HAVING COUNT(*) > 1;


-- 1.6. Identify duplicate order line identifiers

SELECT
    line_external_id,
    COUNT(*) AS duplicate_count
FROM staging.order_lines
WHERE NULLIF(line_external_id, '') IS NOT NULL
GROUP BY line_external_id
HAVING COUNT(*) > 1;


-- 1.7. Identify duplicate original quotation identifiers

SELECT
    external_id,
    COUNT(*) AS duplicate_count
FROM staging.original_quotations
WHERE NULLIF(external_id, '') IS NOT NULL
GROUP BY external_id
HAVING COUNT(*) > 1;


-- ============================================================
-- 2. REQUIRED FIELD COMPLETENESS
-- ============================================================

-- 2.1. Identify incomplete customer records

SELECT *
FROM staging.customers
WHERE NULLIF(TRIM(external_id), '') IS NULL
    OR NULLIF(TRIM(customer_name), '') IS NULL
    OR NULLIF(TRIM(tags), '') IS NULL;


-- 2.2. Identify incomplete product master records
-- Additional tag rows are excluded from this check.

SELECT *
FROM staging.products
WHERE NULLIF(external_id, '') IS NOT NULL
    AND (
        NULLIF(TRIM(product_name), '') IS NULL
        OR NULLIF(TRIM(internal_reference), '') IS NULL
        OR NULLIF(TRIM(product_category), '') IS NULL
        OR NULLIF(TRIM(sales_price), '') IS NULL
        OR NULLIF(TRIM(cost), '') IS NULL
    );


-- 2.3. Identify incomplete sales order headers

SELECT *
FROM staging.orders
WHERE NULLIF(TRIM(external_id), '') IS NULL
    OR NULLIF(TRIM(order_reference), '') IS NULL
    OR NULLIF(TRIM(customer_external_id), '') IS NULL
    OR NULLIF(TRIM(order_date), '') IS NULL
    OR NULLIF(TRIM(order_status), '') IS NULL
    OR NULLIF(TRIM(untaxed_amount), '') IS NULL;


-- 2.4. Identify incomplete order lines
-- Missing parent header IDs are allowed because
-- line_order_reference identifies the related order.

SELECT *
FROM staging.order_lines
WHERE NULLIF(TRIM(line_external_id), '') IS NULL
    OR NULLIF(TRIM(line_order_reference), '') IS NULL
    OR NULLIF(TRIM(internal_reference), '') IS NULL
    OR NULLIF(TRIM(quantity), '') IS NULL
    OR NULLIF(TRIM(unit_price), '') IS NULL
    OR NULLIF(TRIM(subtotal), '') IS NULL;


-- 2.5. Identify original quotations with missing dates

SELECT *
FROM staging.original_quotations
WHERE NULLIF(TRIM(external_id), '') IS NOT NULL
    AND NULLIF(TRIM(original_order_date), '') IS NULL;


    -- ============================================================
-- 3. REFERENTIAL INTEGRITY
-- ============================================================

-- 3.1. Identify orders without a matching customer

SELECT
    o.order_reference,
    o.customer_name,
    o.customer_external_id
FROM staging.orders AS o
LEFT JOIN staging.customers AS c
    ON o.customer_external_id = c.external_id
WHERE c.external_id IS NULL;


-- 3.2. Identify order lines without a matching order

SELECT
    ol.line_external_id,
    ol.line_order_reference,
    ol.product_name
FROM staging.order_lines AS ol
LEFT JOIN staging.orders AS o
    ON ol.line_order_reference = o.order_reference
WHERE o.external_id IS NULL;


-- 3.3. Identify order lines without a matching product

SELECT
    ol.line_external_id,
    ol.product_name,
    ol.internal_reference
FROM staging.order_lines AS ol
LEFT JOIN staging.products AS p
    ON ol.internal_reference = p.internal_reference
WHERE p.external_id IS NULL;


-- 3.4. Identify sales orders without any order lines

SELECT
    o.external_id,
    o.order_reference,
    o.order_status
FROM staging.orders AS o
LEFT JOIN staging.order_lines AS ol
    ON o.order_reference = ol.line_order_reference
WHERE ol.line_external_id IS NULL;

-- ============================================================
-- 4. DATA TYPE VALIDATION
-- ============================================================

-- 4.1. Validate product prices and costs

SELECT
    external_id,
    product_name,
    sales_price,
    cost
FROM staging.products
WHERE NULLIF(external_id, '') IS NOT NULL
    AND (
        TRY_CONVERT(DECIMAL(18,2),
            REPLACE(sales_price, ',', '.')) IS NULL
        OR
        TRY_CONVERT(DECIMAL(18,2),
            REPLACE(cost, ',', '.')) IS NULL
    );


-- 4.2. Validate sales order dates
-- Style 104 represents the German/European date format:
-- dd.mm.yyyy

SELECT
    external_id,
    order_reference,
    order_date
FROM staging.orders
WHERE TRY_CONVERT(DATETIME2, order_date, 104) IS NULL;


-- 4.3. Validate original quotation dates
-- Style 120 represents yyyy-mm-dd hh:mm:ss.

SELECT
    external_id,
    original_order_date
FROM staging.original_quotations
WHERE NULLIF(external_id, '') IS NOT NULL
    AND TRY_CONVERT(
        DATETIME2, original_order_date, 120
    ) IS NULL;


-- 4.4. Validate order line numeric values

SELECT
    line_external_id,
    quantity,
    unit_price,
    discount_percentage,
    subtotal,
    margin,
    margin_percentage
FROM staging.order_lines
WHERE
    TRY_CONVERT(DECIMAL(18,4),
        REPLACE(quantity, ',', '.')) IS NULL
    OR
    TRY_CONVERT(DECIMAL(18,2),
        REPLACE(unit_price, ',', '.')) IS NULL
    OR
    TRY_CONVERT(DECIMAL(18,4),
        REPLACE(discount_percentage, ',', '.')) IS NULL
    OR
    TRY_CONVERT(DECIMAL(18,2),
        REPLACE(subtotal, ',', '.')) IS NULL
    OR
    TRY_CONVERT(DECIMAL(18,2),
        REPLACE(margin, ',', '.')) IS NULL
    OR
    TRY_CONVERT(DECIMAL(18,8),
        REPLACE(margin_percentage, ',', '.')) IS NULL;


-- 4.5. Validate sales order financial values

SELECT
    order_reference,
    untaxed_amount,
    taxes,
    total_amount,
    margin,
    margin_percentage
FROM staging.orders
WHERE
    TRY_CONVERT(DECIMAL(18,2),
        REPLACE(untaxed_amount, ',', '.')) IS NULL
    OR
    TRY_CONVERT(DECIMAL(18,2),
        REPLACE(taxes, ',', '.')) IS NULL
    OR
    TRY_CONVERT(DECIMAL(18,2),
        REPLACE(total_amount, ',', '.')) IS NULL
    OR
    TRY_CONVERT(DECIMAL(18,2),
        REPLACE(margin, ',', '.')) IS NULL
    OR
    TRY_CONVERT(DECIMAL(18,8),
        REPLACE(margin_percentage, ',', '.')) IS NULL;



        -- ============================================================
-- 5. BUSINESS RULE VALIDATION
-- ============================================================

-- 5.1. Identify invalid product prices or costs

SELECT
    product_name,
    sales_price,
    cost
FROM staging.products
WHERE
    TRY_CONVERT(DECIMAL(18,2),
        REPLACE(sales_price, ',', '.')) <= 0
    OR
    TRY_CONVERT(DECIMAL(18,2),
        REPLACE(cost, ',', '.')) < 0;


-- 5.2. Identify products priced below their cost

SELECT
    product_name,
    sales_price,
    cost
FROM staging.products
WHERE
    TRY_CONVERT(DECIMAL(18,2),
        REPLACE(sales_price, ',', '.'))
    <
    TRY_CONVERT(DECIMAL(18,2),
        REPLACE(cost, ',', '.'));


-- 5.3. Identify invalid order quantities

SELECT
    line_external_id,
    product_name,
    quantity
FROM staging.order_lines
WHERE TRY_CONVERT(DECIMAL(18,4),
    REPLACE(quantity, ',', '.')) <= 0;


-- 5.4. Identify invalid discount percentages
-- Discounts must be between 0 and 100.

SELECT
    line_external_id,
    product_name,
    discount_percentage
FROM staging.order_lines
WHERE TRY_CONVERT(DECIMAL(18,4),
    REPLACE(discount_percentage, ',', '.'))
    NOT BETWEEN 0 AND 100;


-- 5.5. Identify order lines with negative margins

SELECT
    line_order_reference,
    product_name,
    quantity,
    unit_price,
    discount_percentage,
    subtotal,
    margin
FROM staging.order_lines
WHERE TRY_CONVERT(DECIMAL(18,2),
    REPLACE(margin, ',', '.')) < 0;


-- 5.6. Identify unexpected sales document statuses

SELECT *
FROM staging.orders
WHERE order_status NOT IN (
    'Sales Order',
    'Quotation',
    'Quotation Sent',
    'Cancelled'
)
OR order_status IS NULL;


-- 5.7. Identify unexpected customer segments

SELECT *
FROM staging.customers
WHERE tags NOT IN ('B2B', 'B2C')
    OR tags IS NULL;


    -- ============================================================
-- 6. FINANCIAL CONSISTENCY
-- ============================================================

-- 6.1. Compare order header amounts with order line totals.
-- A tolerance of PLN 0.01 is used for rounding differences.

;WITH LineTotals AS (
    SELECT
        line_order_reference,
        SUM(
            TRY_CONVERT(DECIMAL(18,2),
                REPLACE(subtotal, ',', '.'))
        ) AS calculated_total
    FROM staging.order_lines
    GROUP BY line_order_reference
),
OrderTotals AS (
    SELECT
        order_reference,
        TRY_CONVERT(DECIMAL(18,2),
            REPLACE(untaxed_amount, ',', '.'))
            AS order_total
    FROM staging.orders
)
SELECT
    o.order_reference,
    o.order_total,
    l.calculated_total,
    o.order_total - l.calculated_total AS difference
FROM OrderTotals AS o
LEFT JOIN LineTotals AS l
    ON o.order_reference = l.line_order_reference
WHERE ABS(o.order_total - l.calculated_total) > 0.01
    OR l.calculated_total IS NULL
    OR o.order_total IS NULL;

    -- 6.2. Verify order line subtotal calculations

;WITH LineValues AS (
    SELECT
        line_external_id,
        line_order_reference,
        product_name,
        TRY_CONVERT(DECIMAL(18,4),
            REPLACE(quantity, ',', '.')) AS qty,
        TRY_CONVERT(DECIMAL(18,2),
            REPLACE(unit_price, ',', '.')) AS price,
        TRY_CONVERT(DECIMAL(18,4),
            REPLACE(discount_percentage, ',', '.'))
            AS discount,
        TRY_CONVERT(DECIMAL(18,2),
            REPLACE(subtotal, ',', '.')) AS actual_subtotal
    FROM staging.order_lines
),
CalculatedValues AS (
    SELECT *,
        ROUND(qty * price * (1 - discount / 100.0), 2)
            AS expected_subtotal
    FROM LineValues
)
SELECT
    line_external_id,
    line_order_reference,
    product_name,
    actual_subtotal,
    expected_subtotal,
    actual_subtotal - expected_subtotal AS difference
FROM CalculatedValues
WHERE ABS(actual_subtotal - expected_subtotal) > 0.01
    OR expected_subtotal IS NULL
    OR actual_subtotal IS NULL;

    -- 6.3. Verify gross order amounts

;WITH FinancialValues AS (
    SELECT
        order_reference,
        TRY_CONVERT(DECIMAL(18,2),
            REPLACE(untaxed_amount, ',', '.'))
            AS net_amount,
        TRY_CONVERT(DECIMAL(18,2),
            REPLACE(taxes, ',', '.'))
            AS tax_amount,
        TRY_CONVERT(DECIMAL(18,2),
            REPLACE(total_amount, ',', '.'))
            AS gross_amount
    FROM staging.orders
)
SELECT
    order_reference,
    net_amount,
    tax_amount,
    gross_amount,
    net_amount + tax_amount AS expected_gross,
    gross_amount - (net_amount + tax_amount) AS difference
FROM FinancialValues
WHERE ABS(gross_amount - (net_amount + tax_amount)) > 0.01
    OR net_amount IS NULL
    OR tax_amount IS NULL
    OR gross_amount IS NULL;


    -- ============================================================
-- 7. CUSTOMER SEGMENT AND PRICELIST VALIDATION
-- ============================================================

-- 7.1. Identify customers with unexpected pricelists

SELECT
    external_id,
    customer_name,
    tags AS customer_segment,
    pricelist
FROM staging.customers
WHERE
    (tags = 'B2B'
        AND pricelist NOT LIKE '%Wholesale%')
    OR
    (tags = 'B2C'
        AND pricelist NOT LIKE '%Retail%')
    OR NULLIF(TRIM(pricelist), '') IS NULL;


-- 7.2. Inspect orders without an assigned pricelist
-- Missing historical pricelists are reported for review.
-- They are not automatically treated as incorrect prices.

SELECT
    order_reference,
    customer_name,
    order_status,
    pricelist
FROM staging.orders
WHERE NULLIF(TRIM(pricelist), '') IS NULL;


-- 7.3. Summarize missing order pricelists by status

SELECT
    order_status,
    COUNT(*) AS total_orders,
    SUM(
        CASE
            WHEN NULLIF(TRIM(pricelist), '') IS NULL
            THEN 1
            ELSE 0
        END
    ) AS missing_pricelists
FROM staging.orders
GROUP BY order_status;


/*
    DATA QUALITY ISSUE: Missing historical order pricelists

    Severity: Warning

    Finding:
    Historical sales documents contain missing
    pricelist information.

    Probable root cause:
    Original quotations were imported with explicit
    unit prices and discounts, without pricelist references.

    Business impact:
    Historical sales cannot be reliably analyzed
    by the actual applied pricelist.

    Resolution:
    Preserve original order pricelist values.
    Use customer segmentation for sales analysis.
    Do not overwrite historical pricing information.

    Preventive action:
    Include pricelist references in future ERP imports.
*/


-- ============================================================
-- 8. HISTORICAL DATE RECOVERY VALIDATION
-- ============================================================

-- 8.1. Compare ERP dates with original simulated dates.
-- Remove the Odoo import prefix for identifier matching.

SELECT
    o.external_id,
    o.order_reference,
    o.order_date AS odoo_order_date,
    q.original_order_date
FROM staging.orders AS o
LEFT JOIN staging.original_quotations AS q
    ON o.external_id = CONCAT('__import__.', q.external_id)
    AND NULLIF(q.external_id, '') IS NOT NULL
ORDER BY o.order_reference;


-- 8.2. Identify ERP orders without original dates

SELECT
    o.external_id,
    o.order_reference,
    o.order_status,
    o.order_date
FROM staging.orders AS o
LEFT JOIN staging.original_quotations AS q
    ON o.external_id = CONCAT('__import__.', q.external_id)
    AND NULLIF(q.external_id, '') IS NOT NULL
WHERE q.external_id IS NULL;


-- 8.3. Identify original quotations missing from ERP

SELECT
    q.external_id,
    q.customer_external_id,
    q.original_order_date
FROM staging.original_quotations AS q
LEFT JOIN staging.orders AS o
    ON CONCAT('__import__.', q.external_id) = o.external_id
WHERE NULLIF(q.external_id, '') IS NOT NULL
    AND o.external_id IS NULL;


-- 8.4. Verify the original historical date range

SELECT
    MIN(TRY_CONVERT(DATETIME2,
        original_order_date, 120)) AS earliest_date,
    MAX(TRY_CONVERT(DATETIME2,
        original_order_date, 120)) AS latest_date,
    COUNT(DISTINCT NULLIF(external_id, ''))
        AS original_orders
FROM staging.original_quotations;


-- ============================================================
-- END OF SCRIPT
-- Next step: 05_data_transformation.sql
-- ============================================================


-- ============================================================
-- 9. VALIDATION SUMMARY
-- ============================================================

/*
    Validation results:

    1. Identifier Uniqueness       - PASS
    2. Required Field Completeness - PASS
    3. Referential Integrity       - PASS
    4. Data Type Validation        - PASS
    5. Business Rule Validation    - PASS
    6. Financial Consistency       - PASS
    7. Customer Segmentation       - WARNING
    8. Historical Date Recovery    - PASS

    Summary:
    - 8 validation areas completed
    - 7 passed
    - 1 warning
    - 0 failed

    Known data limitations:

    1. Missing historical order pricelists.
       Original NULL values will be preserved.

    2. Two additional quotations (S00493 and S00494)
       do not have original simulated dates.
       These documents were created directly in Odoo.

    Conclusion:
    The dataset is ready for transformation,
    subject to the documented limitations.
*/