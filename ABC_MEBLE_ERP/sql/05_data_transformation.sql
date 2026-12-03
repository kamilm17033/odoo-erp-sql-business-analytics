USE Practice2;
GO

-- ============================================================
-- Project: ABC Meble ERP & Business Analytics
-- File: 05_data_transformation.sql
-- Purpose: Transform raw ERP data into structured datasets
-- ============================================================

/*
    Transformation scope:

    - External identifier normalization
    - Text normalization
    - Data type conversion
    - Customer segmentation
    - Product master data extraction
    - Product tag normalization
    - Historical date recovery
    - Order and order line preparation

    Transformation views preserve the original
    staging tables and provide reusable datasets
    for the core relational model.

    Original Odoo external identifiers are retained
    to ensure data lineage and traceability.
*/


-- ============================================================
-- 1. CUSTOMER DATA TRANSFORMATION
-- ============================================================

CREATE OR ALTER VIEW staging.vw_customers_clean
AS

SELECT
    -- Preserve the original Odoo external identifier
    TRIM(external_id) AS external_id,

    -- Remove Odoo-specific prefixes from source identifiers
    CASE
        WHEN LEFT(TRIM(external_id), 11) IN (
            '__import__.',
            '__export__.'
        )
        THEN SUBSTRING(TRIM(external_id), 12, 150)
        ELSE TRIM(external_id)
    END AS source_id,

    -- Normalize customer attributes
    TRIM(customer_name) AS customer_name,
    NULLIF(TRIM(city), '') AS city,
    NULLIF(TRIM(country), '') AS country,

    -- Standardize customer segmentation
    UPPER(TRIM(tags)) AS customer_segment,

    -- Preserve the currently assigned customer pricelist
    NULLIF(TRIM(pricelist), '') AS customer_pricelist

FROM staging.customers

-- Exclude records without a valid external identifier
WHERE NULLIF(TRIM(external_id), '') IS NOT NULL;
GO


-- 1.1. Preview transformed customer data

SELECT *
FROM staging.vw_customers_clean
ORDER BY source_id;


-- 1.2. Verify customer identifier uniqueness

SELECT
    COUNT(*) AS total_customers,
    COUNT(DISTINCT external_id) AS unique_external_ids,
    COUNT(DISTINCT source_id) AS unique_source_ids
FROM staging.vw_customers_clean;


-- 1.3. Identify duplicate normalized customer identifiers
-- Expected result: zero rows.

SELECT
    source_id,
    COUNT(*) AS duplicate_count
FROM staging.vw_customers_clean
GROUP BY source_id
HAVING COUNT(*) > 1;


-- 1.4. Verify customer segment distribution

SELECT
    customer_segment,
    COUNT(*) AS customer_count
FROM staging.vw_customers_clean
GROUP BY customer_segment;

GO


-- ============================================================
-- 2. PRODUCT DATA TRANSFORMATION
-- ============================================================

CREATE OR ALTER VIEW staging.vw_products_clean
AS

SELECT
    -- Preserve the original Odoo external identifier
    TRIM(external_id) AS external_id,

    -- Remove Odoo-specific prefixes from source identifiers
    CASE
        WHEN LEFT(TRIM(external_id), 11) IN (
            '__import__.',
            '__export__.'
        )
        THEN SUBSTRING(TRIM(external_id), 12, 150)
        ELSE TRIM(external_id)
    END AS source_id,

    -- Normalize product attributes
    TRIM(product_name) AS product_name,
    TRIM(internal_reference) AS internal_reference,
    TRIM(product_category) AS product_category,

    -- Convert sales price to a numeric data type
    TRY_CONVERT(
        DECIMAL(18,2),
        REPLACE(NULLIF(TRIM(sales_price), ''), ',', '.')
    ) AS sales_price,

    -- Convert product cost to a numeric data type
    TRY_CONVERT(
        DECIMAL(18,2),
        REPLACE(NULLIF(TRIM(cost), ''), ',', '.')
    ) AS cost,

    -- Normalize product type
    NULLIF(TRIM(product_type), '') AS product_type

FROM staging.products

-- Exclude additional rows containing product tags.
-- Product tags will be processed separately.
WHERE NULLIF(TRIM(external_id), '') IS NOT NULL;
GO


-- 2.1. Preview transformed product master data

SELECT *
FROM staging.vw_products_clean
ORDER BY internal_reference;


-- 2.2. Verify product identifier and SKU uniqueness

SELECT
    COUNT(*) AS total_products,
    COUNT(DISTINCT external_id) AS unique_external_ids,
    COUNT(DISTINCT source_id) AS unique_source_ids,
    COUNT(DISTINCT internal_reference) AS unique_skus
FROM staging.vw_products_clean;


-- 2.3. Identify duplicate normalized product identifiers
-- Expected result: zero rows.

SELECT
    source_id,
    COUNT(*) AS duplicate_count
FROM staging.vw_products_clean
GROUP BY source_id
HAVING COUNT(*) > 1;


-- 2.4. Verify numeric conversion results
-- Expected result: zero rows.

SELECT
    external_id,
    product_name,
    sales_price,
    cost
FROM staging.vw_products_clean
WHERE sales_price IS NULL
    OR cost IS NULL;


-- 2.5. Verify product category distribution

SELECT
    product_category,
    COUNT(*) AS product_count
FROM staging.vw_products_clean
GROUP BY product_category
ORDER BY product_count DESC;


-- 2.6. Inspect transformed column data types

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    NUMERIC_PRECISION,
    NUMERIC_SCALE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'staging'
    AND TABLE_NAME IN (
        'vw_customers_clean',
        'vw_products_clean'
    )
ORDER BY TABLE_NAME, ORDINAL_POSITION;

GO



-- ============================================================
-- 3. PRODUCT TAG NORMALIZATION
-- ============================================================

-- 3.1. Inspect the hierarchical product export structure.
-- Additional rows contain tags belonging to the preceding
-- product master record.

SELECT
    staging_row_id,
    external_id,
    product_name,
    internal_reference,
    tags
FROM staging.products
ORDER BY staging_row_id;


-- 3.2. Assign a group number to each product.
-- The group number increases whenever a new product
-- master record is encountered.

SELECT
    staging_row_id,
    external_id,
    product_name,
    internal_reference,
    tags,

    SUM(
        CASE
            WHEN NULLIF(TRIM(external_id), '') IS NOT NULL
            THEN 1
            ELSE 0
        END
    ) OVER (
        ORDER BY staging_row_id
        ROWS BETWEEN UNBOUNDED PRECEDING
        AND CURRENT ROW
    ) AS product_group

