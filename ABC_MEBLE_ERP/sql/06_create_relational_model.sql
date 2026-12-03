USE Practice2;
GO

-- ============================================================
-- Project: ABC Meble ERP & Business Analytics
-- File: 06_create_relational_model.sql
-- Purpose: Create and populate the core relational model
-- ============================================================

/*
    Relational model scope:

    - Customer master data
    - Product master data
    - Product tag dictionary
    - Product-tag relationships
    - Sales order headers
    - Sales order lines

    Design principles:

    - Surrogate primary keys
    - Preserved ERP external identifiers
    - Unique business identifiers
    - Referential integrity
    - Data integrity constraints
    - Appropriate data types
    - Transactional data loading
*/


-- ============================================================
-- 1. CREATE CUSTOMERS TABLE
-- ============================================================

-- 1.1. Create the customer master table.
-- Preserve original ERP identifiers and normalized source IDs.

IF OBJECT_ID('core.customers', 'U') IS NULL
BEGIN

    CREATE TABLE core.customers (

        -- Surrogate primary key

        customer_id INT IDENTITY(1,1) NOT NULL,


        -- Source system identifiers

        external_id NVARCHAR(150) NOT NULL,

        source_id NVARCHAR(150) NOT NULL,


        -- Customer attributes

        customer_name NVARCHAR(255) NOT NULL,

        city NVARCHAR(100) NULL,

        country NVARCHAR(100) NULL,

        customer_segment NVARCHAR(10) NOT NULL,

        customer_pricelist NVARCHAR(255) NULL,


        -- Primary key constraint

        CONSTRAINT PK_core_customers
            PRIMARY KEY (customer_id),


        -- Unique identifier constraints

        CONSTRAINT UQ_core_customers_external_id
            UNIQUE (external_id),

        CONSTRAINT UQ_core_customers_source_id
            UNIQUE (source_id),


        -- Customer segmentation validation

        CONSTRAINT CK_core_customers_segment
            CHECK (
                customer_segment IN ('B2B', 'B2C')
            ),


        -- Required text field validation

        CONSTRAINT CK_core_customers_name
            CHECK (
                LEN(TRIM(customer_name)) > 0
            ),

        CONSTRAINT CK_core_customers_external_id
            CHECK (
                LEN(TRIM(external_id)) > 0
            ),

        CONSTRAINT CK_core_customers_source_id
            CHECK (
                LEN(TRIM(source_id)) > 0
            )

    );

END;

GO


-- 1.2. Inspect customer table structure

SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'core'
    AND TABLE_NAME = 'customers'
ORDER BY ORDINAL_POSITION;

-- 1.3. Inspect customer table constraints

SELECT
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'core'
    AND TABLE_NAME = 'customers'
ORDER BY CONSTRAINT_TYPE, CONSTRAINT_NAME;

-- 1.4. Verify the surrogate key identity configuration

SELECT
    name AS column_name,
    seed_value,
    increment_value,
    last_value
FROM sys.identity_columns
WHERE object_id = OBJECT_ID('core.customers');

-- 1.5. Verify the newly created customer table

SELECT *
FROM core.customers;

SELECT COUNT(*) AS customer_count
FROM core.customers;

GO





GO

-- ============================================================
-- 2. CREATE PRODUCTS TABLE
-- ============================================================

-- 2.1. Create the product master table.
-- Preserve ERP identifiers and enforce unique product SKUs.
-- Product tags are stored in separate relational tables.

IF OBJECT_ID('core.products', 'U') IS NULL
BEGIN

    CREATE TABLE core.products (

        -- Surrogate primary key

        product_id INT IDENTITY(1,1) NOT NULL,


        -- Source system identifiers

        external_id NVARCHAR(150) NOT NULL,

        source_id NVARCHAR(150) NOT NULL,


        -- Product attributes

        product_name NVARCHAR(255) NOT NULL,

        internal_reference NVARCHAR(50) NOT NULL,

        product_category NVARCHAR(150) NOT NULL,

        product_type NVARCHAR(100) NULL,


        -- Current product financial values

        sales_price DECIMAL(18,2) NOT NULL,

        cost DECIMAL(18,2) NOT NULL,


        -- Primary key constraint

        CONSTRAINT PK_core_products
            PRIMARY KEY (product_id),


        -- Unique identifier constraints

        CONSTRAINT UQ_core_products_external_id
            UNIQUE (external_id),

        CONSTRAINT UQ_core_products_source_id
            UNIQUE (source_id),

        CONSTRAINT UQ_core_products_internal_reference
            UNIQUE (internal_reference),


        -- Financial validation constraints

        CONSTRAINT CK_core_products_sales_price
            CHECK (sales_price > 0),

        CONSTRAINT CK_core_products_cost
            CHECK (cost >= 0),


        -- Required text field validation

        CONSTRAINT CK_core_products_name
            CHECK (LEN(TRIM(product_name)) > 0),

        CONSTRAINT CK_core_products_external_id
            CHECK (LEN(TRIM(external_id)) > 0),

        CONSTRAINT CK_core_products_source_id
            CHECK (LEN(TRIM(source_id)) > 0),

        CONSTRAINT CK_core_products_internal_reference
            CHECK (LEN(TRIM(internal_reference)) > 0),

        CONSTRAINT CK_core_products_category
            CHECK (LEN(TRIM(product_category)) > 0)

    );

END;

GO


-- 2.2. Inspect product table structure

SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    NUMERIC_PRECISION,
    NUMERIC_SCALE,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'core'
    AND TABLE_NAME = 'products'
ORDER BY ORDINAL_POSITION;

-- 2.3. Inspect product table constraints

SELECT
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'core'
    AND TABLE_NAME = 'products'
ORDER BY CONSTRAINT_TYPE, CONSTRAINT_NAME;

-- 2.4. Verify the product surrogate key configuration

SELECT
    name AS column_name,
    seed_value,
    increment_value,
    last_value
FROM sys.identity_columns
WHERE object_id = OBJECT_ID('core.products');

-- 2.5. Verify the newly created product table

SELECT *
FROM core.products;

SELECT COUNT(*) AS product_count
FROM core.products;

GO

-- 2.6. Inspect product check constraint definitions

SELECT
    name AS constraint_name,
    definition,
    is_disabled,
    is_not_trusted
FROM sys.check_constraints
WHERE parent_object_id = OBJECT_ID('core.products')
ORDER BY name;

GO



GO

-- ============================================================
-- 3. CREATE TAGS TABLE
-- ============================================================

-- 3.1. Create a normalized product tag dictionary.
-- Each tag is stored only once.

