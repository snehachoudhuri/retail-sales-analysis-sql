-- ============================================================
-- RetailIQ | Phase 3: Advanced Sales Analytics
-- MySQL 8.0+
--
-- Prerequisites:
--   01_schema_and_data.sql
--   02_analysis_queries.sql
--   03_data_integrity_and_indexes.sql
--   04_enterprise_schema.sql
--   scripts/generate_data.py
--
-- Creates reusable analytical views and executes example
-- business analyses. This script does not modify source rows.
-- ============================================================

USE retail_sales;

-- ------------------------------------------------------------
-- 1. Order-line financial model
-- Gross sales = quantity * selling price
-- Net sales   = gross sales - line discount
-- Gross profit = net sales - extended product cost
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_order_line_profitability AS
SELECT
    oi.order_item_id,
    o.order_id,
    o.order_date,
    o.status AS order_status,
    o.customer_id,
    c.customer_name,
    o.store_id,
    s.store_name,
    oi.product_id,
    p.product_name,
    p.category,
    oi.quantity,
    oi.unit_price,
    oi.quantity * oi.unit_price AS gross_sales,
    oi.discount_amount,
    (oi.quantity * oi.unit_price) - oi.discount_amount AS net_sales,
    oi.unit_cost,
    oi.quantity * oi.unit_cost AS total_cost,
    ((oi.quantity * oi.unit_price) - oi.discount_amount)
        - (oi.quantity * oi.unit_cost) AS gross_profit,
    ROUND(
        100 * (
            ((oi.quantity * oi.unit_price) - oi.discount_amount)
            - (oi.quantity * oi.unit_cost)
        ) / NULLIF((oi.quantity * oi.unit_price) - oi.discount_amount, 0),
        2
    ) AS gross_margin_pct
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN customers c ON c.customer_id = o.customer_id
JOIN stores s ON s.store_id = o.store_id
JOIN products p ON p.product_id = oi.product_id;

-- ------------------------------------------------------------
-- 2. Monthly sales performance with month-over-month growth.
-- LAG compares each month with the previous available month.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_monthly_sales_performance AS
WITH monthly_totals AS (
    SELECT
        CAST(DATE_FORMAT(order_date, '%Y-%m-01') AS DATE) AS sales_month,
        COUNT(DISTINCT order_id) AS order_count,
        COUNT(DISTINCT customer_id) AS purchasing_customers,
        SUM(quantity) AS units_sold,
        SUM(gross_sales) AS gross_revenue,
        SUM(discount_amount) AS discounts,
        SUM(net_sales) AS net_revenue,
        SUM(total_cost) AS cost_of_goods_sold,
        SUM(gross_profit) AS gross_profit
    FROM v_order_line_profitability
    WHERE order_status <> 'Cancelled'
    GROUP BY CAST(DATE_FORMAT(order_date, '%Y-%m-01') AS DATE)
),
monthly_lagged AS (
    SELECT
        monthly_totals.*,
        LAG(net_revenue) OVER (ORDER BY sales_month) AS previous_month_revenue
    FROM monthly_totals
)
SELECT
    sales_month,
    order_count,
    purchasing_customers,
    units_sold,
    gross_revenue,
    discounts,
    net_revenue,
    cost_of_goods_sold,
    gross_profit,
    ROUND(100 * gross_profit / NULLIF(net_revenue, 0), 2) AS gross_margin_pct,
    previous_month_revenue,
    ROUND(
        100 * (net_revenue - previous_month_revenue)
        / NULLIF(previous_month_revenue, 0),
        2
    ) AS month_over_month_growth_pct
FROM monthly_lagged;

-- ------------------------------------------------------------
-- 3. Product performance, ranking and category contribution.
-- DENSE_RANK allows ties without skipping the next rank.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_product_performance AS
WITH product_totals AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category,
        SUM(v.quantity) AS units_sold,
        COUNT(DISTINCT v.order_id) AS orders_containing_product,
        SUM(v.gross_sales) AS gross_revenue,
        SUM(v.discount_amount) AS discounts,
        SUM(v.net_sales) AS net_revenue,
        SUM(v.total_cost) AS cost_of_goods_sold,
        SUM(v.gross_profit) AS gross_profit
    FROM products p
    JOIN v_order_line_profitability v
      ON v.product_id = p.product_id
    WHERE v.order_status <> 'Cancelled'
    GROUP BY p.product_id, p.product_name, p.category
),
ranked_products AS (
    SELECT
        product_totals.*,
        DENSE_RANK() OVER (
            PARTITION BY category
            ORDER BY net_revenue DESC
        ) AS category_revenue_rank,
        SUM(net_revenue) OVER (
            PARTITION BY category
        ) AS category_total_revenue
    FROM product_totals
)
SELECT
    product_id,
    product_name,
    category,
    units_sold,
    orders_containing_product,
    gross_revenue,
    discounts,
    net_revenue,
    cost_of_goods_sold,
    gross_profit,
    ROUND(100 * gross_profit / NULLIF(net_revenue, 0), 2) AS gross_margin_pct,
    category_revenue_rank,
    ROUND(100 * net_revenue / NULLIF(category_total_revenue, 0), 2)
        AS category_revenue_share_pct