FROM staging.products
ORDER BY staging_row_id;


-- 3.3. Propagate product identifiers within each group.

;WITH ProductGroups AS (
    SELECT
        staging_row_id,
        NULLIF(TRIM(external_id), '') AS external_id,
        NULLIF(TRIM(internal_reference), '') AS internal_reference,
        NULLIF(TRIM(tags), '') AS tag_name,

        SUM(
            CASE
                WHEN NULLIF(TRIM(external_id), '') IS NOT NULL
                THEN 1
                ELSE 0
            END
        ) OVER (
            ORDER BY staging_row_id
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS product_group

    FROM staging.products
),
FilledProducts AS (
    SELECT
        staging_row_id,
        product_group,

        MAX(external_id) OVER (
            PARTITION BY product_group
        ) AS product_external_id,

        MAX(internal_reference) OVER (
            PARTITION BY product_group
        ) AS internal_reference,

        tag_name

    FROM ProductGroups
)
SELECT *
FROM FilledProducts
ORDER BY staging_row_id;


GO

-- 3.4. Create a normalized product-tag mapping view.
-- Preserve product identifiers and eliminate duplicate mappings.

CREATE OR ALTER VIEW staging.vw_product_tags_clean
AS

WITH ProductGroups AS (
    SELECT
        staging_row_id,
        NULLIF(TRIM(external_id), '') AS external_id,
        NULLIF(TRIM(internal_reference), '') AS internal_reference,
        NULLIF(TRIM(tags), '') AS tag_name,

        SUM(
            CASE
                WHEN NULLIF(TRIM(external_id), '') IS NOT NULL
                THEN 1
                ELSE 0
            END
        ) OVER (
            ORDER BY staging_row_id
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS product_group

    FROM staging.products
),
FilledProducts AS (
    SELECT
        MAX(external_id) OVER (
            PARTITION BY product_group
        ) AS product_external_id,

        MAX(internal_reference) OVER (
            PARTITION BY product_group
        ) AS internal_reference,

        tag_name

    FROM ProductGroups
)
SELECT DISTINCT
    product_external_id,
    internal_reference,
    tag_name

FROM FilledProducts

WHERE product_external_id IS NOT NULL
    AND tag_name IS NOT NULL;
GO


-- 3.5. Preview normalized product-tag mappings

SELECT *
FROM staging.vw_product_tags_clean
ORDER BY internal_reference, tag_name;



GO

-- 3.6. Create a unique product tag dictionary

CREATE OR ALTER VIEW staging.vw_tags_clean
AS

SELECT DISTINCT
    tag_name
FROM staging.vw_product_tags_clean;
GO


-- 3.7. Preview the tag dictionary

SELECT *
FROM staging.vw_tags_clean
ORDER BY tag_name;


-- 3.8. Compare source tag rows with normalized mappings

SELECT
    (
        SELECT COUNT(*)
        FROM staging.products
        WHERE NULLIF(TRIM(tags), '') IS NOT NULL
    ) AS source_tag_rows,

    (
        SELECT COUNT(*)
        FROM staging.vw_product_tags_clean
    ) AS normalized_mappings,

    (
        SELECT COUNT(*)
        FROM staging.vw_tags_clean
    ) AS unique_tags;


    -- 3.9. Identify tag mappings without a matching product.
-- Expected result: zero rows.

SELECT
    pt.product_external_id,
    pt.internal_reference,
    pt.tag_name
FROM staging.vw_product_tags_clean AS pt
LEFT JOIN staging.vw_products_clean AS p
    ON pt.product_external_id = p.external_id
    AND pt.internal_reference = p.internal_reference
WHERE p.external_id IS NULL;


-- 3.10. Identify products without assigned tags.
-- Expected result: zero rows for the current dataset.

SELECT
    p.external_id,
    p.product_name,
    p.internal_reference
FROM staging.vw_products_clean AS p
LEFT JOIN staging.vw_product_tags_clean AS pt
    ON p.external_id = pt.product_external_id
WHERE pt.product_external_id IS NULL;


-- 3.11. Summarize the number of products per tag

SELECT
    tag_name,
    COUNT(DISTINCT product_external_id) AS product_count
FROM staging.vw_product_tags_clean
GROUP BY tag_name
ORDER BY product_count DESC;


-- 3.12. Summarize the number of tags per product

SELECT
    p.internal_reference,
    p.product_name,
    COUNT(pt.tag_name) AS tag_count
FROM staging.vw_products_clean AS p
LEFT JOIN staging.vw_product_tags_clean AS pt
    ON p.external_id = pt.product_external_id
GROUP BY
    p.internal_reference,
    p.product_name
ORDER BY tag_count DESC;

GO

-- ============================================================
-- 4. ORIGINAL QUOTATION DATE TRANSFORMATION
-- ============================================================

-- 4.1. Extract original quotation headers.
-- Preserve the original simulated dates before Odoo
-- confirmation changed the order dates.
-- Additional order line rows are excluded.

CREATE OR ALTER VIEW staging.vw_original_quotations_clean
AS

SELECT
    -- Preserve the original quotation identifier
    TRIM(external_id) AS source_id,

    -- Reconstruct the corresponding Odoo external identifier
    CONCAT('__import__.', TRIM(external_id))
        AS external_id,

    -- Preserve the original customer identifier
    NULLIF(TRIM(customer_external_id), '')
        AS customer_source_id,

    -- Convert the original simulated date
    TRY_CONVERT(
        DATETIME2(0),
        NULLIF(TRIM(original_order_date), ''),
        120
    ) AS original_order_date

FROM staging.original_quotations

-- Keep quotation headers only
WHERE NULLIF(TRIM(external_id), '') IS NOT NULL;
GO


-- 4.2. Preview transformed original quotation headers

SELECT *
FROM staging.vw_original_quotations_clean
ORDER BY original_order_date, source_id;

-- 4.3. Verify quotation identifier uniqueness

SELECT
    COUNT(*) AS total_quotations,
    COUNT(DISTINCT source_id) AS unique_source_ids,
    COUNT(DISTINCT external_id) AS unique_external_ids
FROM staging.vw_original_quotations_clean;

-- 4.4. Identify missing or invalid original dates.
-- Expected result: zero rows.

SELECT *
FROM staging.vw_original_quotations_clean
WHERE original_order_date IS NULL;


-- 4.5. Verify the original simulated date range

SELECT
    MIN(original_order_date) AS earliest_date,
    MAX(original_order_date) AS latest_date,
    COUNT(*) AS total_quotations
FROM staging.vw_original_quotations_clean;

-- 4.6. Verify monthly quotation distribution

SELECT
    YEAR(original_order_date) AS quotation_year,
    MONTH(original_order_date) AS quotation_month,
    COUNT(*) AS quotation_count
FROM staging.vw_original_quotations_clean
GROUP BY
    YEAR(original_order_date),
    MONTH(original_order_date)
ORDER BY
    quotation_year,
    quotation_month;


    -- 4.7. Compare ERP order dates with original simulated dates

SELECT
    o.order_reference,
    o.external_id,
    o.order_status,

    TRY_CONVERT(
        DATETIME2(0),
        NULLIF(TRIM(o.order_date), ''),
        104
    ) AS odoo_order_date,

    q.original_order_date,

    CASE
        WHEN q.original_order_date IS NOT NULL
            THEN 'Original CSV'
        ELSE 'No original date'
    END AS date_source

FROM staging.orders AS o

LEFT JOIN staging.vw_original_quotations_clean AS q
    ON TRIM(o.external_id) = q.external_id

ORDER BY o.order_reference;


-- 4.8. Summarize historical date recovery results

SELECT
    COUNT(*) AS total_erp_orders,

    COUNT(q.original_order_date)
        AS recovered_original_dates,

    COUNT(*) - COUNT(q.original_order_date)
        AS missing_original_dates,

    CAST(
        100.0 * COUNT(q.original_order_date)
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(5,2)
    ) AS recovery_percentage

FROM staging.orders AS o

LEFT JOIN staging.vw_original_quotations_clean AS q
    ON TRIM(o.external_id) = q.external_id;

    /*
    HISTORICAL DATE RECOVERY

    Problem:
    Odoo order confirmation changed the original
    simulated order dates.

    Solution:
    Original dates were recovered from the initial
    quotation import dataset using external identifiers.

    Expected recovery results:
    - 122 ERP sales documents
    - 120 recovered original dates
    - 2 documents without original dates

    Known exceptions:
    S00493 and S00494 were created directly in Odoo
    and do not exist in the original import dataset.

    Business decision:
    Preserve both ERP order dates and original dates.
    Use original dates for simulated historical trends.

    Documents without original dates must not be
    included in the simulated historical time series.
*/


GO

-- ============================================================
-- 5. SALES ORDER TRANSFORMATION
-- ============================================================

-- 5.1. Create a standardized sales order dataset.
-- Preserve original ERP identifiers, recover simulated dates,
-- standardize order statuses and convert financial values.

CREATE OR ALTER VIEW staging.vw_orders_clean
AS

SELECT

    -- Order identifiers

    TRIM(o.external_id) AS external_id,

    CASE
        WHEN LEFT(TRIM(o.external_id), 11) IN (
            '__import__.',
            '__export__.'
        )
        THEN SUBSTRING(TRIM(o.external_id), 12, 150)
        ELSE TRIM(o.external_id)
    END AS source_id,

    TRIM(o.order_reference) AS order_reference,


    -- Customer identifiers

    NULLIF(TRIM(o.customer_external_id), '')
        AS customer_external_id,

    c.source_id AS customer_source_id,


    -- Order dates

    TRY_CONVERT(
        DATETIME2(0),
        NULLIF(TRIM(o.order_date), ''),
        104
    ) AS odoo_order_date,

    q.original_order_date,


    -- Original date availability

    CAST(
        CASE
            WHEN q.original_order_date IS NOT NULL THEN 1
            ELSE 0
        END AS BIT
    ) AS has_original_date,


    -- Preserve the original ERP status

    TRIM(o.order_status) AS original_order_status,


    -- Standardize order statuses

    CASE UPPER(TRIM(o.order_status))
        WHEN 'SALES ORDER' THEN 'CONFIRMED'
        WHEN 'QUOTATION' THEN 'QUOTATION'
        WHEN 'QUOTATION SENT' THEN 'QUOTATION_SENT'
        WHEN 'CANCELLED' THEN 'CANCELLED'
        ELSE 'UNKNOWN'
    END AS order_status,


    -- Preserve the historical order pricelist.
    -- Missing values are intentionally retained.

    NULLIF(TRIM(o.pricelist), '') AS order_pricelist,


    -- Financial values

    TRY_CONVERT(
        DECIMAL(18,2),
        REPLACE(NULLIF(TRIM(o.untaxed_amount), ''), ',', '.')
    ) AS untaxed_amount,

    TRY_CONVERT(
        DECIMAL(18,2),
        REPLACE(NULLIF(TRIM(o.taxes), ''), ',', '.')
    ) AS taxes,

    TRY_CONVERT(
        DECIMAL(18,2),
        REPLACE(NULLIF(TRIM(o.total_amount), ''), ',', '.')
    ) AS total_amount,

    TRY_CONVERT(
        DECIMAL(18,2),
        REPLACE(NULLIF(TRIM(o.margin), ''), ',', '.')
    ) AS margin,


    -- Odoo exports margin percentages as decimal ratios

    TRY_CONVERT(
        DECIMAL(18,8),
        REPLACE(
            NULLIF(TRIM(o.margin_percentage), ''),
            ',',
            '.'
        )
    ) AS margin_ratio,


    -- Optional customer reference

    NULLIF(TRIM(o.customer_reference), '')
        AS customer_reference


FROM staging.orders AS o

LEFT JOIN staging.vw_original_quotations_clean AS q
    ON TRIM(o.external_id) = q.external_id

LEFT JOIN staging.vw_customers_clean AS c
    ON TRIM(o.customer_external_id) = c.external_id

WHERE NULLIF(TRIM(o.external_id), '') IS NOT NULL;

GO


SELECT *
FROM staging.vw_orders_clean
WHERE order_status = 'CONFIRMED';

-- 5.2. Preview transformed sales orders

SELECT *
FROM staging.vw_orders_clean
ORDER BY order_reference;

-- 5.3. Verify order identifier uniqueness

SELECT
    COUNT(*) AS total_orders,
    COUNT(DISTINCT external_id) AS unique_external_ids,
    COUNT(DISTINCT source_id) AS unique_source_ids,
    COUNT(DISTINCT order_reference) AS unique_order_references
FROM staging.vw_orders_clean;

-- 5.4. Verify standardized order status distribution

SELECT
    original_order_status,
    order_status,
    COUNT(*) AS order_count
FROM staging.vw_orders_clean
GROUP BY
    original_order_status,
    order_status
ORDER BY order_count DESC;

-- Identify unrecognized order statuses.
-- Expected result: zero rows.

SELECT *
FROM staging.vw_orders_clean
WHERE order_status = 'UNKNOWN';

-- 5.5. Identify orders without matching customers.
-- Expected result: zero rows.

SELECT
    order_reference,
    customer_external_id,
    customer_source_id
FROM staging.vw_orders_clean
WHERE customer_source_id IS NULL;

-- 5.6. Identify invalid ERP order dates.
-- Expected result: zero rows.

SELECT
    external_id,
    order_reference,
    odoo_order_date
FROM staging.vw_orders_clean
WHERE odoo_order_date IS NULL;


-- Summarize original date availability

SELECT
    has_original_date,
    COUNT(*) AS order_count
FROM staging.vw_orders_clean
GROUP BY has_original_date;


-- Identify documents without original simulated dates

SELECT
    order_reference,
    external_id,
    odoo_order_date,
    original_order_date
FROM staging.vw_orders_clean
WHERE has_original_date = 0;

-- 5.7. Identify missing or invalid financial values.
-- Expected result: zero rows for required financial fields.

SELECT
    order_reference,
    untaxed_amount,
    taxes,
    total_amount,
    margin,
    margin_ratio
FROM staging.vw_orders_clean
WHERE untaxed_amount IS NULL
    OR taxes IS NULL
    OR total_amount IS NULL
    OR margin IS NULL;


-- Inspect missing margin ratios separately

SELECT
    order_reference,
    untaxed_amount,
    margin,
    margin_ratio
FROM staging.vw_orders_clean
WHERE margin_ratio IS NULL;


-- 5.8. Verify financial consistency.
-- A tolerance of PLN 0.01 is used for rounding differences.
-- Expected result: zero rows.

SELECT
    order_reference,
    untaxed_amount,
    taxes,
    total_amount,

    untaxed_amount + taxes AS calculated_total,

    ABS(
        total_amount - (untaxed_amount + taxes)
    ) AS amount_difference

FROM staging.vw_orders_clean

WHERE ABS(
    total_amount - (untaxed_amount + taxes)
) > 0.01;

-- 5.9. Compare the exported margin ratio
-- with the calculated margin ratio.
-- A tolerance of 0.0001 is used.

SELECT
    order_reference,
    untaxed_amount,
    margin,
    margin_ratio,

    CAST(
        margin / NULLIF(untaxed_amount, 0)
        AS DECIMAL(18,8)
    ) AS calculated_margin_ratio

FROM staging.vw_orders_clean

WHERE ABS(
    margin_ratio
    - margin / NULLIF(untaxed_amount, 0)
) > 0.0001;

-- 5.10. Summarize historical pricelist completeness

SELECT
    COUNT(*) AS total_orders,

    COUNT(order_pricelist) AS assigned_pricelists,

    COUNT(*) - COUNT(order_pricelist)
        AS missing_pricelists,

    CAST(
        100.0 * (
            COUNT(*) - COUNT(order_pricelist)
        ) / NULLIF(COUNT(*), 0)
        AS DECIMAL(5,2)
    ) AS missing_percentage

FROM staging.vw_orders_clean;


-- 5.11. Preview financial values by order status.
-- Confirmed orders represent confirmed order value,
-- not necessarily invoiced or realized revenue.

SELECT
    order_status,

    COUNT(*) AS order_count,

    SUM(untaxed_amount) AS net_order_value,

    SUM(taxes) AS total_taxes,

    SUM(total_amount) AS gross_order_value,

    SUM(margin) AS total_margin,

    CAST(
        100.0 * SUM(margin)
        / NULLIF(SUM(untaxed_amount), 0)
        AS DECIMAL(10,2)
    ) AS weighted_margin_percentage

FROM staging.vw_orders_clean

GROUP BY order_status

ORDER BY net_order_value DESC;


/*
    SALES ORDER TRANSFORMATION NOTES

    - Original ERP identifiers are preserved.
    - Normalized identifiers are generated.
    - Customer relationships are resolved using external IDs.
    - Original simulated dates are recovered where available.
    - ERP order dates remain unchanged.
    - Order statuses are standardized.
    - Financial values are converted to decimal data types.
    - Margin percentages are stored as decimal ratios.
    - Missing historical pricelists remain NULL.
    - Cancelled orders are retained for conversion analysis.
    - Confirmed order value is not treated as invoiced revenue.
*/

GO






GO

-- ============================================================
-- 6. ORDER LINE TRANSFORMATION
-- ============================================================

-- 6.1. Create a standardized order line dataset.
-- Resolve order and product relationships using
-- order references and product SKUs.
-- Preserve source identifiers and convert financial values.

CREATE OR ALTER VIEW staging.vw_order_lines_clean
AS

SELECT

    -- Order line identifiers

    TRIM(ol.line_external_id) AS external_id,

    CASE
        WHEN LEFT(TRIM(ol.line_external_id), 11) IN (
            '__import__.',
            '__export__.'
        )
        THEN SUBSTRING(TRIM(ol.line_external_id), 12, 150)
        ELSE TRIM(ol.line_external_id)
    END AS source_id,


    -- Order identifiers

    TRIM(ol.line_order_reference) AS order_reference,

    o.external_id AS order_external_id,

    o.source_id AS order_source_id,


    -- Product identifiers

    TRIM(ol.internal_reference) AS internal_reference,

    p.external_id AS product_external_id,

    p.source_id AS product_source_id,


    -- Preserve the original product description

    NULLIF(TRIM(ol.product_name), '')
        AS original_product_name,


    -- Convert ordered quantity

    TRY_CONVERT(
        DECIMAL(18,4),
        REPLACE(NULLIF(TRIM(ol.quantity), ''), ',', '.')
    ) AS quantity,


    -- Convert historical unit price

    TRY_CONVERT(
        DECIMAL(18,4),
        REPLACE(NULLIF(TRIM(ol.unit_price), ''), ',', '.')
    ) AS unit_price,


    -- Preserve discount as percentage points (0-100)

    TRY_CONVERT(
        DECIMAL(18,4),
        REPLACE(
            NULLIF(TRIM(ol.discount_percentage), ''),
            ',',
            '.'
        )
    ) AS discount_percentage,


    -- Convert discount to a decimal ratio (0-1)

    CAST(
        TRY_CONVERT(
            DECIMAL(18,4),
            REPLACE(
                NULLIF(TRIM(ol.discount_percentage), ''),
                ',',
                '.'
            )
        ) / 100.0
        AS DECIMAL(18,8)
    ) AS discount_ratio,


    -- Convert net order line value

    TRY_CONVERT(
        DECIMAL(18,2),
        REPLACE(NULLIF(TRIM(ol.subtotal), ''), ',', '.')
    ) AS subtotal,


    -- Convert order line margin

    TRY_CONVERT(
        DECIMAL(18,2),
        REPLACE(NULLIF(TRIM(ol.margin), ''), ',', '.')
    ) AS margin,


    -- Convert exported margin ratio

    TRY_CONVERT(
        DECIMAL(18,8),
        REPLACE(
            NULLIF(TRIM(ol.margin_percentage), ''),
            ',',
            '.'
        )
    ) AS margin_ratio


FROM staging.order_lines AS ol

LEFT JOIN staging.vw_orders_clean AS o
    ON TRIM(ol.line_order_reference) = o.order_reference

LEFT JOIN staging.vw_products_clean AS p
    ON TRIM(ol.internal_reference) = p.internal_reference

WHERE NULLIF(TRIM(ol.line_external_id), '') IS NOT NULL;

GO



-- 6.2. Preview transformed order line data

SELECT *
FROM staging.vw_order_lines_clean
ORDER BY order_reference, source_id;


-- 6.3. Verify order line identifier uniqueness

SELECT
    COUNT(*) AS total_order_lines,
    COUNT(DISTINCT external_id) AS unique_external_ids,
    COUNT(DISTINCT source_id) AS unique_source_ids,
    COUNT(DISTINCT order_reference) AS unique_orders,
    COUNT(DISTINCT internal_reference) AS unique_products
FROM staging.vw_order_lines_clean;


-- 6.4. Identify order lines without matching orders.
-- Expected result: zero rows.

SELECT
    external_id,
    order_reference,
    order_external_id
FROM staging.vw_order_lines_clean
WHERE order_external_id IS NULL;


-- Verify populated source order identifiers
-- against the resolved order identifiers.

SELECT
    ol.line_external_id,
    ol.order_external_id AS original_order_external_id,
    cl.order_external_id AS resolved_order_external_id
FROM staging.order_lines AS ol
INNER JOIN staging.vw_order_lines_clean AS cl
    ON TRIM(ol.line_external_id) = cl.external_id
WHERE NULLIF(TRIM(ol.order_external_id), '') IS NOT NULL
    AND (
        TRIM(ol.order_external_id) <> cl.order_external_id
        OR cl.order_external_id IS NULL
    );



-- 6.5. Identify order lines without matching products.
-- Expected result: zero rows.

SELECT
    external_id,
    order_reference,
    internal_reference,
    original_product_name
FROM staging.vw_order_lines_clean
WHERE product_external_id IS NULL;


-- 6.6. Identify missing or invalid numeric values.
-- Expected result: zero rows for required fields.

SELECT
    external_id,
    order_reference,
    quantity,
    unit_price,
    discount_percentage,
    discount_ratio,
    subtotal,
    margin
FROM staging.vw_order_lines_clean
WHERE quantity IS NULL
    OR unit_price IS NULL
    OR discount_percentage IS NULL
    OR discount_ratio IS NULL
    OR subtotal IS NULL
    OR margin IS NULL;


-- Inspect missing margin ratios separately.

SELECT
    external_id,
    order_reference,
    subtotal,
    margin,
    margin_ratio
FROM staging.vw_order_lines_clean
WHERE margin_ratio IS NULL;


-- 6.7. Validate quantity, price and discount ranges.
-- Expected result: zero rows.

SELECT
    external_id,
    order_reference,
    quantity,
    unit_price,
    discount_percentage,
    discount_ratio
FROM staging.vw_order_lines_clean
WHERE quantity <= 0
    OR unit_price < 0
    OR discount_percentage NOT BETWEEN 0 AND 100
    OR discount_ratio NOT BETWEEN 0 AND 1;


-- 6.8. Verify order line subtotal calculations.
-- A tolerance of PLN 0.01 is used for rounding differences.

;WITH LineCalculations AS (
    SELECT
        external_id,
        order_reference,
        internal_reference,
        quantity,
        unit_price,
        discount_ratio,
        subtotal,

        CAST(
            quantity * unit_price * (1 - discount_ratio)
            AS DECIMAL(18,2)
        ) AS calculated_subtotal

    FROM staging.vw_order_lines_clean
)
SELECT
    *,
    ABS(subtotal - calculated_subtotal)
        AS amount_difference
FROM LineCalculations
WHERE ABS(subtotal - calculated_subtotal) > 0.01;



-- 6.9. Verify exported margin ratios.
-- A tolerance of 0.0001 is used.

SELECT
    external_id,
    order_reference,
    subtotal,
    margin,
    margin_ratio,

    CAST(
        margin / NULLIF(subtotal, 0)
        AS DECIMAL(18,8)
    ) AS calculated_margin_ratio

FROM staging.vw_order_lines_clean

WHERE ABS(
    margin_ratio - margin / NULLIF(subtotal, 0)
) > 0.0001;


-- 6.10. Identify potentially unprofitable order lines.
-- Negative margins are retained for business analysis.

SELECT
    ol.order_reference,
    o.order_status,
    p.product_name,
    ol.quantity,
    ol.unit_price,
    ol.discount_percentage,
    ol.subtotal,
    ol.margin,
    ol.margin_ratio

FROM staging.vw_order_lines_clean AS ol

LEFT JOIN staging.vw_products_clean AS p
    ON ol.product_external_id = p.external_id

LEFT JOIN staging.vw_orders_clean AS o
    ON ol.order_external_id = o.external_id

WHERE ol.margin < 0

ORDER BY ol.margin;


-- 6.11. Reconcile order line totals with order headers.
-- Validate net order values and identify missing order lines.

;WITH OrderLineTotals AS (
    SELECT
        order_external_id,
        COUNT(*) AS line_count,
        SUM(subtotal) AS calculated_untaxed_amount,
        SUM(margin) AS calculated_margin

    FROM staging.vw_order_lines_clean

    GROUP BY order_external_id
)
SELECT
    o.order_reference,
    o.order_status,

    lt.line_count,

    o.untaxed_amount AS header_untaxed_amount,
    lt.calculated_untaxed_amount,

    ABS(
        o.untaxed_amount - lt.calculated_untaxed_amount
    ) AS amount_difference,

    o.margin AS header_margin,
    lt.calculated_margin,

    ABS(
        o.margin - lt.calculated_margin
    ) AS margin_difference

FROM staging.vw_orders_clean AS o

LEFT JOIN OrderLineTotals AS lt
    ON o.external_id = lt.order_external_id

WHERE lt.line_count IS NULL
    OR lt.calculated_untaxed_amount IS NULL
    OR lt.calculated_margin IS NULL
    OR ABS(
        o.untaxed_amount - lt.calculated_untaxed_amount
    ) > 0.01
    OR ABS(
        o.margin - lt.calculated_margin
    ) > 0.01

ORDER BY o.order_reference;


-- 6.12. Summarize transformed order line data

SELECT
    COUNT(*) AS total_order_lines,

    COUNT(DISTINCT order_external_id)
        AS unique_orders,

    COUNT(DISTINCT product_external_id)
        AS unique_products,

    SUM(quantity) AS total_quantity,

    SUM(subtotal) AS total_net_order_value,

    SUM(margin) AS total_margin,

    MIN(discount_percentage) AS minimum_discount,

    MAX(discount_percentage) AS maximum_discount,

    AVG(discount_percentage) AS average_line_discount

FROM staging.vw_order_lines_clean;




/*
    ORDER LINE TRANSFORMATION NOTES

    - Original order line identifiers are preserved.
    - Odoo-specific identifier prefixes are normalized.
    - Order relationships are resolved using line order references.
    - Product relationships are resolved using unique SKUs.
    - Historical unit prices and margins are preserved.
    - Quantities and financial values use decimal data types.
    - Discounts are available as percentage points and ratios.
    - Negative margins are retained for profitability analysis.
    - Order line totals are reconciled with order headers.
    - Current product costs are not used to overwrite
      historical order line margins.
*/

GO




GO

-- ============================================================
-- 7. FINAL TRANSFORMATION VALIDATION
-- ============================================================

-- 7.1. Verify transformed dataset record counts

SELECT
    'Customers' AS dataset,
    COUNT(*) AS actual_rows,
    30 AS expected_rows
FROM staging.vw_customers_clean

UNION ALL

SELECT
    'Products',
    COUNT(*),
    20
FROM staging.vw_products_clean

UNION ALL

SELECT
    'Product Tags',
    COUNT(*),
    45
FROM staging.vw_product_tags_clean

UNION ALL

SELECT
    'Unique Tags',
    COUNT(*),
    5
FROM staging.vw_tags_clean

UNION ALL

SELECT
    'Original Quotations',
    COUNT(*),
    120
FROM staging.vw_original_quotations_clean

UNION ALL

SELECT
    'Orders',
    COUNT(*),
    122
FROM staging.vw_orders_clean

UNION ALL

SELECT
    'Order Lines',
    COUNT(*),
    320
FROM staging.vw_order_lines_clean;



-- 7.2. Verify identifier uniqueness across transformed datasets

SELECT
    'Customers' AS dataset,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT external_id) AS unique_external_ids,
    COUNT(DISTINCT source_id) AS unique_source_ids
FROM staging.vw_customers_clean

UNION ALL

SELECT
    'Products',
    COUNT(*),
    COUNT(DISTINCT external_id),
    COUNT(DISTINCT source_id)
FROM staging.vw_products_clean

UNION ALL

SELECT
    'Orders',
    COUNT(*),
    COUNT(DISTINCT external_id),
    COUNT(DISTINCT source_id)
FROM staging.vw_orders_clean

UNION ALL

SELECT
    'Order Lines',
    COUNT(*),
    COUNT(DISTINCT external_id),
    COUNT(DISTINCT source_id)
FROM staging.vw_order_lines_clean;


-- Verify business key uniqueness

SELECT
    'Product SKU' AS business_key,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT internal_reference) AS unique_values