IF OBJECT_ID('core.tags', 'U') IS NULL
BEGIN

    CREATE TABLE core.tags (

        -- Surrogate primary key

        tag_id INT IDENTITY(1,1) NOT NULL,


        -- Tag attributes

        tag_name NVARCHAR(255) NOT NULL,


        -- Primary key constraint

        CONSTRAINT PK_core_tags
            PRIMARY KEY (tag_id),


        -- Unique tag name constraint

        CONSTRAINT UQ_core_tags_tag_name
            UNIQUE (tag_name),


        -- Required text field validation

        CONSTRAINT CK_core_tags_tag_name
            CHECK (LEN(TRIM(tag_name)) > 0)

    );

END;

GO

-- 3.2. Inspect tag table structure

SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'core'
    AND TABLE_NAME = 'tags'
ORDER BY ORDINAL_POSITION;

-- 3.3. Inspect tag table constraints

SELECT
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'core'
    AND TABLE_NAME = 'tags'
ORDER BY CONSTRAINT_TYPE, CONSTRAINT_NAME;

-- 3.4. Verify the newly created tag table

SELECT *
FROM core.tags;

SELECT COUNT(*) AS tag_count
FROM core.tags;

GO


GO

-- ============================================================
-- 4. CREATE PRODUCT TAGS TABLE
-- ============================================================

-- 4.1. Create a bridge table for the many-to-many
-- relationship between products and tags.
-- A composite primary key prevents duplicate assignments.

IF OBJECT_ID('core.product_tags', 'U') IS NULL
BEGIN

    CREATE TABLE core.product_tags (

        -- Relationship identifiers

        product_id INT NOT NULL,

        tag_id INT NOT NULL,


        -- Composite primary key

        CONSTRAINT PK_core_product_tags
            PRIMARY KEY (product_id, tag_id),


        -- Foreign key to the product master table

        CONSTRAINT FK_core_product_tags_products
            FOREIGN KEY (product_id)
            REFERENCES core.products (product_id),


        -- Foreign key to the tag dictionary

        CONSTRAINT FK_core_product_tags_tags
            FOREIGN KEY (tag_id)
            REFERENCES core.tags (tag_id)

    );

END;

GO


-- 4.2. Inspect product-tag bridge table structure

SELECT
    COLUMN_NAME,
    DATA_TYPE,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'core'
    AND TABLE_NAME = 'product_tags'
ORDER BY ORDINAL_POSITION;

-- 4.3. Inspect product-tag table constraints

SELECT
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'core'
    AND TABLE_NAME = 'product_tags'
ORDER BY CONSTRAINT_TYPE, CONSTRAINT_NAME;

-- 4.4. Verify composite primary key columns

SELECT
    tc.CONSTRAINT_NAME,
    kcu.COLUMN_NAME,
    kcu.ORDINAL_POSITION

FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS AS tc

INNER JOIN INFORMATION_SCHEMA.KEY_COLUMN_USAGE AS kcu
    ON tc.CONSTRAINT_CATALOG = kcu.CONSTRAINT_CATALOG
    AND tc.CONSTRAINT_SCHEMA = kcu.CONSTRAINT_SCHEMA
    AND tc.CONSTRAINT_NAME = kcu.CONSTRAINT_NAME

WHERE tc.TABLE_SCHEMA = 'core'
    AND tc.TABLE_NAME = 'product_tags'
    AND tc.CONSTRAINT_TYPE = 'PRIMARY KEY'

ORDER BY kcu.ORDINAL_POSITION;

-- 4.5. Inspect foreign key relationships

SELECT
    fk.name AS foreign_key_name,

    OBJECT_SCHEMA_NAME(fk.parent_object_id)
        AS parent_schema,

    OBJECT_NAME(fk.parent_object_id)
        AS parent_table,

    pc.name AS parent_column,

    OBJECT_SCHEMA_NAME(fk.referenced_object_id)
        AS referenced_schema,

    OBJECT_NAME(fk.referenced_object_id)
        AS referenced_table,

    rc.name AS referenced_column,

    fk.delete_referential_action_desc
        AS delete_action,

    fk.is_disabled,

    fk.is_not_trusted

FROM sys.foreign_keys AS fk

INNER JOIN sys.foreign_key_columns AS fkc
    ON fk.object_id = fkc.constraint_object_id

INNER JOIN sys.columns AS pc
    ON fkc.parent_object_id = pc.object_id
    AND fkc.parent_column_id = pc.column_id

INNER JOIN sys.columns AS rc
    ON fkc.referenced_object_id = rc.object_id
    AND fkc.referenced_column_id = rc.column_id

WHERE fk.parent_object_id =
    OBJECT_ID('core.product_tags')

ORDER BY fk.name;

-- 4.6. Verify the newly created bridge table

SELECT *
FROM core.product_tags;

SELECT COUNT(*) AS product_tag_count
FROM core.product_tags;

GO




GO

-- ============================================================
-- 5. CREATE ORDERS TABLE
-- ============================================================

-- 5.1. Create the sales order header table.
-- Preserve original ERP identifiers, historical financial
-- values and both ERP and original simulated order dates.

