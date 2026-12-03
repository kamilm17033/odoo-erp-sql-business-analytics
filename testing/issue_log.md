# Issue Log — ABC Meble

[Project overview](../README.md) · [Business requirements](../documentation/01_business_requirements.md) · [UAT register](uat_test_cases.xlsx)

## Overview

This retrospective register documents issues encountered during the simulated Odoo Sales implementation and SQL data preparation. Statuses distinguish fixes, workarounds and unresolved limitations. Severity and issue dates are not assigned retrospectively without supporting records.

| ID | Area | Issue | Status |
|---|---|---|---|
| ISSUE-001 | Pricing | Premium Desk volume discount not applied | Resolved |
| ISSUE-002 | Master data | Company-type field unavailable for import | Workaround applied |
| ISSUE-003 | Import | Product external ID mismatch | Workaround applied |
| ISSUE-004 | Sales workflow | Status assignment required manual processing | Workaround applied |
| ISSUE-005 | Margin control | Negative-margin transaction allowed | Open functional gap |
| ISSUE-006 | Dates | Confirmation changed exported order dates | Workaround applied |
| ISSUE-007 | Pricing history | Missing historical order pricelists | Open data limitation |

## ISSUE-001 — Quantity discount validity

- **Observed:** The 20% Premium Desk discount did not initially apply at the intended quantity threshold.
- **Cause:** The validity start date of the pricing rule prevented it from applying in the test context.
- **Resolution:** Corrected the validity start date and retested the pricing rules.
- **Acceptance:** Five units receive an effective net unit price of PLN 720 under the configured rule. Pricing tests were reported as passed.
- **Traceability:** BR-04; TC-007–010, TC-017.

## ISSUE-002 — Customer company type import

- **Observed:** The `is_company` field was unavailable for the attempted import.
- **Workaround:** Used B2B/B2C contact tags to represent commercial segmentation and assigned customer pricelists accordingly.
- **Residual limitation:** Commercial segment tags do not establish legal entity type.
- **Traceability:** BR-02, BR-05; TC-002, TC-004.

## ISSUE-003 — Product identifier mismatch

- **Observed:** Order line imports could not resolve product template external IDs as product variant references.
- **Cause:** `product.template` and `product.product` identifiers refer to different Odoo models.
- **Workaround:** Imported order lines using product names. The downstream SQL model uses unique SKUs for product mapping.
- **Residual risk:** Name-based import depends on unambiguous product names; variant-level identifiers would be preferable for a repeatable integration.
- **Traceability:** BR-01, BR-10.

## ISSUE-004 — Manual sales document status assignment

- **Observed:** The status plan was not used as a direct import of final document states.
- **Workaround:** Confirmed and cancelled documents manually in Odoo for the simulated scenario.
- **Residual limitation:** Status distribution is synthetic and represents a snapshot, not an observed historical conversion funnel.
- **Traceability:** BR-07, BR-09; TC-014–016, TC-025.

## ISSUE-005 — Negative-margin prevention

- **Observed:** A below-cost transaction was allowed during TC-024.
- **Expected:** Block the transaction or require approval.
- **Actual:** Margin visibility did not prevent the transaction from proceeding.
- **Proposed remediation:** Add a validation or approval mechanism appropriate to the deployment environment. This was not implemented.
- **Retest criteria:** Below-cost transactions are blocked or routed for approval; permitted transactions continue normally.
- **Residual limitation:** SQL analytics can detect negative margins but cannot prevent transactions in Odoo.
- **Traceability:** BR-06; TC-024 (FAIL).

## ISSUE-006 — Original order date preservation

- **Observed:** Manual confirmation changed exported Odoo order dates.
- **Workaround:** Recover original simulated dates by matching external IDs to the original quotation dataset. Preserve both `odoo_order_date` and `original_order_date` in the core model.
- **Residual limitation:** 120 of 122 documents have original simulated dates. S00493 and S00494 do not; exclude them from simulated time trends rather than invent dates.
- **Traceability:** BR-08, BR-10; SQL validation and transformation.

## ISSUE-007 — Missing historical pricelists

- **Observed:** Historical order pricelist information is missing for 120 documents.
- **Cause:** Not independently established. The import of explicit prices and discounts without pricelist references is a possible explanation, not a confirmed root cause.
- **Treatment:** Preserve missing values as NULL. Retain the customer's current pricelist separately; do not substitute it for historical pricing evidence.
- **Proposed remediation:** Capture and validate transaction-level pricelist references during future imports and exports.
- **Traceability:** BR-05, BR-08, BR-10; SQL validation and transformation.

## Release decision

The simulated release retains the negative-margin prevention gap and documented source-data limitations. The reported UAT outcome is 26 passed and one failed out of 27 cases. This register is a retrospective project record, not a production incident log or formal client sign-off.