FROM ranked_products;

-- ------------------------------------------------------------
-- 4. Customer value and purchasing behaviour.
-- This is historical observed value, not predictive CLV.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_customer_value AS
WITH customer_totals AS (
    SELECT
        c.customer_id,
        c.customer_name,
        c.city,
        c.signup_date,
        COUNT(DISTINCT o.order_id) AS lifetime_orders,
        COALESCE(SUM(
            CASE WHEN o.order_id IS NOT NULL
                 THEN oi.quantity * oi.unit_price - oi.discount_amount
                 ELSE 0 END
        ), 0) AS lifetime_net_revenue,
        COALESCE(SUM(
            CASE WHEN o.order_id IS NOT NULL THEN oi.quantity ELSE 0 END
        ), 0) AS lifetime_units,
        MAX(o.order_date) AS last_purchase_date
    FROM customers c
    LEFT JOIN orders o
      ON o.customer_id = c.customer_id
     AND o.status <> 'Cancelled'
    LEFT JOIN order_items oi ON oi.order_id = o.order_id
    GROUP BY c.customer_id, c.customer_name, c.city, c.signup_date
),
ranked_customers AS (
    SELECT
        customer_totals.*,
        DENSE_RANK() OVER (
            ORDER BY lifetime_net_revenue DESC
        ) AS customer_value_rank
    FROM customer_totals
)
SELECT
    customer_id,
    customer_name,
    city,
    signup_date,
    lifetime_orders,
    lifetime_units,
    lifetime_net_revenue,
    ROUND(lifetime_net_revenue / NULLIF(lifetime_orders, 0), 2)
        AS average_order_value,
    last_purchase_date,
    customer_value_rank
FROM ranked_customers;

-- ------------------------------------------------------------
-- 5. Store-level performance.
-- LEFT JOIN keeps stores with no qualifying orders in the report.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_store_performance AS
SELECT
    s.store_id,
    s.store_name,
    s.city,
    s.sales_channel,
    COUNT(DISTINCT o.order_id) AS completed_or_open_orders,
    COUNT(DISTINCT o.customer_id) AS purchasing_customers,
    COALESCE(SUM(v.quantity), 0) AS units_sold,
    COALESCE(SUM(v.net_sales), 0) AS net_revenue,
    COALESCE(SUM(v.total_cost), 0) AS cost_of_goods_sold,
    COALESCE(SUM(v.gross_profit), 0) AS gross_profit,
    ROUND(
        100 * COALESCE(SUM(v.gross_profit), 0)
        / NULLIF(COALESCE(SUM(v.net_sales), 0), 0),
        2
    ) AS gross_margin_pct
FROM stores s
LEFT JOIN orders o
  ON o.store_id = s.store_id
 AND o.status <> 'Cancelled'
LEFT JOIN v_order_line_profitability v
  ON v.order_id = o.order_id
GROUP BY s.store_id, s.store_name, s.city, s.sales_channel;

-- ------------------------------------------------------------
-- 6. Product-category return rate.
-- Only approved/refunded returns count as accepted returns.
-- Rejected/requested returns remain available in raw tables.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_return_category_metrics AS
WITH category_sales AS (
    SELECT
        p.category,
        SUM(oi.quantity) AS units_sold
    FROM products p
    JOIN order_items oi ON oi.product_id = p.product_id
    JOIN orders o ON o.order_id = oi.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY p.category
),
category_returns AS (
    SELECT
        p.category,
        SUM(sri.quantity) AS accepted_return_units,
        SUM(sri.refund_amount) AS accepted_refund_amount,
        COUNT(DISTINCT sr.return_id) AS accepted_return_count
    FROM sales_returns sr
    JOIN sales_return_items sri ON sri.return_id = sr.return_id
    JOIN order_items oi ON oi.order_item_id = sri.order_item_id
    JOIN products p ON p.product_id = oi.product_id
    WHERE sr.return_status IN ('Approved', 'Refunded')
    GROUP BY p.category
)
SELECT
    cs.category,
    cs.units_sold,
    COALESCE(cr.accepted_return_units, 0) AS accepted_return_units,
    COALESCE(cr.accepted_return_count, 0) AS accepted_return_count,
    COALESCE(cr.accepted_refund_amount, 0) AS accepted_refund_amount,
    ROUND(
        100 * COALESCE(cr.accepted_return_units, 0)
        / NULLIF(cs.units_sold, 0),
        2
    ) AS accepted_return_rate_pct