IF OBJECT_ID('core.orders', 'U') IS NULL
BEGIN

    CREATE TABLE core.orders (

        -- Surrogate primary key

        order_id INT IDENTITY(1,1) NOT NULL,


        -- Source system identifiers

        external_id NVARCHAR(150) NOT NULL,

        source_id NVARCHAR(150) NOT NULL,

        order_reference NVARCHAR(50) NOT NULL,


        -- Customer relationship

        customer_id INT NOT NULL,


        -- Order dates

        odoo_order_date DATETIME2(0) NOT NULL,

        original_order_date DATETIME2(0) NULL,

        has_original_date BIT NOT NULL,


        -- Order attributes

        original_order_status NVARCHAR(100) NOT NULL,

        order_status NVARCHAR(20) NOT NULL,

        order_pricelist NVARCHAR(255) NULL,

        customer_reference NVARCHAR(255) NULL,


        -- Historical financial values

        untaxed_amount DECIMAL(18,2) NOT NULL,

        taxes DECIMAL(18,2) NOT NULL,

        total_amount DECIMAL(18,2) NOT NULL,

        margin DECIMAL(18,2) NOT NULL,

        margin_ratio DECIMAL(18,8) NULL,


        -- Primary key constraint

        CONSTRAINT PK_core_orders
            PRIMARY KEY (order_id),


        -- Unique identifier constraints

        CONSTRAINT UQ_core_orders_external_id
            UNIQUE (external_id),

        CONSTRAINT UQ_core_orders_source_id
            UNIQUE (source_id),

        CONSTRAINT UQ_core_orders_order_reference
            UNIQUE (order_reference),


        -- Customer foreign key

        CONSTRAINT FK_core_orders_customers
            FOREIGN KEY (customer_id)
            REFERENCES core.customers (customer_id),


        -- Order status validation

        CONSTRAINT CK_core_orders_status
            CHECK (
                order_status IN (
                    'CONFIRMED',
                    'QUOTATION',
                    'QUOTATION_SENT',
                    'CANCELLED'
                )
            ),


        -- Financial validation

        CONSTRAINT CK_core_orders_untaxed_amount
            CHECK (untaxed_amount >= 0),

        CONSTRAINT CK_core_orders_taxes
            CHECK (taxes >= 0),

        CONSTRAINT CK_core_orders_total_amount
            CHECK (total_amount >= 0),

        CONSTRAINT CK_core_orders_financial_consistency
            CHECK (
                ABS(
                    total_amount - (untaxed_amount + taxes)
                ) <= 0.01
            ),


        -- Original date consistency

        CONSTRAINT CK_core_orders_original_date
            CHECK (
                (
                    has_original_date = 1
                    AND original_order_date IS NOT NULL
                )
                OR
                (
                    has_original_date = 0
                    AND original_order_date IS NULL
                )
            ),


        -- Required text field validation

        CONSTRAINT CK_core_orders_external_id
            CHECK (LEN(TRIM(external_id)) > 0),

        CONSTRAINT CK_core_orders_source_id
            CHECK (LEN(TRIM(source_id)) > 0),

        CONSTRAINT CK_core_orders_order_reference
            CHECK (LEN(TRIM(order_reference)) > 0),

        CONSTRAINT CK_core_orders_original_status
            CHECK (LEN(TRIM(original_order_status)) > 0)

    );

END;

GO


-- 5.2. Inspect order table structure

SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    NUMERIC_PRECISION,
    NUMERIC_SCALE,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'core'
    AND TABLE_NAME = 'orders'
ORDER BY ORDINAL_POSITION;


-- 5.3. Inspect order table constraints

SELECT
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'core'
    AND TABLE_NAME = 'orders'
ORDER BY CONSTRAINT_TYPE, CONSTRAINT_NAME;


-- 5.4. Verify the customer foreign key relationship

SELECT
    fk.name AS foreign_key_name,

    OBJECT_NAME(fk.parent_object_id)
        AS parent_table,

    pc.name AS parent_column,

    OBJECT_NAME(fk.referenced_object_id)
        AS referenced_table,

    rc.name AS referenced_column,

    fk.delete_referential_action_desc
        AS delete_action,

    fk.is_disabled,

    fk.is_not_trusted

FROM sys.foreign_keys AS fk

INNER JOIN sys.foreign_key_columns AS fkc
    ON fk.object_id = fkc.constraint_object_id

INNER JOIN sys.columns AS pc
    ON fkc.parent_object_id = pc.object_id
    AND fkc.parent_column_id = pc.column_id

INNER JOIN sys.columns AS rc
    ON fkc.referenced_object_id = rc.object_id
    AND fkc.referenced_column_id = rc.column_id

WHERE fk.parent_object_id = OBJECT_ID('core.orders');


-- 5.5. Inspect order check constraint definitions

SELECT
    name AS constraint_name,
    definition,
    is_disabled,
    is_not_trusted
FROM sys.check_constraints
WHERE parent_object_id = OBJECT_ID('core.orders')
ORDER BY name;


-- 5.6. Verify the order surrogate key configuration

SELECT
    name AS column_name,
    seed_value,
    increment_value,
    last_value
FROM sys.identity_columns
WHERE object_id = OBJECT_ID('core.orders');

-- 5.7. Verify the newly created order table

SELECT *
FROM core.orders;

SELECT COUNT(*) AS order_count
FROM core.orders;

GO




GO

-- ============================================================
-- 6. CREATE ORDER LINES TABLE
-- ============================================================

-- 6.1. Create the sales order line table.
-- Establish relationships with orders and products.
-- Preserve historical prices, discounts and margins.

IF OBJECT_ID('core.order_lines', 'U') IS NULL
BEGIN

    CREATE TABLE core.order_lines (

        -- Surrogate primary key

        order_line_id INT IDENTITY(1,1) NOT NULL,


        -- Source system identifiers

        external_id NVARCHAR(150) NOT NULL,

        source_id NVARCHAR(150) NOT NULL,


        -- Order and product relationships

        order_id INT NOT NULL,

        product_id INT NOT NULL,


        -- Original product description

        original_product_name NVARCHAR(255) NULL,


        -- Transactional attributes

        quantity DECIMAL(18,4) NOT NULL,

        unit_price DECIMAL(18,4) NOT NULL,

        discount_percentage DECIMAL(18,4) NOT NULL,

        discount_ratio DECIMAL(18,8) NOT NULL,


        -- Historical financial values

        subtotal DECIMAL(18,2) NOT NULL,

        margin DECIMAL(18,2) NOT NULL,

        margin_ratio DECIMAL(18,8) NULL,


        -- Primary key constraint

        CONSTRAINT PK_core_order_lines
            PRIMARY KEY (order_line_id),


        -- Unique identifier constraints

        CONSTRAINT UQ_core_order_lines_external_id
            UNIQUE (external_id),

        CONSTRAINT UQ_core_order_lines_source_id
            UNIQUE (source_id),


        -- Foreign key to the order header

        CONSTRAINT FK_core_order_lines_orders
            FOREIGN KEY (order_id)
            REFERENCES core.orders (order_id),


        -- Foreign key to the product master table

        CONSTRAINT FK_core_order_lines_products
            FOREIGN KEY (product_id)
            REFERENCES core.products (product_id),


        -- Quantity and price validation

        CONSTRAINT CK_core_order_lines_quantity
            CHECK (quantity > 0),

        CONSTRAINT CK_core_order_lines_unit_price
            CHECK (unit_price >= 0),


        -- Discount range validation

        CONSTRAINT CK_core_order_lines_discount_percentage
            CHECK (
                discount_percentage BETWEEN 0 AND 100
            ),

        CONSTRAINT CK_core_order_lines_discount_ratio
            CHECK (
                discount_ratio BETWEEN 0 AND 1
            ),


        -- Discount representation consistency

        CONSTRAINT CK_core_order_lines_discount_consistency
            CHECK (
                discount_ratio =
                CAST(
                    discount_percentage / 100.0
                    AS DECIMAL(18,8)
                )
            ),


        -- Financial validation

        CONSTRAINT CK_core_order_lines_subtotal
            CHECK (subtotal >= 0),

        CONSTRAINT CK_core_order_lines_subtotal_consistency
            CHECK (
                ABS(
                    subtotal -
                    CAST(
                        quantity * unit_price *
                        (1 - discount_ratio)
                        AS DECIMAL(18,2)
                    )
                ) <= 0.01
            ),


        -- Required text field validation

        CONSTRAINT CK_core_order_lines_external_id
            CHECK (LEN(TRIM(external_id)) > 0),

        CONSTRAINT CK_core_order_lines_source_id
            CHECK (LEN(TRIM(source_id)) > 0)

    );

