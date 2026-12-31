# RetailIQ Power BI Dashboard

This directory contains Power Query M sources, a core DAX measure library, a date table definition, a report blueprint and a visual theme.

**Status:** The reusable model assets and report design are prepared. The interactive report canvas and final `.pbix` still need to be assembled and saved in Power BI Desktop; this repository does not claim a PBIX already exists.

## Prerequisites and data readiness
- Power BI Desktop (Windows).
- MySQL Server 8.0.16+ with RetailIQ Phases 1–4 applied.
- Oracle MySQL Connector/NET installed on the computer running Power BI Desktop.
- Local database: `retail_sales`.

The GitHub Actions database is temporary. Power BI connects to your local MySQL database. The local database must contain the generated 1,000-customer / 10,000-order dataset to show the full portfolio example. Microsoft's connector documentation confirms Connector/NET is required and Import is supported: https://learn.microsoft.com/en-us/power-query/connectors/mysql-database

## Prepare local data
For a fresh database, execute in order: `01_schema_and_data.sql`, `02_analysis_queries.sql`, `03_data_integrity_and_indexes.sql`, `04_enterprise_schema.sql`; install dependencies with `python -m pip install -r requirements.txt`; run `python scripts/generate_data.py`; then execute `05_advanced_sales_analytics.sql` and `06_customer_intelligence.sql`.

**Do not rerun `01_schema_and_data.sql` on an existing database unless you intend to reset the starter tables.** The generator is repeatable and does not delete starter records. Configure `MYSQL_HOST`, `MYSQL_PORT`, `MYSQL_USER`, `MYSQL_PASSWORD`, and `MYSQL_DATABASE` as terminal environment variables; never commit credentials.

## Connect Power BI
1. Install Oracle MySQL Connector/NET and restart Power BI Desktop.
2. Choose **Get data → MySQL database**.
3. Enter server `localhost:3306`, database `retail_sales`.
4. Select **Database** authentication and enter your local MySQL username/password.
5. Choose **Import** mode for this portfolio dataset.
6. In Power Query, create a blank query for each file in `queries/`. Name it exactly as the filename without `.m`, open Advanced Editor, and paste the file contents. Create `RetailIQ_Source` first and disable its load.
7. Select **Close & Apply**.

`FactPayments.m` and `FactReturns.m` use `Value.NativeQuery`; other queries navigate to existing tables/views.

## Semantic model
Create the calculated table from `model/DateTable.dax` via **Modeling → New table**. Mark `DimDate[Date]` as the date column and sort Month by Month Number and Year Month by Month Start.

Create active, single-direction, one-to-many relationships:
- DimDate[Date] → FactSales[order_date]
- DimDate[Date] → FactMonthlySales[sales_month]
- DimDate[Date] → FactReturns[return_date]
- DimDate[Date] → FactPayments[Payment Date] (create a date-only column from payment_date; optional)
- DimDate[Date] → FactReturns[order_date] (inactive; used by Returned Units by Sales Date / Return Rate %)
- DimCustomer[customer_id] → FactSales, CustomerRFM, CustomerInactivityRisk, CustomerPurchaseIntervals, FactPayments, FactReturns
- DimProduct[product_id] → FactSales, FactProductPerformance, FactInventory, FactReturns
- DimStore[store_id] → FactSales, FactStorePerformance, FactInventory, FactPayments, FactReturns

Add a dedicated empty table named `_Measures`, then add definitions in `measures/Measures.dax` as measures. Format revenue, discount, cost, profit, and refund measures as INR currency; format rates/margins as percentages.

## Build the report pages
Follow `DASHBOARD_SPEC.md`. Import `theme.json` via **View → Themes → Browse for themes**. Build four pages: Executive Overview, Product & Store Performance, Customer Intelligence, Returns & Inventory.

## Modelling cautions
- Do not add FactSales and FactMonthlySales revenue together; they represent identical sales at different grains.
- Product/store performance views are pre-aggregated. Use them in dedicated comparison visuals, not additive measures mixed with line-level sales.
- Returns measures count only Approved/Refunded statuses.
- Return Rate % uses the order date (inactive date relationship) to compare returned quantity against units sold from the same sales cohort. Return trend visuals can use the active return date.
- RFM uses reproducible dataset-relative scoring. Inactivity risk is rule-based, not a machine-learning churn probability.
- Transactions span 2024–2025 and are synthetic, not live retailer data.

After building the visuals and relationships, save the report as `RetailIQ.pbix` in this folder. Keep M, DAX, theme and report-spec assets as editable source.