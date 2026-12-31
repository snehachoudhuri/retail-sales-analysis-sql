-- ============================================================
-- RetailIQ | Phase 1: Automated Validation
-- Run after 01_schema_and_data.sql, 02_analysis_queries.sql,
-- and 03_data_integrity_and_indexes.sql.
-- Any failed assertion raises an SQL exception so CI fails.
-- ============================================================

USE retail_sales;

-- Human-readable data-quality diagnostics.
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

-- Machine-enforced assertions for repeatable CI execution.
DROP PROCEDURE IF EXISTS assert_retailiq_phase1;

DELIMITER $$
CREATE PROCEDURE assert_retailiq_phase1()
BEGIN
    DECLARE issue_count INT DEFAULT 0;
    DECLARE object_count INT DEFAULT 0;

    SELECT COUNT(*) INTO issue_count
    FROM orders
    WHERE status IS NULL
       OR status NOT IN ('Delivered', 'Shipped', 'Cancelled');

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Validation failed: invalid or missing order status';
    END IF;

    SELECT COUNT(*) INTO issue_count
    FROM products
    WHERE price IS NULL OR price < 0;

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Validation failed: invalid product price';
    END IF;

    SELECT COUNT(*) INTO issue_count
    FROM order_items
    WHERE quantity IS NULL OR quantity <= 0
       OR unit_price IS NULL OR unit_price < 0;

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Validation failed: invalid order item quantity or unit price';
    END IF;

    SELECT COUNT(*) INTO object_count
    FROM information_schema.table_constraints
    WHERE constraint_schema = DATABASE()
      AND constraint_type = 'CHECK'
      AND constraint_name IN (
          'chk_orders_status',
          'chk_products_price',
          'chk_order_items_quantity',
          'chk_order_items_unit_price'
      );

    IF object_count <> 4 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Validation failed: expected CHECK constraints are missing';
    END IF;

    SELECT COUNT(DISTINCT index_name) INTO object_count
    FROM information_schema.statistics
    WHERE table_schema = DATABASE()
      AND index_name IN (
          'idx_orders_date_status',
          'idx_customers_city',
          'idx_products_category',
          'idx_order_items_product'
      );

    IF object_count <> 4 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Validation failed: expected indexes are missing';
    END IF;

    SELECT COUNT(*) INTO object_count
    FROM information_schema.views
    WHERE table_schema = DATABASE()
      AND table_name = 'order_sales_summary';

    IF object_count <> 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Validation failed: order_sales_summary view is missing';
    END IF;

    SELECT COUNT(*) INTO object_count FROM customers;
    IF object_count <> 6 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Validation failed: unexpected customer row count';
    END IF;

    SELECT COUNT(*) INTO object_count FROM products;
    IF object_count <> 6 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Validation failed: unexpected product row count';
    END IF;

    SELECT COUNT(*) INTO object_count FROM orders;
    IF object_count <> 8 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Validation failed: unexpected order row count';
    END IF;

    SELECT COUNT(*) INTO object_count FROM order_items;
    IF object_count <> 14 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Validation failed: unexpected order item row count';
    END IF;

    SELECT 'RetailIQ Phase 1 validation passed' AS result;
END$$
DELIMITER ;

CALL assert_retailiq_phase1();
DROP PROCEDURE assert_retailiq_phase1;