END;

GO


-- 6.2. Inspect order line table structure

SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    NUMERIC_PRECISION,
    NUMERIC_SCALE,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'core'
    AND TABLE_NAME = 'order_lines'
ORDER BY ORDINAL_POSITION;


-- 6.3. Inspect order line table constraints

SELECT
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'core'
    AND TABLE_NAME = 'order_lines'
ORDER BY CONSTRAINT_TYPE, CONSTRAINT_NAME;


-- Summarize constraint types

SELECT
    CONSTRAINT_TYPE,
    COUNT(*) AS constraint_count
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'core'
    AND TABLE_NAME = 'order_lines'
GROUP BY CONSTRAINT_TYPE;


-- 6.4. Verify order and product foreign key relationships

SELECT
    fk.name AS foreign_key_name,

    OBJECT_NAME(fk.parent_object_id)
        AS parent_table,

    pc.name AS parent_column,

    OBJECT_NAME(fk.referenced_object_id)
        AS referenced_table,

    rc.name AS referenced_column,

    fk.delete_referential_action_desc
        AS delete_action,

    fk.is_disabled,

    fk.is_not_trusted

FROM sys.foreign_keys AS fk

INNER JOIN sys.foreign_key_columns AS fkc
    ON fk.object_id = fkc.constraint_object_id

INNER JOIN sys.columns AS pc
    ON fkc.parent_object_id = pc.object_id
    AND fkc.parent_column_id = pc.column_id

INNER JOIN sys.columns AS rc
    ON fkc.referenced_object_id = rc.object_id
    AND fkc.referenced_column_id = rc.column_id

WHERE fk.parent_object_id =
    OBJECT_ID('core.order_lines')

ORDER BY fk.name;


-- 6.5. Inspect order line check constraint definitions

SELECT
    name AS constraint_name,
    definition,
    is_disabled,
    is_not_trusted
FROM sys.check_constraints
WHERE parent_object_id =
    OBJECT_ID('core.order_lines')
ORDER BY name;

-- 6.6. Verify the order line surrogate key configuration

SELECT
    name AS column_name,
    seed_value,
    increment_value,
    last_value
FROM sys.identity_columns
WHERE object_id = OBJECT_ID('core.order_lines');

-- 6.7. Verify the newly created order line table

SELECT *
FROM core.order_lines;

SELECT COUNT(*) AS order_line_count
FROM core.order_lines;

GO

-- 6.8. Verify all core relational tables

SELECT
    TABLE_SCHEMA,
    TABLE_NAME,
    TABLE_TYPE
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'core'
    AND TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;

GO

-- 6.9. Summarize constraints across the core model

SELECT
    TABLE_NAME,
    CONSTRAINT_TYPE,
    COUNT(*) AS constraint_count
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'core'
GROUP BY
    TABLE_NAME,
    CONSTRAINT_TYPE
ORDER BY
    TABLE_NAME,
    CONSTRAINT_TYPE;

GO




GO

-- ============================================================
-- 7. CREATE INDEXES
-- ============================================================

-- 7.1. Inspect existing indexes.
-- Primary key and unique constraints automatically
-- create indexes in SQL Server.

SELECT
    s.name AS schema_name,
    t.name AS table_name,
    i.name AS index_name,
    i.type_desc AS index_type,
    i.is_primary_key,
    i.is_unique,
    i.is_unique_constraint

FROM sys.indexes AS i

INNER JOIN sys.tables AS t
    ON i.object_id = t.object_id

INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id

WHERE s.name = 'core'
    AND i.index_id > 0

ORDER BY
    t.name,
    i.index_id;



-- 7.2. Inspect index key columns and included columns

SELECT
    t.name AS table_name,
    i.name AS index_name,
    i.type_desc AS index_type,
    c.name AS column_name,
    ic.key_ordinal,
    ic.is_included_column,
    ic.is_descending_key

FROM sys.indexes AS i

INNER JOIN sys.tables AS t
    ON i.object_id = t.object_id

INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id

INNER JOIN sys.index_columns AS ic
    ON i.object_id = ic.object_id
    AND i.index_id = ic.index_id

INNER JOIN sys.columns AS c
    ON ic.object_id = c.object_id
    AND ic.column_id = c.column_id

WHERE s.name = 'core'
    AND i.index_id > 0

ORDER BY
    t.name,
    i.name,
    ic.key_ordinal,
    ic.index_column_id;

GO



-- 7.3. Create an index on the customer foreign key.
-- Supports customer purchase history and customer-order joins.

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID('core.orders')
        AND name = 'IX_core_orders_customer_id'
)
BEGIN

    CREATE NONCLUSTERED INDEX IX_core_orders_customer_id
        ON core.orders (customer_id);

END;

GO



-- 7.4. Create an index on the order foreign key.
-- Supports order header and order line joins.

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID('core.order_lines')
        AND name = 'IX_core_order_lines_order_id'
)
BEGIN

    CREATE NONCLUSTERED INDEX IX_core_order_lines_order_id
        ON core.order_lines (order_id);

END;

GO



-- 7.5. Create an index on the product foreign key.
-- Supports product sales history and product-line joins.

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID('core.order_lines')
        AND name = 'IX_core_order_lines_product_id'
)
BEGIN

    CREATE NONCLUSTERED INDEX IX_core_order_lines_product_id
        ON core.order_lines (product_id);

END;

GO



-- 7.6. Create a reverse lookup index for product tags.
-- The composite primary key already supports product_id lookups.
-- This index supports tag-based product filtering.

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID('core.product_tags')
        AND name = 'IX_core_product_tags_tag_id'
)
BEGIN

    CREATE NONCLUSTERED INDEX IX_core_product_tags_tag_id
        ON core.product_tags (tag_id);

END;

GO