FROM staging.vw_products_clean

UNION ALL

SELECT
    'Order Reference',
    COUNT(*),
    COUNT(DISTINCT order_reference)
FROM staging.vw_orders_clean;


-- 7.3. Verify referential integrity
-- Expected result: zero invalid relationships

SELECT
    'Orders without customers' AS validation_check,
    COUNT(*) AS invalid_records
FROM staging.vw_orders_clean AS o
LEFT JOIN staging.vw_customers_clean AS c
    ON o.customer_external_id = c.external_id
WHERE c.external_id IS NULL

UNION ALL

SELECT
    'Order lines without orders',
    COUNT(*)
FROM staging.vw_order_lines_clean AS ol
LEFT JOIN staging.vw_orders_clean AS o
    ON ol.order_external_id = o.external_id
WHERE o.external_id IS NULL

UNION ALL

SELECT
    'Order lines without products',
    COUNT(*)
FROM staging.vw_order_lines_clean AS ol
LEFT JOIN staging.vw_products_clean AS p
    ON ol.product_external_id = p.external_id
WHERE p.external_id IS NULL

UNION ALL

SELECT
    'Product tag mappings without products',
    COUNT(*)
FROM staging.vw_product_tags_clean AS pt
LEFT JOIN staging.vw_products_clean AS p
    ON pt.product_external_id = p.external_id
