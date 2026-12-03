# ABC Meble — ERP Implementation & SQL Business Analytics

## Project Overview

ABC Meble is an end-to-end portfolio project simulating an ERP sales implementation for a fictional furniture company.

The project combines business requirements analysis, ERP system configuration, functional testing, data migration, relational database design, data quality validation and business analytics.

The main objective was to simulate a transition from spreadsheet-based sales management to a structured ERP environment supported by SQL-based analytical reporting.

All business data used in this project is synthetic and was created for educational and demonstration purposes.

---

## Business Context

ABC Meble is a fictional furniture company serving both individual customers (B2C) and business customers (B2B).

The company required a centralized solution to manage customer and product master data, standardize pricing policies, improve sales processes and support business decision-making.

### Identified Business Problems

- Fragmented customer and product data.
- Inconsistent pricing and discount policies.
- Limited control over sales profitability.
- Lack of standardized quotation processes.
- Limited visibility into sales performance.
- Manual and time-consuming reporting.

### Business Objectives

- Centralize customer and product master data.
- Implement unique product identifiers (SKUs).
- Introduce B2B and B2C customer segmentation.
- Configure standardized pricing and discount rules.
- Improve quotation and sales order management.
- Monitor transaction profitability.
- Establish a reliable SQL reporting foundation.
- Support data-driven business decisions.

---

## Technology Stack

| Technology | Application |
|---|---|
| Odoo ERP | Sales process configuration and master data management |
| Microsoft SQL Server | Relational database and analytical environment |
| T-SQL | Data validation, transformation, ETL and analytics |
| SQL Server Management Studio | Database development and administration |
| Microsoft Excel | Data preparation and ERP exports |
| CSV / XLSX | Data exchange between ERP and SQL Server |
| GitHub | Project documentation and version control |

---

## Project Architecture

The project follows a structured data processing workflow, starting with ERP configuration and ending with SQL-based business analytics.

```mermaid
flowchart TD
    A[Business Requirements] --> B[Odoo ERP Configuration]
    B --> C[Functional Testing - UAT]
    C --> D[CSV / XLSX Data Export]
    D --> E[SQL Server - Staging Layer]
    E --> F[Data Quality Validation]
    F --> G[Data Transformation]
    G --> H[Core Relational Model]
    H --> I[SQL Business Analytics]
    I --> J[Business Insights]
```

Data extraction from Odoo is performed manually using CSV and XLSX exports. The project does not require a live connection between Odoo and SQL Server.

---

## ERP Implementation

The ERP implementation was performed using the Odoo Sales module.

### Master Data Management

- Customer and product master data configuration.
- Unique internal product references (SKUs).
- B2B and B2C customer segmentation.
- Product categories and tags.
- Product sales prices and costs.

### Pricing and Discount Configuration

| Pricing Rule | Configuration |
|---|---|
| B2C Retail Pricelist | Standard catalog prices |
| B2B Wholesale Pricelist | 10% standard discount |
| Premium Desk Discount | 20% discount for a minimum quantity of 5 |
| B2B Chair Discount | 15% discount for a minimum quantity of 10 |

Pricing rules were configured and tested for different customer segments and order quantities. Discount rules are not cumulative.

### Sales Process Configuration

- Quotation creation.
- Sales order confirmation.
- Quotation and order cancellation.
- Standard quotation validity of 14 days.
- Quantity-based pricing rules.
- Quotation templates.
- Sales margin tracking.

### Quotation Templates

- Office Starter Pack.
- Premium Office Pack.
- Business Office Pack.

### Sales Process Workflow

```mermaid
flowchart TD
    A[Customer Selection] --> B[Quotation Creation]
    B --> C[Product Selection]
    C --> D[Pricing and Discount Calculation]
    D --> E[Margin Evaluation]
    E --> F[Quotation Review]
    F --> G{Customer Decision}
    G -->|Accepted| H[Confirmed Sales Order]
    G -->|Pending| I[Open Quotation]
    G -->|Cancelled| J[Cancelled Document]
```

---

## Functional Testing — UAT

User Acceptance Testing was performed to validate the configured ERP functionality against business requirements.

| Test Metric | Result |
|---|---:|
| Total test cases | 27 |
| Passed | 26 |
| Failed | 1 |
| Pass rate | 96.30% |

### Testing Scope

- Customer and product master data.
- Unique product identifiers.
- Customer segmentation and pricelist assignment.
- Quantity-based discounts.
- Quotation creation, confirmation and cancellation.
- Quotation validity and templates.
- Margin calculations.
- Sales reporting and data export.

### Identified Functional Gap

Standard Odoo Sales configuration did not prevent negative-margin transactions during functional testing (TC-024).

### Proposed Improvement

