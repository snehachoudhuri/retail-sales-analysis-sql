# Retail Sales Analysis using SQL

A beginner-friendly SQL project that models a small retail store and answers practical business questions about customers, orders, products, and revenue.

## Objective
Design a relational database for a retail business and use SQL queries to analyse sales performance, customer purchasing patterns, and product performance.

## Database design
The project uses four related tables:

- **customers**: customer details and city
- **products**: product names, categories, and prices
- **orders**: order date, customer, and order status
- **order_items**: products and quantities included in each order

Relationships:
- One customer can place many orders.
- One order can contain many order items.
- One product can appear in many order items.

## Concepts demonstrated
- Database and table creation (`CREATE DATABASE`, `CREATE TABLE`)
- Primary keys and foreign keys
- Inserting sample records (`INSERT`)
- Filtering and sorting (`WHERE`, `ORDER BY`)
- Aggregate functions (`SUM`, `COUNT`, `AVG`)
- Grouping and filtering groups (`GROUP BY`, `HAVING`)
- Joins (`INNER JOIN`)
- Subqueries
- Views (`CREATE VIEW`)

## How to run
1. Install MySQL 8+ and open MySQL Workbench (or another MySQL client).
2. Run `01_schema_and_data.sql` first. This creates the database, tables, relationships, and sample data.
3. Run `02_analysis_queries.sql` to execute the analysis questions.
4. Run individual query sections again to explore the results.

## Business questions answered
1. Which customers are from Kolkata?
2. What orders have been placed, and by whom?
3. What is the value of each order?
4. What is the total revenue excluding cancelled orders?
5. Which products sell the most units?
6. Which customers have placed multiple orders?
7. Which product categories generate the most revenue?
8. Which customers spend more than the average customer?
9. How can order-level sales be saved in a reusable view?

## Future improvements
- Add monthly revenue and month-over-month growth analysis.
- Add indexes and discuss query performance using `EXPLAIN`.
- Add more sample data and create a stored procedure.
- Connect the database to a Python or Power BI dashboard.

---
**Note:** This is a learning project with sample data. It is not connected to a live store or payment system.
