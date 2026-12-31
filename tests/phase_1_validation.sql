-- ============================================================
-- RetailIQ | Phase 1: Validation
-- Run after 03_data_integrity_and_indexes.sql.
-- Expected: all data-quality issue counts are zero.
-- ============================================================

USE retail_sales;

-- A. Data-quality checks
SELECT 'invalid_or_missing_order_status' AS check_name, COUNT(*) AS issue_count
FROM orders
WHERE status IS NULL
   OR status NOT IN ('Delivered', 'Shipped', 'Cancelled')
UNION ALL
SELECT 'negative_or_missing_product_price', COUNT(*)
FROM products
WHERE price IS NULL OR price < 0
UNION ALL
SELECT 'invalid_order_item_quantity', COUNT(*)
FROM order_items
WHERE quantity IS NULL OR quantity <= 0
UNION ALL
SELECT 'negative_or_missing_order_item_price', COUNT(*)
FROM order_items
WHERE unit_price IS NULL OR unit_price < 0;

-- B. Required CHECK constraints
SELECT
    expected.constraint_name,
    CASE WHEN actual.constraint_name IS NULL THEN 'MISSING' ELSE 'PRESENT' END AS validation_status
FROM (
    SELECT 'chk_orders_status' AS constraint_name
    UNION ALL SELECT 'chk_products_price'
    UNION ALL SELECT 'chk_order_items_quantity'
    UNION ALL SELECT 'chk_order_items_unit_price'
) AS expected
LEFT JOIN information_schema.table_constraints AS actual
    ON actual.constraint_schema = DATABASE()
   AND actual.constraint_type = 'CHECK'
   AND actual.constraint_name = expected.constraint_name
ORDER BY expected.constraint_name;

-- C. Required indexes
SELECT
    expected.index_name,
    CASE WHEN actual.index_name IS NULL THEN 'MISSING' ELSE 'PRESENT' END AS validation_status
FROM (
    SELECT 'idx_orders_date_status' AS index_name
    UNION ALL SELECT 'idx_customers_city'
    UNION ALL SELECT 'idx_products_category'
    UNION ALL SELECT 'idx_order_items_product'
) AS expected
LEFT JOIN (
    SELECT DISTINCT index_name
    FROM information_schema.statistics
    WHERE table_schema = DATABASE()
) AS actual
    ON actual.index_name = expected.index_name
ORDER BY expected.index_name;