Introduce an additional validation or approval mechanism for transactions with a negative margin. Negative-margin transactions remain supported in the SQL analytical model to enable detection and monitoring.

---

## Dataset Overview

The project uses a synthetic furniture sales dataset including customer and product master data, sales documents, order lines and original simulated quotation dates.

| Metric | Value |
|---|---:|
| Customers | 30 |
| B2B customers | 18 |
| B2C customers | 12 |
| Products | 20 |
| Product categories | 5 |
| Product tags | 5 |
| Product-tag relationships | 45 |
| Sales documents | 122 |
| Order lines | 320 |
| Original simulated documents | 120 |
| Simulated period | June–November 2026 |

### Product Categories

- Desks
- Chairs
- Storage
- Tables
- Accessories

### Product Tags

- Premium
- Economy
- Ergonomic
- Home Office
- Office

---

## SQL Database Architecture

| Schema | Purpose |
|---|---|
| `staging` | Raw data storage, validation and transformation |
| `core` | Normalized relational business data |
| `reporting` | Reserved for future dedicated reporting views |

### Staging Layer

The staging layer stores data imported directly from ERP exports and the original quotation dataset, preserving source data before applying cleaning and transformation rules.

### Transformation Layer

Transformation views prepare data for the relational model. Operations include:

- Data type conversion and text normalization.
- External identifier normalization.
- Date conversion and decimal separator standardization.
- Order status standardization.
- Product tag normalization.
- Customer and product relationship mapping.
- Original simulated date recovery.
- Discount percentage normalization.
- Missing value handling.

### Core Layer

The core layer stores validated and transformed data in a normalized relational model, separating master data, transactional data and many-to-many relationships.

---

## Relational Data Model

| Table | Description | Records |
|---|---|---:|
| `core.customers` | Customer master data | 30 |
| `core.products` | Product master data | 20 |
| `core.tags` | Product tag dictionary | 5 |
| `core.product_tags` | Product-tag relationships | 45 |
| `core.orders` | Sales document headers | 122 |
| `core.order_lines` | Individual order lines | 320 |
| **Total** | | **542** |