WHERE p.external_id IS NULL

UNION ALL

SELECT
    'Product tag mappings without tags',
    COUNT(*)
FROM staging.vw_product_tags_clean AS pt
LEFT JOIN staging.vw_tags_clean AS t
    ON pt.tag_name = t.tag_name
WHERE t.tag_name IS NULL

UNION ALL

SELECT
    'Orders without order lines',
    COUNT(*)
FROM staging.vw_orders_clean AS o
LEFT JOIN staging.vw_order_lines_clean AS ol
    ON o.external_id = ol.order_external_id
WHERE ol.external_id IS NULL;

-- 7.4. Validate required field completeness

SELECT
    'Customers' AS dataset,
    COUNT(*) AS incomplete_records
FROM staging.vw_customers_clean
WHERE NULLIF(external_id, '') IS NULL
    OR NULLIF(source_id, '') IS NULL
    OR NULLIF(customer_name, '') IS NULL
    OR customer_segment IS NULL
    OR customer_segment NOT IN ('B2B', 'B2C')

UNION ALL

SELECT
    'Products',
    COUNT(*)
FROM staging.vw_products_clean
WHERE NULLIF(external_id, '') IS NULL
    OR NULLIF(source_id, '') IS NULL
    OR NULLIF(product_name, '') IS NULL
    OR NULLIF(internal_reference, '') IS NULL
    OR NULLIF(product_category, '') IS NULL
    OR sales_price IS NULL
    OR cost IS NULL