-- 7.7. Create a composite covering index for sales analytics.
-- Supports order status filtering, simulated date ranges
-- and financial aggregations.

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID('core.orders')
        AND name = 'IX_core_orders_status_original_date'
)
BEGIN

    CREATE NONCLUSTERED INDEX
        IX_core_orders_status_original_date

        ON core.orders (
            order_status,
            original_order_date
        )

        INCLUDE (
            untaxed_amount,
            margin
        );

END;

GO



-- 7.8. Verify all indexes in the core relational model

SELECT
    t.name AS table_name,
    i.name AS index_name,
    i.type_desc AS index_type,

    CASE
        WHEN i.is_primary_key = 1
            THEN 'PRIMARY KEY'

        WHEN i.is_unique_constraint = 1
            THEN 'UNIQUE CONSTRAINT'

        ELSE 'CUSTOM INDEX'

    END AS index_purpose,

    i.is_disabled

FROM sys.indexes AS i

INNER JOIN sys.tables AS t
    ON i.object_id = t.object_id

INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id

WHERE s.name = 'core'
    AND i.index_id > 0

ORDER BY
    t.name,
    i.index_id;



-- 7.9. Summarize index counts by table

SELECT
    t.name AS table_name,

    COUNT(*) AS total_indexes,

    SUM(
        CASE WHEN i.type = 1
            THEN 1 ELSE 0 END
    ) AS clustered_indexes,

    SUM(
        CASE WHEN i.type = 2
            THEN 1 ELSE 0 END
    ) AS nonclustered_indexes,

    SUM(
        CASE
            WHEN i.is_primary_key = 0
                AND i.is_unique_constraint = 0
                THEN 1
            ELSE 0
        END
    ) AS custom_indexes

FROM sys.indexes AS i

INNER JOIN sys.tables AS t
    ON i.object_id = t.object_id

INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id

WHERE s.name = 'core'
    AND i.index_id > 0

GROUP BY t.name

ORDER BY t.name;



-- 7.10. Verify custom index key and included columns

SELECT
    t.name AS table_name,
    i.name AS index_name,
    c.name AS column_name,
    ic.key_ordinal,

    CASE
        WHEN ic.is_included_column = 1
            THEN 'INCLUDED COLUMN'
        ELSE 'KEY COLUMN'
    END AS column_role

FROM sys.indexes AS i

INNER JOIN sys.tables AS t
    ON i.object_id = t.object_id

INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id

INNER JOIN sys.index_columns AS ic
    ON i.object_id = ic.object_id
    AND i.index_id = ic.index_id

INNER JOIN sys.columns AS c
    ON ic.object_id = c.object_id
    AND ic.column_id = c.column_id

WHERE s.name = 'core'
    AND i.is_primary_key = 0
    AND i.is_unique_constraint = 0
    AND i.index_id > 0

ORDER BY
    t.name,
    i.name,
    ic.is_included_column,
    ic.key_ordinal,
    ic.index_column_id;

GO


-- ============================================================
-- INDEX DESIGN SUMMARY
-- ============================================================

/*
    INDEX STRATEGY:

    Existing constraint-based indexes:
    - 6 clustered primary key indexes
    - 11 nonclustered unique indexes

    Additional nonclustered indexes:

    1. IX_core_orders_customer_id
       Supports customer purchase history.

    2. IX_core_order_lines_order_id
       Supports order header and line relationships.

    3. IX_core_order_lines_product_id
       Supports product sales analysis.

    4. IX_core_product_tags_tag_id
       Supports reverse tag-based product lookups.

    5. IX_core_orders_status_original_date
       Supports status and date-based sales analysis.
       Includes net sales value and margin.


    DESIGN CONSIDERATIONS:

    - Avoid redundant indexes.
    - Support frequently used foreign key relationships.
    - Support planned analytical queries.
    - Preserve historical financial values.
    - Balance query performance and maintenance costs.


    PERFORMANCE LIMITATIONS:

    The current demonstration dataset is small.
    Index performance improvements are not guaranteed.

    Actual execution plans and logical reads should
    be evaluated after loading data and executing
    representative analytical queries.


    EXPECTED INDEX COUNT:

    Clustered indexes:       6
    Nonclustered indexes:   16
    Total indexes:          22
*/

GO











GO

-- ============================================================
-- 8. LOAD TRANSFORMED DATA
-- ============================================================

-- 8.1. Verify transformed source record counts

SELECT
    'Customers' AS dataset,
    COUNT(*) AS record_count
FROM staging.vw_customers_clean

UNION ALL

SELECT
    'Products',
    COUNT(*)
FROM staging.vw_products_clean

UNION ALL

SELECT
    'Tags',
    COUNT(*)
FROM staging.vw_tags_clean

UNION ALL

SELECT
    'Product Tags',
    COUNT(*)
FROM staging.vw_product_tags_clean

UNION ALL

SELECT
    'Orders',
    COUNT(*)
FROM staging.vw_orders_clean

UNION ALL

SELECT
    'Order Lines',
    COUNT(*)
FROM staging.vw_order_lines_clean;


-- 8.2. Verify target tables before the initial load

SELECT
    'Customers' AS dataset,
    COUNT(*) AS record_count
FROM core.customers

UNION ALL

SELECT
    'Products',
    COUNT(*)
FROM core.products

UNION ALL

SELECT
    'Tags',
    COUNT(*)
FROM core.tags

UNION ALL

SELECT
    'Product Tags',
    COUNT(*)
FROM core.product_tags

UNION ALL

SELECT
    'Orders',
    COUNT(*)
FROM core.orders

UNION ALL

SELECT
    'Order Lines',
    COUNT(*)
FROM core.order_lines;

GO



