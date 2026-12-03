USE Practice2;
GO

-- Project: ABC Meble ERP & Business Analytics
-- File: 02_create_staging_tables.sql
-- Purpose: Create staging tables for raw ERP data

-- 1. Customer master data
CREATE TABLE staging.customers (
    external_id     NVARCHAR(150),
    customer_name   NVARCHAR(255),
    city            NVARCHAR(100),
    country         NVARCHAR(100),
    tags            NVARCHAR(255),
    pricelist       NVARCHAR(255)
);
GO

-- 2. Product master data
CREATE TABLE staging.products (
    external_id       NVARCHAR(150),
    product_name      NVARCHAR(255),
    internal_reference NVARCHAR(50),
    product_category  NVARCHAR(150),
    sales_price       NVARCHAR(50),
    cost              NVARCHAR(50),
    tags              NVARCHAR(255),
    product_type      NVARCHAR(100)
);
GO

-- 3. Sales order headers
CREATE TABLE staging.orders (
    external_id          NVARCHAR(150),
    order_reference      NVARCHAR(50),
    customer_name        NVARCHAR(255),
    customer_external_id NVARCHAR(150),
    order_date           NVARCHAR(50),
    order_status         NVARCHAR(100),
    pricelist            NVARCHAR(255),
    untaxed_amount       NVARCHAR(50),
    taxes                NVARCHAR(50),
    total_amount         NVARCHAR(50),
    margin               NVARCHAR(50),
    margin_percentage    NVARCHAR(50),
    customer_reference   NVARCHAR(255)
);
GO

-- 4. Sales order line items
CREATE TABLE staging.order_lines (
    order_external_id    NVARCHAR(150),
    order_reference      NVARCHAR(50),
    line_external_id     NVARCHAR(150),
    line_order_reference NVARCHAR(50),
    product_name         NVARCHAR(255),
    internal_reference   NVARCHAR(50),
    quantity             NVARCHAR(50),
    unit_price           NVARCHAR(50),
    discount_percentage  NVARCHAR(50),
    subtotal             NVARCHAR(50),
    margin               NVARCHAR(50),
    margin_percentage    NVARCHAR(50)
);
GO

-- 5. Original quotation import data
CREATE TABLE staging.original_quotations (
    external_id          NVARCHAR(150),
    customer_external_id NVARCHAR(150),
    original_order_date  NVARCHAR(50),
    product_name         NVARCHAR(255),
    quantity             NVARCHAR(50),
    unit_price           NVARCHAR(50),
    discount_percentage  NVARCHAR(50)
);
GO


-- Add technical row identifiers for data transformation

ALTER TABLE staging.customers
ADD staging_row_id INT IDENTITY(1,1);

ALTER TABLE staging.products
ADD staging_row_id INT IDENTITY(1,1);

ALTER TABLE staging.orders
ADD staging_row_id INT IDENTITY(1,1);

ALTER TABLE staging.order_lines
ADD staging_row_id INT IDENTITY(1,1);

ALTER TABLE staging.original_quotations
ADD staging_row_id INT IDENTITY(1,1);
GO



