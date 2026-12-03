# Business Requirements — ABC Meble

[Back to project overview](../README.md)

## 1. Business context

ABC Meble is a fictional furniture retailer serving business (B2B) and individual (B2C) customers. The simulated company moves from spreadsheet-based sales management to centralized ERP sales processes and SQL-based reporting.

The project addresses inconsistent master data, pricing and quotation practices, limited profitability monitoring and manual reporting. All business data is synthetic.

## 2. Scope and stakeholders

The scope includes Odoo Sales configuration, customer and product master data, quotations, pricing, functional testing, manual exports and SQL Server analytics. Illustrative stakeholder roles are sales staff, sales management, master data administrators and reporting analysts; these are not actual project participants.

Inventory fulfillment, invoicing, payments, production, live integration and Power BI are outside this release.

## 3. Requirements and acceptance criteria

The following register documents the requirements and acceptance criteria used in the simulated implementation. Test references correspond to the project's UAT scenarios.

| ID | Business requirement | Acceptance criteria | UAT reference | Outcome |
|---|---|---|---|---|
| BR-01 | Unique product identifiers | Each product has a distinct, populated SKU; the SQL model enforces uniqueness. | TC-001 | Met in demonstration |
| BR-02 | Customer segmentation | Customers are classified as B2B or B2C using tags; segmentation is retained in SQL. | TC-002 | Met |
| BR-03 | Standard quotation validity | New quotations have a default validity of 14 days. | TC-018 | Met |
| BR-04 | Premium desk volume discount | A quantity of at least five Premium Desks receives a 20% discount under the configured rules. | TC-007–010, TC-017 | Met |
| BR-05 | Dedicated B2B pricing | B2B customers receive the wholesale pricelist, with a 10% base discount and a 15% chair discount at ten units of the same product. | TC-004–006, TC-011–013 | Met |
| BR-06 | Prevent below-cost transactions | A negative-margin transaction should be blocked or routed for approval. | TC-022–024 | Gap: detection available, prevention not implemented |
| BR-07 | Exclude cancelled sales | Confirmed-order reporting excludes cancelled documents and open quotations. | TC-025 | Met |
| BR-08 | Sales and profitability reporting | Report confirmed order value, margin and performance by customer segment, product and category. | TC-026; SQL analysis | Met for demonstration |
| BR-09 | Quotation effectiveness | Report document status distribution and confirmed share; distinguish these from a true historical conversion funnel. | SQL analysis | Partial: snapshot proxy only |
| BR-10 | Data export | Export master and transactional data and load validated records into SQL Server. | TC-027 | Met for manual full load |

## 4. Supporting functional requirements

- Maintain product categories and reusable product tags (TC-003).
- Create, confirm and cancel quotations and recalculate pricing when quantities change (TC-014–017).
- Provide Office Starter, Premium Office and Business Office quotation templates (TC-019–021).
- Display transaction margin and support monitoring of negative margins (TC-022–024).

## 5. Data and reporting requirements

- Preserve ERP identifiers and enforce referential integrity in the relational model.
- Reconcile order header net amounts and margins with order lines.
- Preserve missing historical pricelists as NULL rather than infer them from current customer settings.
- Retain both exported Odoo order dates and recovered original simulated dates.
- Exclude documents without original simulated dates from simulated time trends.
- Distinguish confirmed order value from invoiced revenue or cash receipts.

## 6. Acceptance summary and outstanding gaps

The project author's reported UAT outcome is 26 passed and one failed out of 27 tests (96.30%). TC-024 identified the negative-margin prevention gap. A validation or approval workflow is proposed, not implemented. Historical quotation conversion cannot be reconstructed from a single status snapshot.

The release demonstrates the configured sales workflow and reproducible SQL analysis from exported files. It is not a production deployment or formal client acceptance.

See [ERP configuration](02_erp_configuration.md) and [business insights](03_business_insights.md).
