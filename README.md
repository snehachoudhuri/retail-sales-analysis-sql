# RetailIQ — Retail Business Intelligence & Analytics Platform

RetailIQ is an evolving portfolio project that uses **MySQL 8.0** and **Python** to model retail transactions and build a reproducible foundation for business reporting, customer intelligence, inventory analysis, data quality, and query-performance engineering.

> **Project status:** Phase 1 and Phase 2 are implemented and pass automated MySQL 8.0 validation in GitHub Actions. Advanced analytics and reporting modules remain on the roadmap.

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
- **SQL:** DDL, DML, joins, aggregation, constraints, views, subqueries
- **Data generation:** Python 3.11+ with MySQL Connector/Python
- **Automated validation:** GitHub Actions with an isolated MySQL 8.0 service
- **Visual reporting:** Power BI planned for a later phase

## Current data model

The original relational model contains four core tables:

| Table | Purpose |
|---|---|
| `customers` | Customer name, city, and signup date |
| `products` | Product name, category, and listed price |
| `orders` | Customer, store, order date, and order status |
| `order_items` | Products, quantities, transaction unit prices, unit costs, and discounts |

The Phase 2 extension adds:

| Table | Purpose |
|---|---|
| `stores` | Physical store locations and online sales channel |
| `suppliers` | Supplier details and lead times |
| `product_suppliers` | Product sourcing relationships and indicative costs |
| `inventory` | Current stock and reorder thresholds by store/product |
| `inventory_movements` | Opening balances and sales movements used to reconcile stock |
| `payments` | Payment amount, method, status, and transaction reference |
| `sales_returns` | Return events and reasons |
| `sales_return_items` | Returned quantities and refund amounts by order line |

Relationships include one customer to many orders, one store to many orders, many-to-many product/supplier sourcing, store/product inventory balances, and order-linked payments and returns.

## Repository layout

```text
retail-sales-analysis-sql/
├── 01_schema_and_data.sql
├── 02_analysis_queries.sql
├── 03_data_integrity_and_indexes.sql
├── 04_enterprise_schema.sql
├── requirements.txt
├── scripts/
│   ├── __init__.py
│   └── generate_data.py
├── tests/
│   ├── phase_1_validation.sql
│   ├── phase_2_validation.sql
│   └── test_data_generator.py
├── .github/
│   └── workflows/
│       └── mysql-ci.yml
└── README.md
```

## Implemented capabilities

### 1. Relational schema and starter sales analysis

The initial SQL scripts create and populate the database, define primary and foreign keys, and demonstrate:

- Filtering and sorting with `WHERE` and `ORDER BY`.
- Combining related records with `INNER JOIN`.
- Order values and non-cancelled revenue with aggregate functions.
- Product/category summaries with `GROUP BY`.
- Repeat-customer analysis with `HAVING`.
- Above-average customer spend with a subquery.
- A reusable order-level sales summary view.

### 2. Data integrity and indexing

`03_data_integrity_and_indexes.sql`:

- Diagnoses invalid or missing values before adding constraints.
- Adds CHECK constraints for valid order statuses, non-negative product prices, positive item quantities, and non-negative transaction prices.
- Adds selected indexes only when they do not already exist.
- Displays the resulting constraints and indexes for inspection.

It requires MySQL 8.0.16+ for enforced CHECK constraints.

### 3. Enterprise retail model and synthetic dataset

`04_enterprise_schema.sql` additively extends the original database with stores, suppliers, product sourcing, inventory, inventory movements, payments, and sales returns. It also adds store attribution to orders and historical unit cost/discount values to order items.

`scripts/generate_data.py` creates a deterministic synthetic dataset from a fixed seed. It preserves the six starter customers/products and eight starter orders, then expands the data to these verified CI totals:

| Entity | Rows validated |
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

The generator uses stable IDs and repeat-safe insert/upsert operations. Inventory is reconciled from opening stock and non-cancelled sales movements, so each store/product's movement balance equals its current on-hand quantity.

All generated records are synthetic and intended for portfolio analysis; they do not represent a real retailer or real customers.

### 4. Automated testing with GitHub Actions

The workflow at `.github/workflows/mysql-ci.yml` provisions an isolated MySQL 8.0 service and runs the project from a clean database:

1. Create the starter schema and load sample data.
2. Run the original sales analysis and create its reporting view.
3. Apply Phase 1 constraints and indexes.
4. Run Phase 1 SQL assertions.
5. Expand the database with the Phase 2 schema.
6. Run Python unit tests for deterministic data-generation helpers.
7. Generate the synthetic retail dataset.
8. Validate table volumes, relationships, payment/order consistency, return quantities, and inventory reconciliation.

**Latest verified result:** GitHub Actions completed successfully for the Phase 2 pipeline. The CI database is temporary and isolated; it does not connect to or modify a developer's local MySQL installation.

## Run locally (optional)

Prerequisites: MySQL Server 8.0.16+, Python 3.11+, and access to a local MySQL account.

1. Clone or download this repository.
2. Create and populate the starter database by running `01_schema_and_data.sql`.
3. Run `02_analysis_queries.sql`, then `03_data_integrity_and_indexes.sql`.
4. Run `tests/phase_1_validation.sql`.
5. Run `04_enterprise_schema.sql`.
6. Install the Python dependency:

   ```bash
   python -m pip install -r requirements.txt
   ```

7. Set the connection environment variables and generate the expanded dataset:

   **PowerShell example**
   ```powershell
   $env:MYSQL_HOST = "127.0.0.1"
   $env:MYSQL_PORT = "3306"
   $env:MYSQL_USER = "root"
   $env:MYSQL_PASSWORD = "YOUR_LOCAL_MYSQL_PASSWORD"
   $env:MYSQL_DATABASE = "retail_sales"
   python scripts/generate_data.py
   ```

8. Run `tests/phase_2_validation.sql` to verify the expanded dataset.

**Important:** `01_schema_and_data.sql` contains `DROP TABLE IF EXISTS` statements. Re-running it recreates the four starter tables and deletes their current contents. Run it only when you intend to reset the starter dataset.

## Engineering principles

- Keep schema setup, analysis queries, data generation, and validation scripts separate.
- Prefer database constraints for rules that the database should enforce.
- Verify existing data before adding constraints.
- Add indexes based on query patterns and measured execution plans, not by indexing every column.
- Use deterministic synthetic data so results are reproducible.
- Document implementation and testing status honestly.

## Roadmap

- [x] Starter relational schema and sample dataset
- [x] Starter sales-analysis queries
- [x] Phase 1 data integrity constraints and selected indexes
- [x] Phase 1 automated SQL validation
- [x] Phase 2 enterprise schema for stores, suppliers, inventory, payments, and returns
- [x] Deterministic Python generator for 1,000 customers, 150 products, and 10,000 orders
- [x] Python unit tests and Phase 2 database assertions
- [x] Automated MySQL 8.0 CI pipeline passing
- [ ] Staging and cleaning workflow for external-style raw data
- [ ] Advanced sales analytics using CTEs and window functions
- [ ] Customer RFM segmentation and retention analysis
- [ ] Inventory and return analytics
- [ ] Stored procedures and triggers with tests
- [ ] Query-plan inspection and performance comparison
- [ ] Business insights report and ER diagram
- [ ] Power BI dashboard

## Limitations

This is a portfolio and learning project using synthetic/sample data. It is not connected to a live retailer, payment provider, or inventory system. The payment model currently stores one payment record per order; multiple captures and partial payment events are future extensions.

## Author

**Sneha Choudhuri**