-- 8.3. Initialize the transactional data load

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY

    -- Start a single transaction for all target tables

    BEGIN TRANSACTION;


    -- Prevent accidental duplicate or partial data loads

    IF EXISTS (SELECT 1 FROM core.customers)
        OR EXISTS (SELECT 1 FROM core.products)
        OR EXISTS (SELECT 1 FROM core.tags)
        OR EXISTS (SELECT 1 FROM core.product_tags)
        OR EXISTS (SELECT 1 FROM core.orders)
        OR EXISTS (SELECT 1 FROM core.order_lines)

    BEGIN

        THROW 50001,
            'Initial load aborted. Core tables must be empty.',
            1;

    END;


    -- Declare variables for source record counts

    DECLARE
        @ExpectedCustomers INT,
        @ExpectedProducts INT,
        @ExpectedTags INT,
        @ExpectedProductTags INT,
        @ExpectedOrders INT,
        @ExpectedOrderLines INT;


    -- Capture expected source record counts

    SELECT @ExpectedCustomers = COUNT(*)
    FROM staging.vw_customers_clean;

    SELECT @ExpectedProducts = COUNT(*)
    FROM staging.vw_products_clean;

    SELECT @ExpectedTags = COUNT(*)
    FROM staging.vw_tags_clean;

    SELECT @ExpectedProductTags = COUNT(*)
    FROM staging.vw_product_tags_clean;

    SELECT @ExpectedOrders = COUNT(*)
    FROM staging.vw_orders_clean;

    SELECT @ExpectedOrderLines = COUNT(*)
    FROM staging.vw_order_lines_clean;


    -- Validate the expected demonstration dataset

    IF @ExpectedCustomers <> 30
        OR @ExpectedProducts <> 20
        OR @ExpectedTags <> 5
        OR @ExpectedProductTags <> 45
        OR @ExpectedOrders <> 122
        OR @ExpectedOrderLines <> 320

    BEGIN

        THROW 50002,
            'Source record counts do not match the validated dataset.',
            1;

    END;

        -- ========================================================
    -- 8.4. LOAD CUSTOMERS
    -- ========================================================

    INSERT INTO core.customers (

        external_id,
        source_id,
        customer_name,
        city,
        country,
        customer_segment,
        customer_pricelist

    )

    SELECT

        external_id,
        source_id,
        customer_name,
        city,
        country,
        customer_segment,
        customer_pricelist

    FROM staging.vw_customers_clean;


    -- Validate inserted customer records

    IF @@ROWCOUNT <> @ExpectedCustomers
    BEGIN

        THROW 50003,
            'Customer load record count mismatch.',
            1;

    END;

    PRINT 'Customer load completed.';

        -- ========================================================
    -- 8.5. LOAD PRODUCTS
    -- ========================================================

    INSERT INTO core.products (

        external_id,
        source_id,
        product_name,
        internal_reference,
        product_category,
        product_type,
        sales_price,
        cost

    )

    SELECT

        external_id,
        source_id,
        product_name,
        internal_reference,
        product_category,
        product_type,
        sales_price,
        cost

    FROM staging.vw_products_clean;


    -- Validate inserted product records

    IF @@ROWCOUNT <> @ExpectedProducts
    BEGIN

        THROW 50004,
            'Product load record count mismatch.',
            1;

    END;

    PRINT 'Product load completed.';

        -- ========================================================
    -- 8.6. LOAD TAGS
    -- ========================================================

    INSERT INTO core.tags (

        tag_name

    )

    SELECT

        tag_name

    FROM staging.vw_tags_clean;


    -- Validate inserted tag records

    IF @@ROWCOUNT <> @ExpectedTags
    BEGIN

        THROW 50005,
            'Tag load record count mismatch.',
            1;

    END;

    PRINT 'Tag load completed.';

        -- ========================================================
    -- 8.7. LOAD PRODUCT TAGS
    -- ========================================================

    -- Resolve product and tag surrogate keys

    INSERT INTO core.product_tags (

        product_id,
        tag_id

    )

    SELECT

        p.product_id,
        t.tag_id

    FROM staging.vw_product_tags_clean AS pt

    INNER JOIN core.products AS p
        ON pt.product_external_id = p.external_id
        AND pt.internal_reference = p.internal_reference

    INNER JOIN core.tags AS t
        ON pt.tag_name = t.tag_name;


    -- Validate inserted product-tag relationships

    IF @@ROWCOUNT <> @ExpectedProductTags
    BEGIN

        THROW 50006,
            'Product-tag load record count mismatch.',
            1;

    END;

    PRINT 'Product-tag load completed.';


        -- ========================================================
    -- 8.8. LOAD ORDERS
    -- ========================================================

    -- Resolve customer surrogate keys.
    -- Preserve both ERP and original simulated dates.
    -- Preserve historical financial values and missing
    -- historical pricelist information.

    INSERT INTO core.orders (

        external_id,
        source_id,
        order_reference,
        customer_id,
        odoo_order_date,
        original_order_date,
        has_original_date,
        original_order_status,
        order_status,
        order_pricelist,
        customer_reference,
        untaxed_amount,
        taxes,
        total_amount,
        margin,
        margin_ratio

    )

    SELECT

        o.external_id,
        o.source_id,
        o.order_reference,
        c.customer_id,
        o.odoo_order_date,
        o.original_order_date,
        o.has_original_date,
        o.original_order_status,
        o.order_status,
        o.order_pricelist,
        o.customer_reference,
        o.untaxed_amount,
        o.taxes,
        o.total_amount,
        o.margin,
        o.margin_ratio

    FROM staging.vw_orders_clean AS o

    INNER JOIN core.customers AS c
        ON o.customer_external_id = c.external_id;


    -- Validate inserted order records

    IF @@ROWCOUNT <> @ExpectedOrders
    BEGIN

        THROW 50007,
            'Order load record count mismatch.',
            1;

    END;

    PRINT 'Order load completed.';

        -- ========================================================
    -- 8.9. LOAD ORDER LINES
    -- ========================================================

    -- Resolve order and product surrogate keys.
    -- Preserve historical transaction prices,
    -- discounts, subtotals and margins.

    INSERT INTO core.order_lines (

        external_id,
        source_id,
        order_id,
        product_id,
        original_product_name,
        quantity,
        unit_price,
        discount_percentage,
        discount_ratio,
        subtotal,
        margin,
        margin_ratio

    )

    SELECT

        ol.external_id,
        ol.source_id,
        o.order_id,
        p.product_id,
        ol.original_product_name,
        ol.quantity,
        ol.unit_price,
        ol.discount_percentage,
        ol.discount_ratio,
        ol.subtotal,
        ol.margin,
        ol.margin_ratio

    FROM staging.vw_order_lines_clean AS ol

    INNER JOIN core.orders AS o
        ON ol.order_external_id = o.external_id
        AND ol.order_reference = o.order_reference

    INNER JOIN core.products AS p
        ON ol.product_external_id = p.external_id
        AND ol.internal_reference = p.internal_reference;


    -- Validate inserted order line records

    IF @@ROWCOUNT <> @ExpectedOrderLines
    BEGIN

        THROW 50008,
            'Order line load record count mismatch.',
            1;

    END;

    PRINT 'Order line load completed.';


        -- ========================================================
    -- 8.10. PRE-COMMIT VALIDATION
    -- ========================================================

    -- Verify target record counts

    IF (SELECT COUNT(*) FROM core.customers)
            <> @ExpectedCustomers

        OR (SELECT COUNT(*) FROM core.products)
            <> @ExpectedProducts

        OR (SELECT COUNT(*) FROM core.tags)
            <> @ExpectedTags

        OR (SELECT COUNT(*) FROM core.product_tags)
            <> @ExpectedProductTags

        OR (SELECT COUNT(*) FROM core.orders)
            <> @ExpectedOrders

        OR (SELECT COUNT(*) FROM core.order_lines)
            <> @ExpectedOrderLines

    BEGIN

        THROW 50009,
            'Pre-commit target record count validation failed.',
            1;

    END;


    -- Verify order financial totals

    IF EXISTS (

        SELECT
            SUM(untaxed_amount),
            SUM(taxes),
            SUM(total_amount),
            SUM(margin)

        FROM staging.vw_orders_clean

        EXCEPT

        SELECT
            SUM(untaxed_amount),
            SUM(taxes),
            SUM(total_amount),
            SUM(margin)

        FROM core.orders

    )

    BEGIN

        THROW 50010,
            'Order financial reconciliation failed.',
            1;

    END;


    -- Verify order line financial and quantity totals

    IF EXISTS (

        SELECT
            SUM(quantity),
            SUM(subtotal),
            SUM(margin)

        FROM staging.vw_order_lines_clean

        EXCEPT

        SELECT
            SUM(quantity),
            SUM(subtotal),
            SUM(margin)

        FROM core.order_lines

    )

    BEGIN

        THROW 50011,
            'Order line financial reconciliation failed.',
            1;

    END;


    -- Verify that all orders contain order lines

    IF EXISTS (

        SELECT 1

        FROM core.orders AS o

        WHERE NOT EXISTS (

            SELECT 1

            FROM core.order_lines AS ol

            WHERE ol.order_id = o.order_id

        )

    )

    BEGIN

        THROW 50012,
            'Orders without order lines detected.',
            1;

    END;


    -- Reconcile order headers with their order lines

    IF EXISTS (

        SELECT 1

        FROM core.orders AS o

        INNER JOIN (

            SELECT
                order_id,
                SUM(subtotal) AS line_subtotal,
                SUM(margin) AS line_margin

            FROM core.order_lines

            GROUP BY order_id

        ) AS ol
            ON o.order_id = ol.order_id

        WHERE ABS(o.untaxed_amount - ol.line_subtotal) > 0.01
            OR ABS(o.margin - ol.line_margin) > 0.01

    )

    BEGIN

        THROW 50013,
            'Order header and line reconciliation failed.',
            1;

    END;


    PRINT 'Pre-commit validation completed.';


        -- ========================================================
    -- 8.11. COMMIT AND ERROR HANDLING
    -- ========================================================

    -- Commit all data changes after successful validation

    COMMIT TRANSACTION;

    PRINT '========================================';
    PRINT 'CORE DATA LOAD COMPLETED SUCCESSFULLY';
    PRINT 'All target tables have been populated.';
    PRINT 'All pre-commit validations passed.';
    PRINT 'Transaction committed.';
    PRINT '========================================';

