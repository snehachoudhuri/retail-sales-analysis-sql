# RetailIQ — Retail Business Intelligence & Analytics Platform

RetailIQ is an evolving portfolio project that uses **MySQL 8.0** and **Python** to model retail transactions and build a reproducible foundation for business reporting, customer intelligence, inventory analysis, data quality, and query-performance engineering.

> **Project status:** In progress. The original Retail Sales Analysis schema and query examples are preserved. New engineering modules are added incrementally. SQL validation runs in an isolated MySQL 8.0 environment through GitHub Actions; this does not modify a developer's local database.

[![MySQL 8.0 validation](https://github.com/snehachoudhuri/retail-sales-analysis-sql/actions/workflows/mysql-ci.yml/badge.svg)](https://github.com/snehachoudhuri/retail-sales-analysis-sql/actions/workflows/mysql-ci.yml)

## Project goals

RetailIQ is designed to answer practical questions that retail teams face:

- Which products, categories, and periods contribute most to sales?
- How do customer purchase frequency and spend vary?
- Which data-quality issues could undermine reporting?
- Which queries benefit from indexing, and how can that benefit be measured?
- How can reusable SQL views and controlled database logic support reporting?

## Technology

- **Database:** MySQL 8.0.16+
- **SQL:** DDL, DML, joins, aggregation, constraints, views, subqueries; advanced analytics modules planned
- **CI validation:** GitHub Actions with an isolated MySQL 8.0 service
- **Data generation:** Python (planned)
- **Visual reporting:** Power BI (planned for a later phase)

## Current data model

The initial schema contains four related tables:

| Table | Purpose |
|---|---|
| `customers` | Customer name, city, and signup date |
| `products` | Product name, category, and listed price |
| `orders` | Customer, order date, and order status |
| `order_items` | Products, quantities, and transaction unit prices per order |

Relationships:

- One customer can place many orders.
- One order can contain many order items.
- One product can appear in many order items.

The starter dataset is intentionally small and useful for checking query logic. It is not presented as production-scale data.

## Repository layout

```text
retail-sales-analysis-sql/
├── 01_schema_and_data.sql
├── 02_analysis_queries.sql
├── 03_data_integrity_and_indexes.sql
├── tests/
│   └── phase_1_validation.sql
├── .github/
│   └── workflows/
│       └── mysql-ci.yml
└── README.md
```

## Implemented in the repository

### 1. Relational schema and sample data

- Creates the `retail_sales` database.
- Defines customers, products, orders, and order_items.
- Uses primary keys and foreign keys to model relationships.
- Inserts a small sample dataset.

### 2. Starter sales analysis

- Filters and sorts customer and product records.
- Joins orders to customers and order items to products.
- Calculates order values and non-cancelled sales totals.
- Summarises revenue by product category.
- Identifies repeat purchasers.
- Uses a subquery to compare customer spend with average spend.
- Creates an order-level sales summary view.

### 3. Phase 1: Data integrity and indexing

`03_data_integrity_and_indexes.sql`:

- Diagnoses invalid or missing values before adding constraints.
- Adds CHECK constraints for valid order statuses, non-negative product prices, positive item quantities, and non-negative transaction prices.
- Adds selected indexes only when they do not already exist.
- Displays the resulting constraints and indexes for inspection.

The script uses metadata checks so constraint and index creation steps can be re-run without duplicate-name errors. It requires MySQL 8.0.16+ for enforced CHECK constraints.

### 4. Automated MySQL validation

The GitHub Actions workflow starts a temporary MySQL 8.0 service, creates the starter schema, runs the analysis script, applies Phase 1 constraints/indexes, and executes validation assertions.

The validation script checks:

- Invalid or missing order statuses.
- Negative or missing product prices.
- Invalid order-item quantities and prices.
- Presence of all four expected CHECK constraints.
- Presence of all four expected indexes.
- Presence of the `order_sales_summary` view.
- Expected starter row counts.

A failed assertion returns a SQL error and fails the workflow. This provides repeatable remote validation without requiring a developer to run the scripts in MySQL Workbench. The CI database is isolated and temporary; it does not connect to or change anyone's local database.


### 5. Phase 2: Enterprise retail model and synthetic data

`04_enterprise_schema.sql` expands the starter database additively with:

- Five store locations and physical/online channels.
- Suppliers and product-to-supplier sourcing relationships.
- Store-level inventory and auditable inventory movements.
- Order payments with payment methods and statuses.
- Sales returns and returned order-line details.
- Store attribution on orders, plus historical unit cost and discount amounts on order items.

`scripts/generate_data.py` generates a deterministic synthetic dataset using a fixed seed. It retains the original starter rows and expands the database to at least 1,000 customers, 150 products, and 10,000 orders, with related order items, payments, returns, suppliers, and inventory movements. It uses stable IDs and upsert/ignore semantics so reruns do not duplicate the generated rows.

The inventory model reconciles each store/product's current quantity to its opening and sale movements. The Python generator can run locally with the environment variables described in the script or automatically in CI.

## Run locally (optional)

Prerequisites: MySQL Server 8.0.16+ and a MySQL client such as MySQL Workbench.

1. Clone or download this repository.
2. Connect to your local MySQL Server.
3. Run `01_schema_and_data.sql` to create and populate the starter database.
4. Run `02_analysis_queries.sql` to execute the starter sales analysis.
5. Run `03_data_integrity_and_indexes.sql` to add the Phase 1 constraints and indexes.
6. Run `tests/phase_1_validation.sql` and review the results.

**Important:** `01_schema_and_data.sql` contains `DROP TABLE IF EXISTS` statements. Re-running it recreates the four starter tables and deletes their current contents. Run it only when you intend to reset the starter dataset.

## Engineering principles

- Keep schema setup, analysis queries, and validation scripts separate.
- Prefer database constraints for rules that the database should enforce.
- Verify existing data before adding constraints.
- Add indexes based on query patterns and measured execution plans, not by indexing every column.
- Keep sample data clearly labelled as synthetic or illustrative.
- Document implementation and testing status honestly.

## Roadmap

- [x] Starter relational schema and sample dataset
- [x] Starter sales-analysis queries
- [x] Phase 1 SQL and validation scripts added
- [x] Automated MySQL 8.0 validation workflow added
- [ ] Confirm first GitHub Actions run passes
- [x] Additive enterprise schema for stores, suppliers, inventory, payments, and returns\n- [x] Deterministic Python generator for 1,000 customers, 150 products, and 10,000 orders\n- [x] Unit and database assertions for the expanded dataset\n- [ ] Confirm Phase 2 GitHub Actions run passes\n- [ ] Add staging/cleaning workflow for external-style raw data
- [ ] Advanced sales analytics using CTEs and window functions
- [ ] Customer RFM segmentation and retention analysis
- [ ] Inventory and return analytics
- [ ] Stored procedures and triggers with tests
- [ ] Query-plan inspection and performance comparison
- [ ] Business insights report and ER diagram
- [ ] Power BI dashboard

## Limitations

This is a portfolio and learning project using sample data. It is not connected to a live retailer, payment provider, or inventory system. Future modules will be marked as implemented only after their scripts and validation steps are available and tested.

## Author

**Sneha Choudhuri**
