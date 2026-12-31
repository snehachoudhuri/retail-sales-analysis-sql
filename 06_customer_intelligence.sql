-- ============================================================
-- RetailIQ | Phase 4: Customer Intelligence
-- MySQL 8.0+
--
-- Prerequisites:
--   Phases 1-3 completed by .github/workflows/mysql-ci.yml
--
-- Creates reusable RFM, cohort, repeat-purchase, and inactivity
-- views. All calculations use non-cancelled orders.
-- The RFM reference date is one day after the latest eligible
-- order date, making results reproducible for the dataset.
-- ============================================================

USE retail_sales;

-- ------------------------------------------------------------
-- 1. RFM customer scoring
-- Recency: days since last eligible order (lower is better).
-- Frequency: number of eligible orders (higher is better).
-- Monetary: historical net sales (higher is better).
--
-- NTILE(5) assigns quintile scores from 1 (lowest) to 5 (best).
-- Recency is ordered ascending; Frequency/Monetary descending.
-- The as-of date is data-driven, not the machine's current date.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_customer_rfm AS
WITH reference_date AS (
    SELECT DATE_ADD(MAX(order_date), INTERVAL 1 DAY) AS as_of_date
    FROM orders
    WHERE status <> 'Cancelled'
),
order_totals AS (
    SELECT
        o.order_id,
        o.customer_id,
        o.order_date,
        SUM(oi.quantity * oi.unit_price - oi.discount_amount) AS order_net_sales
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY o.order_id, o.customer_id, o.order_date
),
customer_metrics AS (
    SELECT
        c.customer_id,
        c.customer_name,
        c.city,
        COUNT(ot.order_id) AS frequency_orders,
        COALESCE(SUM(ot.order_net_sales), 0) AS monetary_value,
        MAX(ot.order_date) AS last_purchase_date,
        rd.as_of_date
    FROM customers c
    CROSS JOIN reference_date rd
    LEFT JOIN order_totals ot ON ot.customer_id = c.customer_id
    GROUP BY
        c.customer_id, c.customer_name, c.city, rd.as_of_date
),
customer_recency AS (
    SELECT
        customer_metrics.*,
        CASE
            WHEN frequency_orders = 0 THEN NULL
            ELSE DATEDIFF(as_of_date, last_purchase_date)
        END AS recency_days
    FROM customer_metrics
),
scored_purchasers AS (
    SELECT
        customer_id,
        6 - NTILE(5) OVER (
            ORDER BY recency_days ASC, customer_id ASC
        ) AS recency_score,
        6 - NTILE(5) OVER (
            ORDER BY frequency_orders DESC, customer_id ASC
        ) AS frequency_score,
        6 - NTILE(5) OVER (
            ORDER BY monetary_value DESC, customer_id ASC
        ) AS monetary_score
    FROM customer_recency
    WHERE frequency_orders > 0
),
scored_customers AS (
    SELECT
        cr.*,
        sp.recency_score,
        sp.frequency_score,
        sp.monetary_score
    FROM customer_recency cr
    LEFT JOIN scored_purchasers sp
      ON sp.customer_id = cr.customer_id
)
SELECT
    customer_id,
    customer_name,
    city,
    as_of_date,
    last_purchase_date,
    recency_days,
    frequency_orders,
    monetary_value,
    recency_score,
    frequency_score,
    monetary_score,
    CASE
        WHEN frequency_orders = 0 THEN NULL
        ELSE CONCAT(recency_score, frequency_score, monetary_score)
    END AS rfm_cell,
    CASE
        WHEN frequency_orders = 0 THEN 'Never Purchased'
        WHEN recency_score >= 4
         AND frequency_score >= 4
         AND monetary_score >= 4 THEN 'Champions'
        WHEN recency_score >= 3
         AND frequency_score >= 4 THEN 'Loyal Customers'
        WHEN recency_score = 5
         AND frequency_score = 1 THEN 'New Customers'
        WHEN recency_score >= 4
         AND frequency_score BETWEEN 2 AND 3 THEN 'Potential Loyalists'
        WHEN recency_score <= 2
         AND frequency_score >= 3 THEN 'At Risk'
        WHEN recency_score <= 2
         AND frequency_score <= 2 THEN 'Hibernating'
        WHEN recency_score >= 3
         AND frequency_score >= 2 THEN 'Promising'
        ELSE 'Needs Attention'
    END AS rfm_segment