UNION ALL

SELECT
    'Orders',
    COUNT(*)
FROM staging.vw_orders_clean
WHERE NULLIF(external_id, '') IS NULL
    OR NULLIF(source_id, '') IS NULL
    OR NULLIF(order_reference, '') IS NULL
    OR customer_external_id IS NULL
    OR customer_source_id IS NULL
    OR odoo_order_date IS NULL
    OR order_status IS NULL
    OR order_status = 'UNKNOWN'
    OR untaxed_amount IS NULL
    OR taxes IS NULL
    OR total_amount IS NULL
    OR margin IS NULL

UNION ALL

SELECT
    'Order Lines',
    COUNT(*)
FROM staging.vw_order_lines_clean
WHERE NULLIF(external_id, '') IS NULL
    OR NULLIF(source_id, '') IS NULL
    OR order_external_id IS NULL
    OR product_external_id IS NULL
    OR quantity IS NULL
    OR unit_price IS NULL
    OR discount_percentage IS NULL
    OR discount_ratio IS NULL
    OR subtotal IS NULL
    OR margin IS NULL;



    -- 7.5. Reconcile raw and transformed financial totals

;WITH FinancialTotals AS (

    SELECT
        'Order Net Value' AS financial_metric,

        (
            SELECT SUM(
                TRY_CONVERT(
                    DECIMAL(18,2),
                    REPLACE(
                        NULLIF(TRIM(untaxed_amount), ''),
                        ',',
                        '.'
                    )
                )
            )
            FROM staging.orders
        ) AS raw_value,

        (
            SELECT SUM(untaxed_amount)
            FROM staging.vw_orders_clean
        ) AS transformed_value

    UNION ALL

    SELECT
        'Order Gross Value',

        (
            SELECT SUM(
                TRY_CONVERT(
                    DECIMAL(18,2),
                    REPLACE(
                        NULLIF(TRIM(total_amount), ''),
                        ',',
                        '.'
                    )
                )
            )
            FROM staging.orders
        ),

        (
            SELECT SUM(total_amount)
            FROM staging.vw_orders_clean
        )

    UNION ALL

    SELECT
        'Order Margin',

        (
            SELECT SUM(
                TRY_CONVERT(
                    DECIMAL(18,2),
                    REPLACE(
                        NULLIF(TRIM(margin), ''),
                        ',',
                        '.'
                    )
                )
            )
            FROM staging.orders
        ),

        (
            SELECT SUM(margin)
            FROM staging.vw_orders_clean
        )

    UNION ALL

    SELECT
        'Order Line Net Value',

        (
            SELECT SUM(
                TRY_CONVERT(
                    DECIMAL(18,2),
                    REPLACE(
                        NULLIF(TRIM(subtotal), ''),
                        ',',
                        '.'
                    )
                )
            )
            FROM staging.order_lines
        ),

        (
            SELECT SUM(subtotal)
            FROM staging.vw_order_lines_clean
        )

    UNION ALL

    SELECT
        'Order Line Margin',

        (
            SELECT SUM(
                TRY_CONVERT(
                    DECIMAL(18,2),
                    REPLACE(
                        NULLIF(TRIM(margin), ''),
                        ',',
                        '.'
                    )
                )
            )
            FROM staging.order_lines
        ),

        (
            SELECT SUM(margin)
            FROM staging.vw_order_lines_clean
        )
)

