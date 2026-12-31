# RetailIQ — Retail Business Intelligence & Analytics Platform

RetailIQ is an evolving portfolio project that uses **MySQL 8.0** and **Python** to model retail transactions and develop analytical capabilities for sales performance, customer value, inventory, returns, data quality, and query engineering.

> **Project status:** Phases 1–2 pass automated MySQL 8.0 validation. Phases 3–4 add advanced sales analytics, RFM segmentation, cohort retention, and customer inactivity analysis; these modules are validated in an isolated MySQL 8.0 CI environment.

[![MySQL 8.0 validation](https://github.com/snehachoudhuri/retail-sales-analysis-sql/actions/workflows/mysql-ci.yml/badge.svg)](https://github.com/snehachoudhuri/retail-sales-analysis-sql/actions/workflows/mysql-ci.yml)

## Business questions

RetailIQ is being built to answer practical retail questions:

- How are net revenue, discounts, and gross profit changing month over month?
- Which products lead their categories, and what share of category revenue do they represent?
- Which customers contribute the most historical spend and order frequency?
- Which stores contribute the most revenue and gross profit?
- Which categories have higher accepted return rates?
- Which discount bands are associated with higher observed sales and profit?
- How long do customers typically take between purchases?
- Which payment methods have the highest paid transaction rate?

## Technology

- **Database:** MySQL 8.0.16+
- **SQL:** DDL, DML, joins, aggregation, constraints, views, CTEs, window functions
- **Data generation:** Python 3.11+ with MySQL Connector/Python
- **Automated validation:** GitHub Actions with an isolated MySQL 8.0 service
- **Business intelligence:** Power BI (dashboard source assets in `powerbi/`)

## Data model

The original relational model contains four core tables:

| Table | Purpose |
|---|---|
| `customers` | Customer name, city, and signup date |
| `products` | Product name, category, and listed price |
| `orders` | Customer, store, order date, and order status |
| `order_items` | Products, quantities, transaction unit prices, unit costs, and discounts |

The enterprise extension adds:

| Table | Purpose |
|---|---|
| `stores` | Physical store locations and online channel |
| `suppliers` | Supplier details and lead times |
| `product_suppliers` | Product sourcing and supplier costs |
| `inventory` | Current stock and reorder thresholds by store/product |
| `inventory_movements` | Opening balances and sales movements |
| `payments` | Payment amount, method, status, and transaction reference |
| `sales_returns` | Return events and reasons |
| `sales_return_items` | Returned quantities and refund amounts by order line |

## Verified synthetic dataset

A fixed seed produces a reproducible dataset in an isolated MySQL CI environment.

| Entity | Verified rows |
|---|---:|
| Customers | 1,000 |
| Products | 150 |
| Orders | 10,000 |
| Order items | 25,047 |
| Stores | 5 |
| Suppliers | 20 |
| Product/supplier links | 281 |
| Store/product inventory balances | 750 |
| Inventory movements | 23,938 |
| Payments | 10,000 |
| Sales returns | 632 |
| Sales return items | 632 |

All records are synthetic and intended for portfolio analysis. They do not represent real customers or a live retailer.

## Repository layout

```text
retail-sales-analysis-sql/
├── 01_schema_and_data.sql
├── 02_analysis_queries.sql
├── 03_data_integrity_and_indexes.sql
├── 04_enterprise_schema.sql
├── 05_advanced_sales_analytics.sql
├── 06_customer_intelligence.sql
├── requirements.txt
├── scripts/
│   ├── __init__.py
│   └── generate_data.py
├── tests/
│   ├── phase_1_validation.sql
│   ├── phase_2_validation.sql
│   ├── phase_3_validation.sql
│   └── phase_4_validation.sql
│   └── test_data_generator.py
└── .github/
    └── workflows/
        └── mysql-ci.yml
```

## Implemented capabilities

### 1. Relational schema and starter sales analysis

The initial scripts create and populate the database, define primary and foreign keys, and demonstrate:

- Filtering and sorting with `WHERE` and `ORDER BY`.
- Combining related records with `INNER JOIN`.
- Order values and non-cancelled revenue with aggregate functions.
- Product/category summaries with `GROUP BY`.
- Repeat-customer analysis with `HAVING`.
- Above-average customer spend with a subquery.
- A reusable order-level sales summary view.

### 2. Data integrity and indexing

`03_data_integrity_and_indexes.sql` diagnoses invalid or missing values, adds CHECK constraints for order status and financial/quantity rules, and adds selected indexes only when missing.

### 3. Enterprise retail model and synthetic data

`04_enterprise_schema.sql` additively adds stores, suppliers, product sourcing, inventory, inventory movements, payments, and returns. It adds store attribution to orders and historical unit costs/discounts to order items.

`scripts/generate_data.py` deterministically expands the starter dataset to 1,000 customers, 150 products, 10,000 orders, and related operational records. It uses stable identifiers and repeat-safe insert/upsert behaviour. Inventory is reconciled from opening stock and non-cancelled sale movements.

### 4. Advanced SQL analytics

`05_advanced_sales_analytics.sql` creates six reusable analytical views:

| View | Purpose |
|---|---|
| `v_order_line_profitability` | Gross sales, discounts, net sales, cost, gross profit, and margin per order line |
| `v_monthly_sales_performance` | Monthly revenue/profit, previous-month revenue, and month-over-month growth using `LAG()` |
| `v_product_performance` | Product ranking within category using `DENSE_RANK()` and category revenue share using window aggregates |
| `v_customer_value` | Historical customer spend, units, order count, average order value, and customer ranking |
| `v_store_performance` | Store/channel revenue, orders, units, cost, and gross profit |
| `v_return_category_metrics` | Accepted return units, refunds, and return rate by category |

The script also demonstrates:

- Running cumulative revenue with `SUM() OVER`.
- Three-month moving averages with a window frame.
- Top products within each category.
- Category profitability ranking.
- Discount-band contribution analysis.
- Days between successive customer purchases using `LAG()`.
- Payment method mix and paid transaction rate.

**Metric definitions:** Net sales are line gross sales less the stored line discount. Gross profit is net sales less extended unit cost. Cancelled orders are excluded from sales-performance views. Customer value is historical observed spend, not a predictive customer lifetime value model. Accepted return metrics include returns with status `Approved` or `Refunded`; rejected/requested returns remain in the source tables.

### 5. Automated MySQL validation

The GitHub Actions workflow provisions an isolated MySQL 8.0 service and:

1. Creates the starter schema and runs starter analysis.
2. Applies Phase 1 integrity rules and assertions.
3. Expands the enterprise schema.
4. Runs Python unit tests and generates the synthetic dataset.
5. Runs the generator a second time to check repeatability.
6. Validates Phase 2 record volumes and relationships.
7. Creates Phase 3 analytical views and executes the analytics query pack.
8. Runs Phase 3 view and calculation assertions.

Phase 3 assertions check view existence, row coverage, monthly revenue reconciliation, customer/store coverage, category rankings, profit arithmetic, return-rate boundaries, and the availability of previous-month comparisons.

The CI database is temporary and isolated. It does not connect to or modify a developer's local MySQL installation.


### 5. Customer intelligence and retention

`06_customer_intelligence.sql` adds five reusable views:

| View | Purpose |
|---|---|
| `v_customer_rfm` | Recency, Frequency, Monetary quintile scores and customer segments |
| `v_rfm_segment_summary` | Segment population, customer share, average activity, and historical revenue |
| `v_customer_cohort_retention` | Monthly acquisition cohorts and retained-customer percentages |
| `v_customer_purchase_intervals` | Days between successive non-cancelled purchases |
| `v_customer_inactivity_risk` | Explainable rule-based inactivity bands and reasons |

**RFM method:** Recency is days since the latest eligible purchase; Frequency is the count of non-cancelled orders; Monetary is historical net sales after line discounts. Each measure is assigned a 1–5 quintile score using the inverted `6 - NTILE(5)` bucket number, so 5 consistently represents the strongest result (for Recency, fewer days is better). Customer labels include Champions, Loyal Customers, New Customers, Potential Loyalists, At Risk, Hibernating, Promising, Needs Attention, and Never Purchased.

**Reproducibility:** The RFM as-of date is one day after the latest non-cancelled order in the dataset. This makes the synthetic analysis stable across CI runs and avoids silently changing scores with the machine's clock.

**Cohort method:** A customer's cohort is the month of their first non-cancelled order. Retention is the percentage of that cohort with at least one non-cancelled order in each subsequent calendar month. Month index 0 is the acquisition month and should equal 100%.

**Inactivity risk limitation:** The High/Medium/Low bands are transparent business rules based on days since last purchase and prior order count. They are not a statistical churn prediction model and should not be interpreted as a probability of churn.

`tests/phase_4_validation.sql` checks RFM score ranges, customer coverage, and score direction (score 5 must correspond to stronger Recency, Frequency, and Monetary values), known segment labels, cohort month-zero baselines, retention bounds, repeat-purchase interval counts, inactivity-risk coverage, and segment-summary reconciliation.

### 6. Power BI dashboard source kit

The `powerbi/` directory contains 15 Power Query M sources, a DAX measure library, a date-table definition, a visual theme, and a four-page report blueprint. See [Power BI setup and model instructions](powerbi/README.md).

The interactive report canvas and final `.pbix` file still need to be assembled and saved in Power BI Desktop. The GitHub Actions database is temporary, so Power BI connects to a locally prepared `retail_sales` database.

## Run locally (optional)

Prerequisites: MySQL Server 8.0.16+, Python 3.11+, and access to a local MySQL account.

1. Run `01_schema_and_data.sql` to create and populate the starter database.
2. Run `02_analysis_queries.sql`.
3. Run `03_data_integrity_and_indexes.sql`, then `tests/phase_1_validation.sql`.
4. Run `04_enterprise_schema.sql`.
5. Install dependencies: `python -m pip install -r requirements.txt`.
6. Set `MYSQL_HOST`, `MYSQL_PORT`, `MYSQL_USER`, `MYSQL_PASSWORD`, and `MYSQL_DATABASE`, then run `python scripts/generate_data.py`.
7. Run `tests/phase_2_validation.sql`.
8. Run `05_advanced_sales_analytics.sql`, then `tests/phase_3_validation.sql`.
9. Run `06_customer_intelligence.sql`, then `tests/phase_4_validation.sql`.

**Important:** `01_schema_and_data.sql` contains `DROP TABLE IF EXISTS` statements. Re-running it recreates the four starter tables and deletes their current contents. Run it only when you intend to reset the starter dataset.

## Engineering principles and limitations

- Keep schema setup, analysis queries, data generation, and validation separate.
- Prefer constraints for rules the database should enforce.
- Add indexes based on measured query patterns rather than indexing every column.
- Use deterministic synthetic data for reproducible results.
- This is a portfolio project, not a live retailer integration.
- The payment model currently stores one payment record per order; partial and multiple captures are future extensions.
- Inventory is modelled at store/product level, with opening stock and sale movements in the current generated scenario.

## Roadmap

- [x] Starter relational schema and sales-analysis queries
- [x] Phase 1 data integrity constraints, indexes, and validation
- [x] Phase 2 enterprise schema and synthetic dataset
- [x] Repeatable Python data generation and MySQL CI
- [x] Phase 3 analytical views, CTEs, and window-function queries validated in CI
- [x] Phase 4 RFM segmentation, cohort retention, and inactivity-risk views added
- [ ] Confirm corrected Phase 4 RFM directionality checks pass in GitHub Actions
- [ ] Raw-data staging and cleaning workflow
- [ ] RFM customer segmentation and cohort retention analysis
- [ ] Deeper inventory replenishment and supplier analytics
- [ ] Stored procedures and triggers with tests
- [ ] Query-plan inspection and performance comparison
- [ ] Business insights report and ER diagram
- [x] Prepare Power BI query, DAX, date model, theme, and report-spec assets
- [ ] Assemble and save the interactive Power BI dashboard (.pbix)

## Author

**Sneha Choudhuri**
