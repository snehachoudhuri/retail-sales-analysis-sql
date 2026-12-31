# RetailIQ — Retail Business Intelligence & Analytics Platform

I started this project as a small SQL-based sales analysis project. I wanted to take it further than just writing a few queries, so I've been building it into a retail analytics project using **MySQL, Python and Power BI**.

The idea is to work with a realistic retail dataset and see what useful things I can find from it — sales trends, product performance, customer behaviour, returns and inventory.

All the data in this project is synthetic. It is made for analysis and does not belong to a real company or its customers.

[![MySQL 8.0 validation](https://github.com/snehachoudhuri/retail-sales-analysis-sql/actions/workflows/mysql-ci.yml/badge.svg)](https://github.com/snehachoudhuri/retail-sales-analysis-sql/actions/workflows/mysql-ci.yml)

## What I'm using

- **MySQL 8.0** for the database, queries and analytical views
- **Python** to generate a larger, repeatable dataset
- **Power BI** for the dashboard (currently being put together)
- **GitHub Actions** to run the SQL checks automatically

## The dataset

I started with four basic tables: `customers`, `products`, `orders` and `order_items`. I then expanded the database with stores, suppliers, inventory, payments and returns.

The generated dataset has:

| Data | Rows |
|---|---:|
| Customers | 1,000 |
| Products | 150 |
| Orders | 10,000 |
| Order items | 25,047 |
| Stores | 5 |
| Suppliers | 20 |
| Product-supplier links | 281 |
| Store/product inventory records | 750 |
| Inventory movements | 23,938 |
| Payments | 10,000 |
| Sales returns | 632 |
| Return items | 632 |

The Python generator uses a fixed seed, so it can recreate the same dataset. It is also designed to be run again without creating duplicate records.

## What I've worked on so far

### 1. Basic database and sales queries

The first part covers the relational schema, primary and foreign keys, joins, filtering, grouping, aggregate functions and subqueries. I also added some starter sales-analysis queries.

Files: `01_schema_and_data.sql` and `02_analysis_queries.sql`.

### 2. Data checks and indexes

I added database constraints for things like valid order statuses, non-negative prices and discounts, and positive quantities. There are also indexes for some of the columns used in reporting.

File: `03_data_integrity_and_indexes.sql`.

### 3. A larger retail database

I added tables for stores, suppliers, product sourcing, inventory, stock movements, payments and returns. The Python script fills these tables and expands the original data to 1,000 customers and 10,000 orders.

Files: `04_enterprise_schema.sql` and `scripts/generate_data.py`.

### 4. Sales and product analytics

This part has views for order-line profitability, monthly sales, product performance, customer value, store performance and returns by category.

I also worked with CTEs and window functions, including `LAG()`, `DENSE_RANK()` and running totals. Some of the questions I explored were:

- How does revenue and profit change month by month?
- Which products perform best in each category?
- Which stores bring in the most revenue?
- How much do discounts affect sales and profit?
- Which categories have more accepted returns?

File: `05_advanced_sales_analytics.sql`.

### 5. Customer analysis

I added RFM scoring to group customers based on how recently they purchased, how often they order and how much they have spent. There are also views for customer segments, monthly cohort retention, time between purchases and rule-based inactivity risk.

The RFM scores are designed so that **5 is the better score** for all three measures. The validation checks also test that direction, not just the score range.

One thing worth mentioning: the inactivity-risk labels are based on simple business rules. They are not predictions from a trained machine learning model.

File: `06_customer_intelligence.sql`.

### 6. Power BI dashboard

I'm using Power BI to bring the analysis together. I've added the Power Query files, DAX measures, date-table definition, theme and a plan for four report pages:

1. Executive Overview
2. Product & Store Performance
3. Customer Intelligence
4. Returns & Inventory

The actual interactive report still needs to be assembled and saved as a `.pbix` file in Power BI Desktop. The setup steps and model details are in [powerbi/README.md](powerbi/README.md).

## Running the project

To set it up locally, you'll need MySQL Server 8.0.16+ and Python 3.11+.

For a fresh database, the general order is:

1. Run `01_schema_and_data.sql`.
2. Run `02_analysis_queries.sql`.
3. Run `03_data_integrity_and_indexes.sql`.
4. Run `04_enterprise_schema.sql`.
5. Install the Python dependency: `python -m pip install -r requirements.txt`.
6. Set the MySQL connection variables (`MYSQL_HOST`, `MYSQL_PORT`, `MYSQL_USER`, `MYSQL_PASSWORD` and `MYSQL_DATABASE`) and run `python scripts/generate_data.py`.
7. Run `05_advanced_sales_analytics.sql`.
8. Run `06_customer_intelligence.sql`.

There are validation scripts in the `tests/` folder for the different phases. GitHub Actions also builds the database in a temporary MySQL 8.0 environment and runs the checks there. That CI database is separate from my local MySQL database.

**Please be careful with the first SQL file:** `01_schema_and_data.sql` contains `DROP TABLE IF EXISTS` statements for the original four tables. Run it only when setting up or intentionally resetting the starter database.

## A few things to keep in mind

- The project uses generated data, so the results are for demonstration and practice.
- Net sales are calculated as gross sales minus discounts. Gross profit is net sales minus product cost.
- Cancelled orders are excluded from the sales-performance analysis.
- Accepted return metrics include returns marked `Approved` or `Refunded`.
- The RFM reference date is based on the latest eligible order in the dataset, which keeps the results consistent between runs.
- The payment model currently has one payment record per order. More complicated payment cases can be added later.

## What's next

- Finish the Power BI report and save the `.pbix` file.
- Add more inventory and supplier analysis.
- Work on stored procedures and triggers.
- Look at query execution plans and performance.
- Put together a short report on the main findings.

---

Made by **Sneha Choudhuri**.