END TRY

BEGIN CATCH

    -- Roll back all changes if an error occurs

    IF XACT_STATE() <> 0
    BEGIN

        ROLLBACK TRANSACTION;

    END;


    -- Return detailed error information

    SELECT

        ERROR_NUMBER() AS error_number,
        ERROR_SEVERITY() AS error_severity,
        ERROR_STATE() AS error_state,
        ERROR_LINE() AS error_line,
        ERROR_PROCEDURE() AS error_procedure,
        ERROR_MESSAGE() AS error_message;


    PRINT '========================================';
    PRINT 'CORE DATA LOAD FAILED';
    PRINT 'Transaction rolled back.';
    PRINT '========================================';


    -- Restore session settings

    SET XACT_ABORT OFF;
    SET NOCOUNT OFF;


    -- Re-throw the original error

    THROW;

END CATCH;


-- Restore session settings

SET XACT_ABORT OFF;
SET NOCOUNT OFF;

GO



-- 8.12. Compare source and target record counts

WITH RecordCounts AS (

    SELECT
        'Customers' AS dataset,

        (SELECT COUNT(*)
         FROM staging.vw_customers_clean) AS source_count,

        (SELECT COUNT(*)
         FROM core.customers) AS target_count

    UNION ALL

    SELECT
        'Products',
        (SELECT COUNT(*) FROM staging.vw_products_clean),
        (SELECT COUNT(*) FROM core.products)

    UNION ALL

    SELECT
        'Tags',
        (SELECT COUNT(*) FROM staging.vw_tags_clean),
        (SELECT COUNT(*) FROM core.tags)

    UNION ALL

    SELECT
        'Product Tags',
        (SELECT COUNT(*) FROM staging.vw_product_tags_clean),
        (SELECT COUNT(*) FROM core.product_tags)

    UNION ALL

    SELECT
        'Orders',
        (SELECT COUNT(*) FROM staging.vw_orders_clean),
        (SELECT COUNT(*) FROM core.orders)

    UNION ALL

    SELECT
        'Order Lines',
        (SELECT COUNT(*) FROM staging.vw_order_lines_clean),
        (SELECT COUNT(*) FROM core.order_lines)

)

SELECT
    dataset,
    source_count,
    target_count,

    target_count - source_count AS record_difference,

    CASE
        WHEN source_count = target_count THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM RecordCounts;

GO



-- 8.13. Preview loaded core data

SELECT TOP (10) *
FROM core.customers
ORDER BY customer_id;


SELECT TOP (10) *
FROM core.products
ORDER BY product_id;


SELECT *
FROM core.tags
ORDER BY tag_id;


SELECT TOP (10) *
FROM core.product_tags
ORDER BY product_id, tag_id;


SELECT TOP (10) *
FROM core.orders
ORDER BY order_id;


SELECT TOP (10) *
FROM core.order_lines
ORDER BY order_line_id;

GO



-- 8.14. Preview the complete relational sales structure

SELECT TOP (30)

    o.order_reference,

    o.original_order_date,

    o.odoo_order_date,

    o.order_status,

    c.customer_name,

    c.customer_segment,

    p.internal_reference,

    p.product_name,

    p.product_category,

    ol.quantity,

    ol.unit_price,

    ol.discount_percentage,

    ol.subtotal,

    ol.margin,

    ol.margin_ratio

FROM core.order_lines AS ol

INNER JOIN core.orders AS o
    ON ol.order_id = o.order_id

INNER JOIN core.customers AS c
    ON o.customer_id = c.customer_id

INNER JOIN core.products AS p
    ON ol.product_id = p.product_id

ORDER BY
    o.order_reference,
    ol.order_line_id;

GO



