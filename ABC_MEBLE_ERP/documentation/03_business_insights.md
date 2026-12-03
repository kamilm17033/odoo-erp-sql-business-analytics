# Business Insights — ABC Meble

[Back to project overview](../README.md) | [SQL analysis](../sql/07_business_analysis.sql)

## 1. Analytical basis

The analysis uses the synthetic Odoo exports and original quotation CSV provided with the project. The reference figures below were independently recalculated from the latest supplied exports using customer external IDs, order references and original quotation external IDs. The T-SQL script provides the corresponding analytical workflow; it was not executed against a live SQL Server during this document preparation.

Confirmed orders are identified by the exported `Sales Order` status (normalized to `CONFIRMED` in SQL). All monetary amounts are in PLN excluding tax unless otherwise stated. Header amounts are aggregated at order grain; product values are aggregated at order-line grain.

## 2. Executive summary

| KPI | Result |
|---|---:|
| Sales documents | 122 |
| Confirmed orders | 80 |
| Open quotations | 21 |
| Cancelled documents | 21 |
| Confirmed net order value | 857,072.00 |
| Confirmed order margin | 278,637.00 |
| Weighted margin | 32.51% |
| Average confirmed order value | 10,713.40 |
| Customers with confirmed orders | 28 |
| Open quotation net value | 154,269.50 |

Weighted margin is total confirmed margin divided by total confirmed net order value, rather than an average of individual margin percentages. Confirmed order value is not invoiced revenue or cash received.

## 3. Customer segmentation

| Segment | Confirmed net order value | Share |
|---|---:|---:|
| B2B | 783,714.00 | 91.44% |
| B2C | 73,358.00 | 8.56% |
| Total | 857,072.00 | 100.00% |

**Observation:** B2B dominates the simulated confirmed order value.

**Potential action:** Monitor customer concentration and account-level profitability before deciding whether to prioritize B2B acquisition or retention. Segment share alone does not establish which segment offers better returns.

## 4. Product performance

Top five products by confirmed net order-line value:

| Rank | SKU | Product | Net value |
|---:|---|---|---:|
| 1 | ABC-016 | Stół konferencyjny (Conference table) | 144,560.00 |
| 2 | ABC-007 | Biurko elektryczne (Electric desk) | 130,320.00 |
| 3 | ABC-014 | Szafa aktowa (Filing cabinet) | 73,767.50 |
| 4 | ABC-002 | Biurko Premium (Premium desk) | 63,990.00 |
| 5 | ABC-004 | Krzesło Ergonomic (Ergonomic chair) | 56,420.00 |

**Observation:** The conference table and electric desk are the leading products by net order value.

**Potential action:** Review product margins, stock availability and fulfillment constraints before prioritizing these products. The ranking measures value, not profit or units sold.

## 5. Monthly confirmed order value

The monthly analysis uses original simulated dates, not the dates overwritten during Odoo confirmation.

| Month | Net value (PLN) |
|---|---:|
| June 2026 | 197,771.00 |
| July 2026 | 137,889.00 |
| August 2026 | 216,698.00 |
| September 2026 | 96,590.50 |
| October 2026 | 142,457.00 |
| November 2026 | 65,666.50 |
| Total | 857,072.00 |

**Observation:** August has the highest simulated confirmed order value. November is the lowest; the original simulated dataset ends on November 22, so the final month is not a full-month comparison.

**Potential action:** Monitor monthly value, order volume and average order value together. Do not infer seasonality from six synthetic months.

## 6. Quotation effectiveness

| Status | Documents | Share |
|---|---:|---:|
| Confirmed | 80 | 65.57% |
| Open | 21 | 17.21% |
| Cancelled | 21 | 17.21% |

The confirmed share among confirmed and cancelled documents is 80 / 101 = 79.21%. This is a closed-status proxy, not a measured historical quotation conversion rate. Percentages may not sum to exactly 100% due to rounding.

**Observation:** Open quotations represent PLN 154,269.50 in potential order value.

**Potential action:** Review quotation validity and follow-up priorities. Open quotation value is not guaranteed future revenue.

## 7. Profitability and discount monitoring

The confirmed-order weighted margin is 32.51%. The SQL analysis includes product/category profitability, discount-level comparisons and negative-margin line detection.

**Potential action:** Introduce margin alerts and an approval process for below-cost transactions. Evaluate discount levels alongside product mix, customer segment and quantities. Descriptive discount comparisons do not establish causal effects.

## 8. Data quality and interpretation limits

- The dataset is synthetic and statuses were assigned for demonstration.
- Original simulated dates are available for 120 of 122 documents. The two unmatched documents are open quotations and are excluded from simulated time trends.
- Historical order pricelists are missing for 120 documents; current customer pricelists must not be treated as historical transaction evidence.
- UAT identified a negative-margin prevention gap; automated blocking is not implemented.
- No invoicing, payment, inventory or fulfillment data is included in this analysis.
- The recommendations illustrate potential business applications, not actions taken by a real company.

## 9. Reproduction

Follow the [project setup instructions](../README.md), load the provided data into the core model and execute [07_business_analysis.sql](../sql/07_business_analysis.sql). Compare the SQL output with the reference figures in this document before treating the database execution as independently verified.
