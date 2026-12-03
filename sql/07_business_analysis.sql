USE Practice2;
GO

-- ============================================================
-- PROJECT: ABC Meble ERP & Business Analytics
-- FILE: 07_business_analysis.sql
-- DATABASE: Microsoft SQL Server
-- ============================================================

/*
    PURPOSE:

    Analyze sales performance, customer segments,
    product performance, profitability and discounts
    using the normalized core relational model.

    PREREQUISITES:

    Complete 06_create_relational_model.sql
    before executing this script.

    ANALYTICAL ASSUMPTIONS:

    - All business data is synthetic.
    - Confirmed order value is not invoiced revenue.
    - Sales performance includes confirmed orders only.
    - Quotation analysis includes all document statuses.
    - Simulated time trends use original_order_date only.
    - Financial values are expressed in PLN.
    - Margin percentages are calculated using weighted margins.
*/


-- ============================================================
-- 1. SALES OVERVIEW
-- ============================================================

-- Business question:
-- What is the total value and profitability of confirmed orders?

-- Calculate key sales performance indicators.

SELECT
    COUNT(*) AS confirmed_orders,

    COUNT(DISTINCT customer_id) AS active_customers,

    SUM(untaxed_amount) AS net_order_value,

    SUM(margin) AS total_margin,

    CAST(
        100.0 * SUM(margin)
        / NULLIF(SUM(untaxed_amount), 0)
        AS DECIMAL(10,2)
    ) AS margin_pct,

    CAST(
        AVG(untaxed_amount)
        AS DECIMAL(18,2)
    ) AS average_order_value

FROM core.orders

WHERE order_status = 'CONFIRMED';

GO


-- ============================================================
-- 2. ORDER STATUS AND QUOTATION ANALYSIS
-- ============================================================

-- Business question:
-- How are sales documents distributed across different statuses?
-- What proportion of documents has been confirmed?


-- 2.1. Order status distribution