-- ============================================================
-- DATA LOAD SUMMARY
-- ============================================================

/*
    LOAD STRATEGY:

    Initial full load from transformed staging views
    into the normalized core relational model.


    LOAD ORDER:

    1. Customers
    2. Products
    3. Tags
    4. Product Tags
    5. Orders
    6. Order Lines


    EXPECTED RECORD COUNTS:

    Customers:       30
    Products:        20
    Tags:             5
    Product Tags:    45
    Orders:         122
    Order Lines:    320

    Total records:  542


    DATA INTEGRITY MECHANISMS:

    - Transactional data loading
    - TRY CATCH error handling
    - XACT_ABORT
    - Duplicate load prevention
    - Surrogate key lookup
    - Source and target record count validation
    - Financial reconciliation
    - Order header and line reconciliation
    - Primary and foreign key constraints
    - Unique and check constraints


    HISTORICAL DATA PRESERVATION:

    - Original ERP external identifiers
    - Original simulated order dates
    - Exported ERP order dates
    - Historical order statuses
    - Historical transaction prices and discounts
    - Historical financial values and margins
    - Missing historical pricelist information


    CURRENT LIMITATIONS:

    - Initial full load only
    - Fixed demonstration dataset record counts
    - No incremental loading mechanism
    - No persistent ETL execution log
    - No concurrent load orchestration


     COMPLETED SUCCESSFULLY

    Source records: 542
    Target records: 542
    Record difference: 0

    Tables loaded: 6
    Errors: 0
    SQL Server warning messages: 4

    All pre-commit validations passed.
    Transaction committed successfully.

    WARNING NOTES:

    SQL Server reported NULL elimination
    during aggregate or SET operations.

    The likely source is the product tag
    normalization logic, which intentionally
    handles NULL values in the ERP export.

    No load failure was reported.
*/

GO

-- ============================================================
-- 10. FINAL RELATIONAL MODEL DOCUMENTATION
-- ============================================================

/*

    PROJECT:
    ABC Meble ERP & Business Analytics

    FILE:
    06_create_relational_model.sql

    DATABASE:
    Microsoft SQL Server - Practice2

    SCHEMA:
    core


    ========================================================
    PROJECT OBJECTIVE
    ========================================================

    Create a normalized relational data model based on
    transformed ERP data exported from Odoo.

    The model provides a reliable foundation for business
    analytics, sales reporting and Power BI dashboards.


    ========================================================
    RELATIONAL MODEL STRUCTURE
    ========================================================

    Master Data Tables:

    - core.customers
    - core.products
    - core.tags

    Transactional Tables:

    - core.orders
    - core.order_lines

    Bridge Table:

    - core.product_tags


    ========================================================
    EXPECTED MODEL STATISTICS
    ========================================================

    Customers:                    30
    Products:                     20
    Tags:                          5
    Product-tag relationships:    45
    Sales documents:             122
    Order lines:                 320

    Total records:               542
    Total tables:                  6
    Total columns:                51

    Primary keys:                  6
    Foreign keys:                  5
    Unique constraints:           11
    Check constraints:            31

    Total constraints:            53

    Clustered indexes:             6
    Nonclustered indexes:         16

    Total indexes:                22


    ========================================================
    MODEL DESIGN DECISIONS
    ========================================================

    - Separate master and transactional data.

    - Use integer surrogate primary keys.

    - Preserve original ERP external identifiers.

    - Preserve normalized source identifiers.

    - Enforce referential integrity using foreign keys.

    - Implement a many-to-many relationship between
      products and tags using a bridge table.

    - Preserve historical transaction prices,
      discounts and financial values.

    - Preserve original and standardized order statuses.

    - Preserve original simulated dates and exported
      ERP order dates as separate attributes.

    - Prevent invalid quantities, discounts and
      inconsistent financial calculations.

    - Allow negative margins for business analysis.

    - Avoid unnecessary and redundant indexes.


    ========================================================
    DATA LOAD STRATEGY
    ========================================================

    Initial full load from transformed staging views.

    All target tables are populated within a single
    transaction.

    Data loading includes:

    - Source record count validation
    - Target table verification
    - Surrogate key lookup
    - Duplicate load prevention
    - TRY CATCH error handling
    - Transaction rollback
    - Financial reconciliation
    - Pre-commit validation


    ========================================================
    DATA QUALITY VALIDATION
    ========================================================

    Validation scope:

    - Record count reconciliation
    - Source-to-target record comparison
    - Primary and business key uniqueness
    - Referential integrity
    - Constraint availability and integrity
    - Financial consistency
    - Business rule validation
    - Historical data completeness
    - Index availability


    ========================================================
    KNOWN DATA LIMITATIONS
    ========================================================

    1. Historical Order Pricelists

       Historical pricelist information is missing
       for 120 sales documents.

       Missing values are preserved as NULL.

       The customer's current pricelist must not be
       interpreted as the historical order pricelist.


    2. Original Simulated Order Dates

       Original simulated dates were recovered
       for 120 out of 122 sales documents.

       Documents without original simulated dates:

       - S00493
       - S00494

       These documents must be excluded from simulated
       historical time-series analysis.


    3. Negative Margin Prevention

       Standard Odoo Sales configuration did not
       prevent negative margin transactions during UAT.

       Negative margins are intentionally allowed
       in the analytical model to support detection
       and business analysis.


    4. Revenue Recognition

       Confirmed sales orders represent confirmed
       order value, not necessarily invoiced revenue.

       Invoice and payment data are outside the
       current project scope.


    5. Data Loading

       The current implementation supports an
       initial full load only.

       Incremental loading, change tracking and
       persistent ETL execution logs are not implemented.


    6. Index Performance

       The demonstration dataset is relatively small.

       Index performance benefits require evaluation
       using representative queries and execution plans.


    7. Source Data Characteristics

       The dataset contains synthetic business data
       created for demonstration and portfolio purposes.

       Analytical findings do not represent the
       performance of an actual furniture company.


    ========================================================
    FINAL VALIDATION RESULTS
    ========================================================

    Data load status:       COMPLETED

    Passed checks:          COMPLETED AND VERIFIED
    Warning checks:         COMPLETED AND VERIFIED
    Failed checks:          COMPLETED AND VERIFIED

    Relational model status:
    Pending final validation confirmation.


    ========================================================
    NEXT PROJECT PHASE
    ========================================================

    Business Analytics and Reporting

    07_sales_analysis.sql
    08_customer_analysis.sql
    09_product_analysis.sql
    10_profitability_analysis.sql
    11_discount_analysis.sql
    12_reporting_views.sql

*/

GO