FROM category_sales cs
LEFT JOIN category_returns cr ON cr.category = cs.category;

-- ============================================================
-- Example business analyses
-- ============================================================

-- 1. Monthly revenue and month-over-month growth.
SELECT
    sales_month,
    order_count,
    net_revenue,
    gross_profit,
    gross_margin_pct,
    previous_month_revenue,
    month_over_month_growth_pct
FROM v_monthly_sales_performance
ORDER BY sales_month;

-- 2. Running revenue total and three-month moving average.
SELECT
    sales_month,
    net_revenue,
    SUM(net_revenue) OVER (
        ORDER BY sales_month
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_revenue,
    ROUND(AVG(net_revenue) OVER (
        ORDER BY sales_month
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ), 2) AS rolling_3_month_average
FROM v_monthly_sales_performance
ORDER BY sales_month;

-- 3. Top three products by revenue within each category.
SELECT
    category,
    product_name,
    units_sold,
    net_revenue,
    category_revenue_rank,
    category_revenue_share_pct
FROM v_product_performance
WHERE category_revenue_rank <= 3
ORDER BY category, category_revenue_rank, product_name;

-- 4. Top 20 customers by historical net spend.
SELECT
    customer_name,
    city,
    lifetime_orders,
    lifetime_net_revenue,
    average_order_value,
    last_purchase_date,
    customer_value_rank
FROM v_customer_value
WHERE lifetime_orders > 0
ORDER BY customer_value_rank, customer_name
LIMIT 20;

-- 5. Store performance comparison.
SELECT *
FROM v_store_performance
ORDER BY net_revenue DESC;

-- 6. Category return rates.
SELECT *
FROM v_return_category_metrics
ORDER BY accepted_return_rate_pct DESC;

-- 7. Profitability by category using a CTE.
WITH category_profitability AS (
    SELECT
        category,
        SUM(net_sales) AS net_revenue,
        SUM(total_cost) AS cost_of_goods_sold,
        SUM(gross_profit) AS gross_profit
    FROM v_order_line_profitability
    WHERE order_status <> 'Cancelled'
    GROUP BY category
)
SELECT
    category,
    net_revenue,
    cost_of_goods_sold,
    gross_profit,
    ROUND(100 * gross_profit / NULLIF(net_revenue, 0), 2) AS gross_margin_pct,
    DENSE_RANK() OVER (ORDER BY gross_profit DESC) AS profitability_rank
FROM category_profitability
ORDER BY profitability_rank, category;

-- 8. Discount bands and their observed revenue/profit contribution.
WITH line_discount_bands AS (
    SELECT
        CASE
            WHEN gross_sales = 0 THEN 'No gross sales'
            WHEN discount_amount = 0 THEN 'No discount'
            WHEN discount_amount / gross_sales <= 0.05 THEN 'Up to 5%'
            WHEN discount_amount / gross_sales <= 0.10 THEN '5% to 10%'
            ELSE 'Above 10%'
        END AS discount_band,
        gross_sales,
        discount_amount,
        net_sales,
        gross_profit,
        order_id
    FROM v_order_line_profitability
    WHERE order_status <> 'Cancelled'
)
SELECT
    discount_band,
    COUNT(*) AS order_lines,
    COUNT(DISTINCT order_id) AS orders,
    SUM(gross_sales) AS gross_revenue,
    SUM(discount_amount) AS discounts,
    SUM(net_sales) AS net_revenue,
    SUM(gross_profit) AS gross_profit
FROM line_discount_bands
GROUP BY discount_band
ORDER BY gross_profit DESC;

-- 9. Time between a customer's successive purchases.
WITH customer_orders AS (
    SELECT
        customer_id,
        order_id,
        order_date,
        LAG(order_date) OVER (
            PARTITION BY customer_id
            ORDER BY order_date, order_id
        ) AS previous_order_date
    FROM orders
    WHERE status <> 'Cancelled'
)
SELECT
    customer_id,
    order_id,
    order_date,
    previous_order_date,
    DATEDIFF(order_date, previous_order_date) AS days_since_previous_order
FROM customer_orders
WHERE previous_order_date IS NOT NULL
ORDER BY days_since_previous_order DESC
LIMIT 50;

-- 10. Payment method mix and payment success rate.
SELECT
    payment_method,
    COUNT(*) AS payment_attempts,
    SUM(payment_status = 'Paid') AS paid_transactions,
    SUM(payment_status = 'Pending') AS pending_transactions,
    SUM(payment_status = 'Failed') AS failed_transactions,
    ROUND(100 * SUM(payment_status = 'Paid') / COUNT(*), 2) AS paid_rate_pct,
    SUM(CASE WHEN payment_status = 'Paid' THEN amount ELSE 0 END) AS paid_amount
FROM payments
GROUP BY payment_method
ORDER BY paid_amount DESC;