FROM scored_customers;

-- ------------------------------------------------------------
-- 2. Segment-level summary for management reporting.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_rfm_segment_summary AS
WITH segment_totals AS (
    SELECT
        rfm_segment,
        COUNT(*) AS customer_count,
        AVG(recency_days) AS average_recency_days,
        AVG(frequency_orders) AS average_orders_per_customer,
        AVG(monetary_value) AS average_historical_spend,
        SUM(monetary_value) AS segment_historical_revenue
    FROM v_customer_rfm
    GROUP BY rfm_segment
)
SELECT
    rfm_segment,
    customer_count,
    ROUND(
        100 * customer_count / NULLIF(SUM(customer_count) OVER (), 0),
        2
    ) AS customer_share_pct,
    ROUND(average_recency_days, 1) AS average_recency_days,
    ROUND(average_orders_per_customer, 2) AS average_orders_per_customer,
    ROUND(average_historical_spend, 2) AS average_historical_spend,
    ROUND(segment_historical_revenue, 2) AS segment_historical_revenue
FROM segment_totals;

-- ------------------------------------------------------------
-- 3. Monthly cohort retention.
-- Cohort month = month of a customer's first eligible purchase.
-- Activity month = month in which the customer purchased again.
-- Month index 0 is the acquisition month and should be 100%.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_customer_cohort_retention AS
WITH first_purchase AS (
    SELECT
        customer_id,
        MIN(order_date) AS first_purchase_date
    FROM orders
    WHERE status <> 'Cancelled'
    GROUP BY customer_id
),
customer_cohorts AS (
    SELECT
        customer_id,
        CAST(DATE_FORMAT(first_purchase_date, '%Y-%m-01') AS DATE)
            AS cohort_month
    FROM first_purchase
),
customer_activity AS (
    SELECT DISTINCT
        customer_id,
        CAST(DATE_FORMAT(order_date, '%Y-%m-01') AS DATE)
            AS activity_month
    FROM orders
    WHERE status <> 'Cancelled'
),
cohort_activity AS (
    SELECT
        cc.cohort_month,
        ca.activity_month,
        PERIOD_DIFF(
            EXTRACT(YEAR_MONTH FROM ca.activity_month),
            EXTRACT(YEAR_MONTH FROM cc.cohort_month)
        ) AS cohort_month_index,
        cc.customer_id
    FROM customer_cohorts cc
    JOIN customer_activity ca
      ON ca.customer_id = cc.customer_id
     AND ca.activity_month >= cc.cohort_month
),
cohort_sizes AS (
    SELECT
        cohort_month,
        COUNT(DISTINCT customer_id) AS cohort_size
    FROM customer_cohorts
    GROUP BY cohort_month
),
cohort_retained AS (
    SELECT
        cohort_month,
        cohort_month_index,
        COUNT(DISTINCT customer_id) AS active_customers
    FROM cohort_activity
    GROUP BY cohort_month, cohort_month_index
)
SELECT
    cr.cohort_month,
    cr.cohort_month_index,
    cs.cohort_size,
    cr.active_customers,
    ROUND(100 * cr.active_customers / NULLIF(cs.cohort_size, 0), 2)
        AS retention_pct
FROM cohort_retained cr
JOIN cohort_sizes cs ON cs.cohort_month = cr.cohort_month;

