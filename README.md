# Digital Banking | Online Account Opening

**Business analysis portfolio · Individual case study · December 2026**

What should the customer see if the bank opens an account but the app never receives confirmation? This simulated retail banking project follows the request from identity matching to reconciliation. The specifications are in Vietnamese.

## Start with the lost response

![Reconciliation flow](02-process-models/diagrams/bp-02-reconcile.png)

In scenario HS-0007, the customer submits the request again. The service returns the existing application and checks the original instruction. An inconclusive lookup keeps the request pending. When the bank confirms the account, the service records it once. If notification delivery fails, only the notification is retried.

See [SRS, page 61](03-system-specification/srs-acc-r1.pdf#page=61) for the timeline and [page 64](03-system-specification/srs-acc-r1.pdf#page=64) for the decisions still awaiting review.

## Requirements and evidence

| Stage | What to review |
|---|---|
| 01 · Business requirements | [BRD](01-business-requirements/brd-baseline.pdf) · [Stakeholders and RACI](01-business-requirements/stakeholder-raci.pdf) · [Context](01-business-requirements/context-diagram.png) · [As-is](01-business-requirements/as-is-process.png) · [To-be](01-business-requirements/to-be-process.png) |
| 02 · Process models | [Business processes](02-process-models/business-process.pdf) · [Use cases](02-process-models/use-case-catalog.pdf) · [State transitions](02-process-models/state-transition.pdf) · [Initial SRS](02-process-models/srs-outline-r0.pdf) |
| 03 · System specification | [Detailed SRS](03-system-specification/srs-acc-r1.pdf) · [ERD and data dictionary](03-system-specification/data-dictionary-erd.pdf) · [API integration](03-system-specification/api-integration.pdf) · [Sequence diagrams](03-system-specification/diagrams/) |

The scope covers six modules and 13 use cases. Two use cases are specified in detail.

- **UC-ACC-01, pages 17–36** — Match an existing customer record (CIF), check eligibility and prevent duplicate accounts.
- **UC-ACC-02, pages 37–56** — Reconcile uncertain outcomes, escalate unresolved requests and handle late responses.

## Technical artifacts

Review the [OpenAPI contract](03-system-specification/contracts/acc-openapi.yaml) for 15 proposed operations. To explore the sample data, open an empty SQLite database and run these commands in the SQLite CLI from the repository root.

```sql
PRAGMA foreign_keys = ON;
.read 03-system-specification/contracts/acc-schema.sql
.read 03-system-specification/contracts/hs-0007-demo.sql
```

The first checkpoint shows three lookups and no linked account. The second shows one account and one pending notification retry. The script rolls back sample data and leaves the schema in place.

This exercise models data and requirements. No live bank connection or UAT was performed. The proposed acceptance criteria are on page 91 of the SRS.