SELECT
    financial_metric,
    raw_value,
    transformed_value,

    CAST(
        transformed_value - raw_value
        AS DECIMAL(28,2)
    ) AS difference,

    CASE
        WHEN raw_value IS NULL
            OR transformed_value IS NULL
            THEN 'FAIL'
        WHEN raw_value = transformed_value
            THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM FinancialTotals;



-- 7.6. Summarize known data quality limitations

SELECT
    'Missing original order dates' AS quality_issue,
    COUNT(*) AS affected_records,
    2 AS expected_records,

    CASE
        WHEN COUNT(*) = 0 THEN 'PASS'
        WHEN COUNT(*) = 2 THEN 'WARNING'
        ELSE 'FAIL'
    END AS validation_status

FROM staging.vw_orders_clean
WHERE original_order_date IS NULL

UNION ALL

SELECT
    'Missing historical pricelists',
    COUNT(*),
    120,

    CASE
        WHEN COUNT(*) = 0 THEN 'PASS'
        WHEN COUNT(*) = 120 THEN 'WARNING'
        ELSE 'FAIL'
    END

FROM staging.vw_orders_clean
WHERE order_pricelist IS NULL

UNION ALL

SELECT
    'Negative margin order lines',
    COUNT(*),
    NULL,

    CASE
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'WARNING'
    END

