# ERP Configuration — ABC Meble

[Back to project overview](../README.md)

## 1. Environment and scope

The demonstration uses the Odoo Sales module with a fictional furniture company. Configuration covers master data, pricelists, quantity discounts, quotation templates, quotation validity and margin tracking. No custom negative-margin blocking mechanism or live SQL integration is implemented.

## 2. Master data

| Object | Configuration |
|---|---|
| Customers | 30 records: 18 B2B and 12 B2C |
| Customer segmentation | B2B/B2C contact tags |
| Products | 20 goods with unique SKUs ABC-001 through ABC-020 |
| Categories | Desks, Chairs, Storage, Tables, Accessories |
| Tags | Premium, Economy, Ergonomic, Home Office, Office |
| Product-tag assignments | 45 relationships |
| Currency | PLN |

Customer segmentation uses tags because the company-type field was not available for the attempted import. Tags represent commercial segments, not legal entity types.

Example master data (PLN, excluding tax):

| Product | Catalog price | Cost |
|---|---:|---:|
| Biurko Standard | 500 | 320 |
| Biurko Premium | 900 | 600 |
| Krzesło Office | 300 | 180 |
| Krzesło Ergonomic | 650 | 420 |
| Regał Basic | 400 | 250 |

## 3. Pricelists and pricing rules

| Pricelist | Scope | Minimum quantity | Discount |
|---|---|---:|---:|
| B2C – Retail Pricelist | All products | 1 | 0% |
| B2C – Retail Pricelist | Biurko Premium | 5 | 20% |
| B2B – Wholesale Pricelist | All products | 1 | 10% |
| B2B – Wholesale Pricelist | Biurko Premium | 5 | 20% |
| B2B – Wholesale Pricelist | Chairs category | 10 | 15% |

Rules are not cumulative. Quantity thresholds apply to the relevant product line, not the combined quantity of unrelated products. Customers are assigned the appropriate segment pricelist.

### Pricing acceptance examples

| Segment | Product | Quantity | Expected effective unit price (PLN) |
|---|---|---:|---:|
| B2C | Biurko Standard | 1 | 500 |
| B2B | Biurko Standard | 1 | 450 |
| B2B | Biurko Premium | 4 | 810 |
| B2B | Biurko Premium | 5 | 720 |
| B2C | Biurko Premium | 4 | 900 |
| B2C | Biurko Premium | 5 | 720 |
| B2B | Krzesło Office | 9 | 270 |
| B2B | Krzesło Office | 10 | 255 |
| B2C | Krzesło Office | 10 | 300 |

These are configured-rule acceptance expectations, not evidence that every imported historical order was priced by those rules. Historical imports contain explicit unit prices and discounts. The discount validity start date was corrected during testing.

## 4. Quotation templates

Default quotation validity: **14 days**.

| Template | Product composition |
|---|---|
| Office Starter Pack | 1 Biurko Standard, 1 Krzesło Office, 1 Regał Basic |
| Premium Office Pack | 1 Biurko Premium, 1 Krzesło Ergonomic |
| Business Office Pack | 5 Biurko Premium, 5 Krzesło Office, 2 Regał Basic |

Templates standardize recurring product combinations; applicable customer pricing is evaluated during quotation preparation.

## 5. Sales workflow

```mermaid
flowchart TD
    A[Select customer] --> B[Create quotation]
    B --> C[Select products and quantities]
    C --> D[Apply applicable pricing]
    D --> E[Review margin and quotation]
    E --> F{Customer decision}
    F -->|Accepted| G[Confirm sales order]
    F -->|Pending| H[Keep open quotation]
    F -->|Cancelled| I[Cancel document]
```

Margin tracking is enabled. Reviewing the margin is a process step, not an automated approval gate. TC-024 showed that a negative-margin transaction could still proceed.

## 6. Import and export design

Master data and synthetic quotations were imported into Odoo. Product names were used for order line import after template external IDs failed to resolve to product variants. Document statuses were assigned manually for the demonstration.

| Export file | Purpose |
|---|---|
| [customers.xlsx](../data/raw/customers.xlsx) | Customer master data |
| [products.xlsx](../data/raw/products.xlsx) | Product master data and tags |
| [orders.xlsx](../data/raw/orders.xlsx) | Sales document headers |
| [order_lines.xlsx](../data/raw/order_lines.xlsx) | Sales document lines |
| [03_quotations_corrected.csv](../data/raw/03_quotations_corrected.csv) | Original synthetic quotation data and dates |

The exported dataset contains 122 documents and 320 lines. Original simulated dates are available for 120 documents. Odoo confirmation changed order dates, so both date fields are retained in SQL. Historical pricelists are missing for 120 documents; their exact absence mechanism has not been independently established.

## 7. Fit-gap and release boundaries

| Area | Result |
|---|---|
| Customer and product master data | Configured |
| Segment pricing and quantity discounts | Configured and functionally tested |
| Quotation templates and validity | Configured and functionally tested |
| Margin visibility | Configured |
| Negative-margin prevention | Open functional gap; additional validation or approval proposed |
| SQL reporting | Manual export and full-load workflow |
| Historical pricelist traceability | Incomplete source information |

The configuration and test outcomes reflect the project author's recorded implementation. This document is a configuration summary, not a complete Odoo installation or deployment guide.

See [business requirements](01_business_requirements.md) and [business insights](03_business_insights.md).