-- ------------------------------------------------------------
-- 4. Repeat-purchase intervals.
-- LAG() compares each eligible order with the previous order.
-- Customers with one or zero eligible orders are retained.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_customer_purchase_intervals AS
WITH ordered_purchases AS (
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
),
purchase_gaps AS (
    SELECT
        customer_id,
        order_id,
        DATEDIFF(order_date, previous_order_date) AS days_between_orders
    FROM ordered_purchases
    WHERE previous_order_date IS NOT NULL
),
gap_summary AS (
    SELECT
        customer_id,
        COUNT(*) AS purchase_interval_count,
        AVG(days_between_orders) AS average_days_between_orders,
        MIN(days_between_orders) AS shortest_days_between_orders,
        MAX(days_between_orders) AS longest_days_between_orders
    FROM purchase_gaps
    GROUP BY customer_id
),
eligible_order_counts AS (
    SELECT
        customer_id,
        COUNT(*) AS eligible_order_count
    FROM orders
    WHERE status <> 'Cancelled'
    GROUP BY customer_id
)
SELECT
    c.customer_id,
    c.customer_name,
    COALESCE(eoc.eligible_order_count, 0) AS eligible_order_count,
    COALESCE(gs.purchase_interval_count, 0) AS purchase_interval_count,
    ROUND(gs.average_days_between_orders, 2) AS average_days_between_orders,
    gs.shortest_days_between_orders,
    gs.longest_days_between_orders
FROM customers c
LEFT JOIN eligible_order_counts eoc ON eoc.customer_id = c.customer_id
LEFT JOIN gap_summary gs ON gs.customer_id = c.customer_id;

-- ------------------------------------------------------------
-- 5. Rule-based inactivity risk.
-- This is a transparent business heuristic, not a trained
-- churn-prediction model. Days are relative to v_customer_rfm's
-- reproducible data-driven as-of date.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_customer_inactivity_risk AS
SELECT
    customer_id,
    customer_name,
    city,
    last_purchase_date,
    recency_days,
    frequency_orders,
    monetary_value,
    rfm_segment,
    CASE
        WHEN frequency_orders = 0 THEN 'Unengaged'
        WHEN recency_days >= 180 AND frequency_orders >= 2 THEN 'High'
        WHEN recency_days >= 90 THEN 'Medium'
        WHEN frequency_orders = 1 AND recency_days >= 60 THEN 'Medium'
        ELSE 'Low'
    END AS inactivity_risk,
    CASE
        WHEN frequency_orders = 0 THEN 'No eligible purchase history'
        WHEN recency_days >= 180 AND frequency_orders >= 2
            THEN 'No purchase for at least 180 days after repeat purchasing'
        WHEN recency_days >= 90
            THEN 'No purchase for at least 90 days'
        WHEN frequency_orders = 1 AND recency_days >= 60
            THEN 'Single-purchase customer inactive for at least 60 days'
        ELSE 'Recent purchase activity or limited inactivity'
    END AS risk_reason
FROM v_customer_rfm;

-- ============================================================
-- Example customer-intelligence analyses
-- ============================================================

-- 1. RFM segments: population share and historical revenue.
SELECT *
FROM v_rfm_segment_summary
ORDER BY segment_historical_revenue DESC;

-- 2. Highest-value Champions and Loyal Customers.
SELECT
    customer_name,
    city,
    recency_days,
    frequency_orders,
    monetary_value,
    rfm_cell,
    rfm_segment
FROM v_customer_rfm
WHERE rfm_segment IN ('Champions', 'Loyal Customers')
ORDER BY monetary_value DESC
LIMIT 50;

-- 3. Monthly cohort retention matrix.
SELECT
    cohort_month,
    cohort_month_index,
    cohort_size,
    active_customers,
    retention_pct
FROM v_customer_cohort_retention
ORDER BY cohort_month, cohort_month_index;

-- 4. Customers with the longest average repurchase interval.
SELECT *
FROM v_customer_purchase_intervals
WHERE purchase_interval_count > 0
ORDER BY average_days_between_orders DESC
LIMIT 50;

-- 5. High and medium inactivity-risk customers for review.
SELECT
    customer_name,
    city,
    recency_days,
    frequency_orders,
    monetary_value,
    inactivity_risk,
    risk_reason
FROM v_customer_inactivity_risk
WHERE inactivity_risk IN ('High', 'Medium')
ORDER BY
    CASE inactivity_risk WHEN 'High' THEN 1 ELSE 2 END,
    recency_days DESC,
    monetary_value DESC
LIMIT 100;

-- 6. Segment-level customer counts and average observed spend.
SELECT
    rfm_segment,
    customer_count,
    average_orders_per_customer,
    average_historical_spend,
    segment_historical_revenue
FROM v_rfm_segment_summary
ORDER BY customer_count DESC;