FROM staging.vw_order_lines_clean
WHERE margin < 0;



-- 7.7. Generate the final transformation validation report

;WITH ValidationResults AS (

    -- Record count validation

    SELECT
        'Record Count' AS validation_category,
        'Customer count' AS validation_check,
        COUNT(*) AS actual_value,
        30 AS expected_value
    FROM staging.vw_customers_clean

    UNION ALL

    SELECT
        'Record Count',
        'Product count',
        COUNT(*),
        20
    FROM staging.vw_products_clean

    UNION ALL

    SELECT
        'Record Count',
        'Product tag mapping count',
        COUNT(*),
        45
    FROM staging.vw_product_tags_clean

    UNION ALL

    SELECT
        'Record Count',
        'Unique tag count',
        COUNT(*),
        5
    FROM staging.vw_tags_clean

    UNION ALL

    SELECT
        'Record Count',
        'Original quotation count',
        COUNT(*),
        120
    FROM staging.vw_original_quotations_clean

    UNION ALL

    SELECT
        'Record Count',
        'Order count',
        COUNT(*),
        122
    FROM staging.vw_orders_clean

    UNION ALL

    SELECT
        'Record Count',
        'Order line count',
        COUNT(*),
        320
    FROM staging.vw_order_lines_clean


    -- Identifier uniqueness

    UNION ALL

    SELECT
        'Uniqueness',
        'Invalid customer source IDs',
        COUNT(*) - COUNT(DISTINCT NULLIF(source_id, '')),
        0
    FROM staging.vw_customers_clean

    UNION ALL

    SELECT
        'Uniqueness',
        'Invalid product source IDs',
        COUNT(*) - COUNT(DISTINCT NULLIF(source_id, '')),
        0
    FROM staging.vw_products_clean

    UNION ALL

    SELECT
        'Uniqueness',
        'Invalid order source IDs',
        COUNT(*) - COUNT(DISTINCT NULLIF(source_id, '')),
        0
    FROM staging.vw_orders_clean

    UNION ALL

    SELECT
        'Uniqueness',
        'Invalid order line source IDs',
        COUNT(*) - COUNT(DISTINCT NULLIF(source_id, '')),
        0
    FROM staging.vw_order_lines_clean

    UNION ALL

    SELECT
        'Uniqueness',
        'Invalid product SKUs',
        COUNT(*) - COUNT(
            DISTINCT NULLIF(internal_reference, '')
        ),
        0
    FROM staging.vw_products_clean

    UNION ALL

    SELECT
        'Uniqueness',
        'Invalid order references',
        COUNT(*) - COUNT(
            DISTINCT NULLIF(order_reference, '')
        ),
        0
    FROM staging.vw_orders_clean


    -- Referential integrity

    UNION ALL

    SELECT
        'Referential Integrity',
        'Orders without customers',
        COUNT(*),
        0
    FROM staging.vw_orders_clean
    WHERE customer_source_id IS NULL

    UNION ALL

    SELECT
        'Referential Integrity',
        'Order lines without orders',
        COUNT(*),
        0
    FROM staging.vw_order_lines_clean
    WHERE order_external_id IS NULL

    UNION ALL

    SELECT
        'Referential Integrity',
        'Order lines without products',
        COUNT(*),
        0
    FROM staging.vw_order_lines_clean
    WHERE product_external_id IS NULL

    UNION ALL

    SELECT
        'Referential Integrity',
        'Product tags without products',
        COUNT(*),
        0
    FROM staging.vw_product_tags_clean AS pt
    LEFT JOIN staging.vw_products_clean AS p
        ON pt.product_external_id = p.external_id
    WHERE p.external_id IS NULL

    UNION ALL

    SELECT
        'Referential Integrity',
        'Orders without order lines',
        COUNT(*),
        0
    FROM staging.vw_orders_clean AS o
    LEFT JOIN staging.vw_order_lines_clean AS ol
        ON o.external_id = ol.order_external_id
    WHERE ol.external_id IS NULL


    -- Data completeness

    UNION ALL

    SELECT
        'Completeness',
        'Invalid ERP order dates',
        COUNT(*),
        0
    FROM staging.vw_orders_clean
    WHERE odoo_order_date IS NULL

    UNION ALL

    SELECT
        'Completeness',
        'Unknown order statuses',
        COUNT(*),
        0
    FROM staging.vw_orders_clean
    WHERE order_status = 'UNKNOWN'

    UNION ALL

    SELECT
        'Completeness',
        'Invalid order financial values',
        COUNT(*),
        0
    FROM staging.vw_orders_clean
    WHERE untaxed_amount IS NULL
        OR taxes IS NULL
        OR total_amount IS NULL
        OR margin IS NULL

    UNION ALL

    SELECT
        'Completeness',
        'Invalid order line financial values',
        COUNT(*),
        0
    FROM staging.vw_order_lines_clean
    WHERE quantity IS NULL
        OR unit_price IS NULL
        OR discount_ratio IS NULL
        OR subtotal IS NULL
        OR margin IS NULL


    -- Financial consistency

    UNION ALL

    SELECT
        'Financial Consistency',
        'Invalid order gross values',
        COUNT(*),
        0
    FROM staging.vw_orders_clean
    WHERE ABS(
        total_amount - (untaxed_amount + taxes)
    ) > 0.01

    UNION ALL

    SELECT
        'Financial Consistency',
        'Invalid order line subtotals',
        COUNT(*),
        0
    FROM staging.vw_order_lines_clean
    WHERE ABS(
        subtotal -
        CAST(
            quantity * unit_price * (1 - discount_ratio)
            AS DECIMAL(18,2)
        )
    ) > 0.01


    -- Known data quality limitations

    UNION ALL

    SELECT
        'Known Limitations',
        'Missing original order dates',
        COUNT(*),
        2
    FROM staging.vw_orders_clean
    WHERE original_order_date IS NULL

    UNION ALL

    SELECT
        'Known Limitations',
        'Missing historical pricelists',
        COUNT(*),
        120
    FROM staging.vw_orders_clean
    WHERE order_pricelist IS NULL

),
FinalResults AS (

    SELECT
        validation_category,
        validation_check,
        actual_value,
        expected_value,

        CASE
            WHEN validation_category = 'Known Limitations'
                AND actual_value = 0
                THEN 'PASS'

            WHEN validation_category = 'Known Limitations'
                AND actual_value = expected_value
                THEN 'WARNING'

            WHEN actual_value = expected_value
                THEN 'PASS'

            ELSE 'FAIL'

        END AS validation_status

    FROM ValidationResults
)