SELECT
    order_status,

    COUNT(*) AS documents,

    SUM(untaxed_amount) AS net_document_value,

    CAST(
        100.0 * COUNT(*)
        / NULLIF(SUM(COUNT(*)) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS document_share_pct

FROM core.orders

GROUP BY order_status;


-- 2.2. Document conversion indicators

-- These indicators represent document status proportions,
-- rather than a complete historical conversion funnel.

SELECT
    CAST(
        100.0 *
        SUM(
            CASE
                WHEN order_status = 'CONFIRMED'
                THEN 1
                ELSE 0
            END
        )
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS confirmed_document_share_pct,

    CAST(
        100.0 *
        SUM(
            CASE
                WHEN order_status = 'CONFIRMED'
                THEN 1
                ELSE 0
            END
        )
        / NULLIF(
            SUM(
                CASE
                    WHEN order_status IN (
                        'CONFIRMED',
                        'CANCELLED'
                    )
                    THEN 1
                    ELSE 0
                END
            ),
            0
        )
        AS DECIMAL(10,2)
    ) AS closed_document_confirmation_pct

FROM core.orders;

GO


-- ============================================================
-- 3. MONTHLY SALES TRENDS
-- ============================================================

-- Business question:
-- How does confirmed order value change over time?

-- Calculate monthly order value, month-over-month growth
-- and cumulative sales value.

-- Use original simulated order dates instead of exported
-- ERP dates to preserve the original analytical timeline.

-- The calendar includes all months within the fixed
-- demonstration period, including months without sales.


-- 3.1. Generate the monthly calendar

WITH Months AS (

    SELECT
        CAST('20260601' AS DATE) AS month_start

    UNION ALL

    SELECT
        DATEADD(MONTH, 1, month_start)

    FROM Months

    WHERE month_start < '20261101'

),


-- 3.2. Aggregate confirmed orders by month

Monthly AS (

    SELECT
        DATEFROMPARTS(
            YEAR(original_order_date),
            MONTH(original_order_date),
            1
        ) AS month_start,

        COUNT(*) AS orders,

        SUM(untaxed_amount) AS net_value

    FROM core.orders

    WHERE order_status = 'CONFIRMED'

        AND original_order_date >= '20260601'

        AND original_order_date < '20261201'

    GROUP BY
        DATEFROMPARTS(
            YEAR(original_order_date),
            MONTH(original_order_date),
            1
        )

),


-- 3.3. Include months without confirmed orders

Filled AS (

    SELECT
        m.month_start,

        COALESCE(s.orders, 0) AS orders,

        COALESCE(s.net_value, 0) AS net_value

    FROM Months AS m

    LEFT JOIN Monthly AS s
        ON m.month_start = s.month_start

),


-- 3.4. Retrieve previous month's order value

Trends AS (

    SELECT
        *,

        LAG(net_value) OVER (
            ORDER BY month_start
        ) AS previous_value

    FROM Filled

)


-- 3.5. Calculate monthly performance indicators

SELECT
    month_start,

    orders,

    net_value,

    CAST(
        100.0 * (net_value - previous_value)
        / NULLIF(previous_value, 0)
        AS DECIMAL(12,2)
    ) AS mom_growth_pct,

    SUM(net_value) OVER (
        ORDER BY month_start
        ROWS UNBOUNDED PRECEDING
    ) AS cumulative_value

FROM Trends

ORDER BY month_start;

GO


-- ============================================================
-- 4. CUSTOMER SEGMENT PERFORMANCE
-- ============================================================

-- Business question:
-- Which customer segment generates the highest order value
-- and profitability?

-- Compare B2B and B2C customer segments using confirmed orders.

SELECT
    c.customer_segment,

    COUNT(*) AS orders,

    SUM(o.untaxed_amount) AS net_value,

    SUM(o.margin) AS margin,

    CAST(
        AVG(o.untaxed_amount)
        AS DECIMAL(18,2)
    ) AS average_order_value,

    CAST(
        100.0 * SUM(o.untaxed_amount)
        / NULLIF(
            SUM(SUM(o.untaxed_amount)) OVER (),
            0
        )
        AS DECIMAL(10,2)
    ) AS sales_share_pct,

    CAST(
        100.0 * SUM(o.margin)
        / NULLIF(SUM(o.untaxed_amount), 0)
        AS DECIMAL(10,2)
    ) AS margin_pct

FROM core.orders AS o

INNER JOIN core.customers AS c
    ON o.customer_id = c.customer_id

WHERE o.order_status = 'CONFIRMED'

GROUP BY c.customer_segment;

GO


-- ============================================================
-- 5. PRODUCT PERFORMANCE
-- ============================================================

-- Business question:
-- Which products generate the highest confirmed order value?

-- Rank products based on historical transaction values
-- rather than current catalog prices.


-- 5.1. Aggregate product sales

WITH ProductSales AS (

    SELECT
        p.internal_reference,

        p.product_name,

        SUM(l.quantity) AS units_sold,

        SUM(l.subtotal) AS net_value,

        SUM(l.margin) AS margin

    FROM core.order_lines AS l

    INNER JOIN core.orders AS o
        ON l.order_id = o.order_id

    INNER JOIN core.products AS p
        ON l.product_id = p.product_id

    WHERE o.order_status = 'CONFIRMED'

    GROUP BY
        p.internal_reference,
        p.product_name

),


-- 5.2. Rank products by confirmed order value

Ranked AS (

    SELECT
        *,

        DENSE_RANK() OVER (
            ORDER BY net_value DESC
        ) AS sales_rank

    FROM ProductSales

)


-- 5.3. Retrieve the five highest product ranks

SELECT
    *

FROM Ranked

WHERE sales_rank <= 5

ORDER BY
    sales_rank,
    internal_reference;

GO


-- ============================================================
-- 6. CUSTOMER RANKING AND SALES CONCENTRATION
-- ============================================================

-- Business question:
-- Which customers generate the highest order value?
-- How concentrated is sales value among individual customers?


-- 6.1. Aggregate confirmed orders by customer

WITH CustomerSales AS (

    SELECT
        c.customer_id,

        c.customer_name,

        c.customer_segment,

        COUNT(*) AS orders,

        SUM(o.untaxed_amount) AS net_value

    FROM core.orders AS o

    INNER JOIN core.customers AS c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'CONFIRMED'

    GROUP BY
        c.customer_id,
        c.customer_name,
        c.customer_segment

)


-- 6.2. Calculate customer ranking and sales contribution

SELECT
    *,

    DENSE_RANK() OVER (
        ORDER BY net_value DESC
    ) AS customer_rank,

    CAST(
        100.0 * net_value
        / NULLIF(SUM(net_value) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS sales_share_pct

FROM CustomerSales

ORDER BY
    customer_rank,
    customer_id;

GO


-- ============================================================
-- 7. PRODUCT CATEGORY PROFITABILITY
-- ============================================================

-- Business question:
-- Which product categories generate the highest order value
-- and profit margins?

-- Calculate category-level performance using historical
-- transaction values and stored margins.

SELECT
    p.product_category,

    SUM(l.quantity) AS units_sold,

    SUM(l.subtotal) AS net_value,

    SUM(l.margin) AS margin,

    CAST(
        100.0 * SUM(l.margin)
        / NULLIF(SUM(l.subtotal), 0)
        AS DECIMAL(10,2)
    ) AS margin_pct

FROM core.order_lines AS l

INNER JOIN core.orders AS o
    ON l.order_id = o.order_id

INNER JOIN core.products AS p
    ON l.product_id = p.product_id

WHERE o.order_status = 'CONFIRMED'

GROUP BY p.product_category

ORDER BY net_value DESC;

GO


-- ============================================================
-- 8. DISCOUNT ANALYSIS
-- ============================================================

-- Business question:
-- How does profitability differ across discount levels?

-- Compare order line volume, quantity, order value
-- and weighted margins for different discount levels.

-- This analysis is descriptive and does not establish
-- a causal relationship between discounts and profitability.

SELECT
    l.discount_percentage,

    COUNT(*) AS line_count,

    SUM(l.quantity) AS units_sold,

    SUM(l.subtotal) AS net_value,

    SUM(l.margin) AS margin,

    CAST(
        100.0 * SUM(l.margin)
        / NULLIF(SUM(l.subtotal), 0)
        AS DECIMAL(10,2)
    ) AS margin_pct

FROM core.order_lines AS l

INNER JOIN core.orders AS o
    ON l.order_id = o.order_id

WHERE o.order_status = 'CONFIRMED'

GROUP BY l.discount_percentage

ORDER BY l.discount_percentage;

GO


-- ============================================================
-- 9. NEGATIVE MARGIN DETECTION
-- ============================================================

-- Business question:
-- Are there any potentially unprofitable order lines?

-- Identify order lines with negative historical margins.

-- Include all document statuses to support the detection
-- of potentially unprofitable quotations and orders.

-- This analysis addresses the system limitation identified
-- during User Acceptance Testing (UAT).

SELECT
    o.order_reference,

    o.order_status,

    p.product_name,

    l.quantity,

    l.discount_percentage,

    l.subtotal,

    l.margin

FROM core.order_lines AS l

INNER JOIN core.orders AS o
    ON l.order_id = o.order_id

INNER JOIN core.products AS p
    ON l.product_id = p.product_id

WHERE l.margin < 0

ORDER BY l.margin ASC;

GO


-- ============================================================
-- 10. HISTORICAL DATA COMPLETENESS
-- ============================================================

-- Business question:
-- What source data limitations may affect business analysis?

-- Monitor missing original simulated order dates
-- and historical order pricelist information.

SELECT
    COUNT(*) AS documents,

    SUM(
        CASE
            WHEN original_order_date IS NULL
            THEN 1
            ELSE 0
        END
    ) AS missing_original_dates,

    SUM(
        CASE
            WHEN order_pricelist IS NULL
            THEN 1
            ELSE 0
        END
    ) AS missing_historical_pricelists

FROM core.orders;

GO


-- ============================================================
-- FINAL BUSINESS ANALYSIS SUMMARY
-- ============================================================

/*

    ANALYTICAL SCOPE:

    1. Sales Overview
    2. Order Status and Quotation Analysis
    3. Monthly Sales Trends
    4. Customer Segment Performance
    5. Product Performance
    6. Customer Ranking and Sales Concentration
    7. Product Category Profitability
    8. Discount Analysis
    9. Negative Margin Detection
    10. Historical Data Completeness


    SQL TECHNIQUES:

    - Aggregate functions
    - Conditional aggregation
    - INNER JOIN
    - LEFT JOIN
    - GROUP BY
    - Common Table Expressions (CTEs)
    - Recursive CTEs
    - Window functions
    - DENSE_RANK()
    - LAG()
    - SUM() OVER()
    - CASE expressions
    - NULLIF()
    - COALESCE()
    - Date functions
    - Financial KPI calculations


    BUSINESS APPLICATIONS:

    - Sales performance monitoring
    - Customer segmentation
    - Product performance evaluation
    - Customer value assessment
    - Profitability monitoring
    - Discount evaluation
    - Quotation performance monitoring
    - Data quality monitoring


    KNOWN ANALYTICAL LIMITATIONS:

    - The dataset contains synthetic business data.

    - Confirmed order value does not represent
      recognized or invoiced revenue.

    - Document status proportions do not represent
      a complete historical conversion funnel.

    - Historical time-series analysis is based on
      original simulated order dates.

    - Documents without original simulated dates
      are excluded from monthly trend analysis.

    - Missing historical pricelists limit the ability
      to evaluate historical pricing rule application.

    - Discount analysis is descriptive and does not
      establish causal relationships.


    FUTURE DEVELOPMENT:

    - Dedicated reporting views
    - Power BI data model
    - Interactive business dashboards
    - Automated data refresh
    - Incremental ETL processing
    - Advanced customer segmentation


    ANALYSIS STATUS:

    Pending execution and result verification.

*/

GO