### Entity Relationship Diagram

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    ORDERS ||--o{ ORDER_LINES : contains
    PRODUCTS ||--o{ ORDER_LINES : references
    PRODUCTS ||--o{ PRODUCT_TAGS : has
    TAGS ||--o{ PRODUCT_TAGS : categorizes

    CUSTOMERS {
        int customer_id PK
        string external_id UK
        string source_id UK
        string customer_name
        string customer_segment
        string customer_pricelist
    }
    PRODUCTS {
        int product_id PK
        string external_id UK
        string source_id UK
        string internal_reference UK
        string product_name
        string product_category
        decimal sales_price
        decimal cost
    }
    TAGS {
        int tag_id PK
        string tag_name UK
    }
    PRODUCT_TAGS {
        int product_id PK, FK
        int tag_id PK, FK
    }
    ORDERS {
        int order_id PK
        int customer_id FK
        string external_id UK
        string order_reference UK
        datetime odoo_order_date
        datetime original_order_date
        string order_status
        decimal untaxed_amount
        decimal taxes
        decimal total_amount
        decimal margin
    }
    ORDER_LINES {
        int order_line_id PK
        int order_id FK
        int product_id FK
        decimal quantity
        decimal unit_price
        decimal discount_percentage
        decimal subtotal
        decimal margin
    }
```

The diagram presents the main analytical attributes rather than every physical table column.

### Model Design Principles

- Separation of master and transactional data.
- Integer surrogate primary keys.
- Preservation of original ERP identifiers.
- Referential integrity using foreign keys.
- Unique business identifiers.
- Many-to-many relationships using a bridge table.
- Historical transaction value preservation.
- Standardized sales document statuses.
- Financial consistency checks.
- Controlled handling of missing source values.

### Database Objects

| Object | Count |
|---|---:|
| Core tables | 6 |
| Primary keys | 6 |
| Foreign keys | 5 |
| Unique constraints | 11 |
| Check constraints | 31 |
| Total constraints | 53 |
| Clustered indexes | 6 |
| Nonclustered indexes | 16 |
| Total indexes | 22 |

---

## ETL Process

### Extract

Business data is exported from Odoo using CSV and XLSX files. The original simulated quotation dataset is retained to recover historical analytical dates.

### Transform

Raw data is validated, cleaned and standardized using T-SQL transformation views to prepare it for the normalized relational model.

### Load

Transformed data is loaded into the core tables within a single SQL Server transaction. The loading process includes:

- Source record count validation.
- Target table verification.
- Surrogate key lookup.
- Duplicate load prevention.
- TRY...CATCH error handling.
- Transaction rollback.
- Financial reconciliation.
- Pre-commit validation.

The initial load was successfully completed in SSMS. The current implementation supports an initial full load. Incremental loading is outside the current project scope.

---

## Data Quality and Validation

| Validation Area | Purpose |
|---|---|
| Record counts | Verify dataset completeness |
| Uniqueness | Detect duplicate identifiers |
| Referential integrity | Detect missing relationships |
| Data types | Identify invalid numeric and date values |
| Business rules | Validate quantities, prices and discounts |
| Financial consistency | Reconcile order headers and order lines |
| Historical completeness | Monitor missing dates and pricelists |
| Source-to-target reconciliation | Verify transformed data consistency |
| Constraint validation | Verify database integrity |
| Index validation | Verify index availability |

### Known Data Quality Limitations

#### Missing Historical Pricelists

Historical order pricelist information is missing for 120 sales documents. Missing values are preserved as NULL. The customer's current pricelist is not used as a replacement for historical transaction information.

#### Original Order Dates

Odoo confirmation changed order dates during the simulated sales process. Original simulated dates were recovered for 120 out of 122 sales documents. The remaining two documents do not have original simulated dates and are excluded from historical time-series analysis.

Both the exported Odoo order date and the original simulated date are preserved in the relational model.

---

## SQL Business Analytics

The analytical layer uses the normalized relational model to answer business questions related to sales, customers, products and profitability.

| Analysis | Business Question |
|---|---|
| Sales Overview | What is the value and profitability of confirmed orders? |
| Order Status Analysis | How are sales documents distributed across statuses? |
| Quotation Analysis | What proportion of documents has been confirmed? |
| Monthly Sales Trends | How does confirmed order value change over time? |
| Customer Segmentation | How do B2B and B2C customers differ? |
| Product Performance | Which products generate the highest order value? |
| Customer Ranking | Which customers contribute the most order value? |
| Category Profitability | Which product categories are the most profitable? |
| Discount Analysis | How does profitability differ across discount levels? |
| Negative Margin Detection | Are there potentially unprofitable transactions? |
| Historical Completeness | What source limitations may affect reporting? |

### SQL Techniques

- INNER JOIN and LEFT JOIN.
- Aggregate functions and conditional aggregation.
- GROUP BY and CASE expressions.
- Common Table Expressions (CTEs) and recursive CTEs.
- Window functions: DENSE_RANK(), LAG(), SUM() OVER().
- NULLIF() and COALESCE().
- Date functions.
- Month-over-month growth calculations.
- Cumulative sales calculations.
- Weighted margin calculations.

---

## Analytical Results

The following reference results summarize the demonstration dataset. The accompanying SQL script provides queries for reproducing and verifying these indicators.

### Sales Performance

| KPI | Result |
|---|---:|
| Total sales documents | 122 |
| Confirmed orders | 80 |
| Open quotations | 21 |
| Cancelled documents | 21 |
| Confirmed net order value | PLN 857,072.00 |
| Confirmed order margin | PLN 278,637.00 |
| Weighted margin | 32.51% |
| Average confirmed order value | PLN 10,713.40 |
| Confirmed document share | 65.57% |
| B2B share of confirmed order value | 91.44% |
| Open quotation net value | PLN 154,269.50 |

Confirmed order value represents the net value of confirmed sales orders, not invoiced revenue.

### Key Business Insights

#### Customer Segment Performance

The B2B segment generates approximately 91% of confirmed order value in the demonstration dataset.

Potential business applications:

- Monitor business customer performance.
- Evaluate customer concentration.
- Support B2B customer relationship management.

#### Product Performance

The conference table and electric desk are the highest-value products in the demonstration dataset.

Potential business applications:

- Monitor product profitability.
- Support product assortment decisions.
- Prioritize inventory availability for high-value products.

#### Open Quotations

Open quotations represent approximately PLN 154,270 in potential net order value.

Potential business applications:

- Monitor open sales opportunities.
- Introduce regular quotation follow-ups.
- Evaluate quotation status and validity.

#### Monthly Sales Trends

August recorded the highest simulated monthly confirmed order value of PLN 216,698.

Potential business applications:

- Monitor monthly performance.
- Compare period-over-period changes.
- Support future sales planning.

#### Profitability Monitoring

The weighted margin of confirmed orders is approximately 32.51%.

Potential business applications:

- Monitor product and category profitability.
- Evaluate discount policies.
- Identify potentially unprofitable transactions.

All analytical observations relate to synthetic data. They demonstrate analytical methods rather than actual business performance or causal relationships.

---

## Repository Structure

```text
odoo-erp-sql-business-analytics/
│
├── README.md
│
├── data/
│   └── raw/
│       ├── customers.xlsx
│       ├── products.xlsx
│       ├── orders.xlsx
│       ├── order_lines.xlsx
│       └── 03_quotations_corrected.csv
│
└── sql/
    ├── 01_create_schemas.sql
    ├── 02_create_staging_tables.sql
    ├── 03_import_data.sql
    ├── 04_data_validation.sql
    ├── 05_data_transformation.sql
    ├── 06_create_relational_model.sql
    └── 07_business_analysis.sql
```

---

## SQL Scripts

| Script | Description |
|---|---|
| [01_create_schemas.sql](sql/01_create_schemas.sql) | Creates the database schemas |
| [02_create_staging_tables.sql](sql/02_create_staging_tables.sql) | Creates raw data staging tables |
| [03_import_data.sql](sql/03_import_data.sql) | Documents manual data import and initial checks |
| [04_data_validation.sql](sql/04_data_validation.sql) | Performs source data quality validation |
| [05_data_transformation.sql](sql/05_data_transformation.sql) | Creates data transformation views |
| [06_create_relational_model.sql](sql/06_create_relational_model.sql) | Creates, loads and validates the relational model |
| [07_business_analysis.sql](sql/07_business_analysis.sql) | Performs SQL-based business analytics |

---

## How to Run the Project

### Prerequisites

- Microsoft SQL Server.
- SQL Server Management Studio (SSMS).
- SQL Server Import and Export Wizard.
- Appropriate Excel and CSV import drivers.
- Demonstration datasets provided in the repository.

### Step 1 — Prepare the Database

Create a dedicated SQL Server database. The original development database was named `Practice2`. Update the database name in the SQL scripts if a different database name is used.

### Step 2 — Create Database Schemas

Execute `01_create_schemas.sql`.

### Step 3 — Create Staging Tables

Execute `02_create_staging_tables.sql`.

### Step 4 — Import Source Data

Import the files located in `data/raw/` using the SQL Server Import and Export Wizard. Follow the import instructions and validation queries provided in `03_import_data.sql`.

### Step 5 — Validate Source Data

Execute `04_data_validation.sql`. Review the validation results and known data limitations.

### Step 6 — Transform Data

Execute `05_data_transformation.sql`. This script creates the transformation views used during the relational model loading process.

### Step 7 — Create and Load the Relational Model

Execute `06_create_relational_model.sql`. The initial load requires empty core tables and the provided demonstration dataset. Execute the transactional loading block as a single batch.

### Step 8 — Perform Business Analytics

Execute `07_business_analysis.sql`. The script generates analytical results related to sales performance, customer segmentation, product performance, profitability and discounts.

A live Odoo connection is not required to reproduce the SQL analysis.

---

## Key Skills Demonstrated

| Area | Skills |
|---|---|
| ERP Configuration | Odoo Sales, master data, pricelists, discounts, quotation templates |
| Business Analysis | Business requirements, process analysis, Fit-Gap analysis |
| Functional Testing | UAT, test scenarios, issue identification |
| Database Design | Relational modeling, normalization, primary and foreign keys |
| SQL Development | T-SQL, joins, CTEs, window functions, aggregations |
| ETL | Data extraction, staging, transformation, transactional loading |
| Data Quality | Completeness, uniqueness, referential integrity, reconciliation |
| Database Integrity | CHECK constraints, UNIQUE constraints, indexes |
| Error Handling | Transactions, TRY...CATCH, rollback |
| Business Analytics | Sales KPIs, customer segmentation, profitability, product ranking |
| Documentation | Technical documentation, business insights, project limitations |

---

## Project Limitations

- All business data is synthetic and intended for educational and demonstration purposes.
- Sales document statuses were assigned as part of the simulated business scenario.
- Confirmed order value does not represent invoiced revenue or cash received.
- Document status proportions do not represent a complete historical quotation conversion funnel.
- Historical time-series analysis uses original simulated order dates.
- Two sales documents do not have original simulated dates.
- Historical pricelist information is missing for 120 sales documents.
- Data extraction from Odoo is manual.
- The ETL process supports an initial full load only.
- Incremental loading and persistent execution logs are not implemented.
- Index performance benefits have not been benchmarked using a production-scale dataset.
- Discount analysis is descriptive and does not establish causal relationships.
- Power BI dashboards are outside the current project scope.

---

## Future Improvements

- Dedicated SQL reporting views.
- Power BI data model and interactive dashboards.
- Automated ERP data extraction.
- Incremental ETL processing.
- Persistent ETL execution logs.
- Automated negative-margin validation.
- Approval workflows for unprofitable transactions.
- Advanced customer segmentation.
- Additional database performance testing.

---

## Project Summary

This project demonstrates a complete simulated workflow from ERP business requirements and system configuration to relational database development and SQL-based business analytics.

It combines functional ERP knowledge with technical data management and analytical skills. The project emphasizes data quality, business process understanding, relational database integrity and reproducible analytical reporting.