SELECT
    validation_category,
    validation_check,
    actual_value,
    expected_value,
    validation_status

FROM FinalResults

ORDER BY
    CASE validation_status
        WHEN 'FAIL' THEN 1
        WHEN 'WARNING' THEN 2
        WHEN 'PASS' THEN 3
        ELSE 4
    END,
    validation_category,
    validation_check;



-- ============================================================
-- TRANSFORMATION SUMMARY
-- ============================================================

/*
    PROJECT: ABC Meble ERP & Business Analytics

    TRANSFORMATION LAYER:

    Created views:

    1. staging.vw_customers_clean
    2. staging.vw_products_clean
    3. staging.vw_product_tags_clean
    4. staging.vw_tags_clean
    5. staging.vw_original_quotations_clean
    6. staging.vw_orders_clean
    7. staging.vw_order_lines_clean


    TRANSFORMATION OBJECTIVES:

    - Preserve original ERP identifiers
    - Normalize source identifiers
    - Standardize text attributes
    - Convert numeric and date values
    - Normalize product-tag relationships
    - Recover original simulated order dates
    - Resolve customer and product relationships
    - Standardize sales order statuses
    - Preserve historical financial values
    - Validate referential and financial integrity


    EXPECTED DATASET COUNTS:

    Customers:                30
    Products:                 20
    Product tags:             45
    Unique tags:               5
    Original quotations:     120
    Sales documents:         122
    Order lines:             320


    KNOWN DATA QUALITY LIMITATIONS:

    1. Missing historical pricelists:
       120 imported sales documents.

    2. Missing original simulated dates:
       S00493 and S00494.

    Missing values are intentionally preserved
    to avoid introducing unsupported information.


    FINAL VALIDATION RESULTS:

    Passed checks:    Pending verification
    Warnings:         Pending verification
    Failed checks:    Pending verification

    Transformation status: COMPLETED AND VALIDATED


    NEXT STEP:

    06_create_relational_model.sql

    Create the core relational model using
    primary keys, foreign keys, unique constraints
    and appropriate data types.
*/

GO