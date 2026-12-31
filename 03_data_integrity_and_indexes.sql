-- ============================================================
-- RetailIQ | Phase 1: Data Integrity and Indexing
-- MySQL 8.0.16+
--
-- Run after 01_schema_and_data.sql.
-- This script is safe to re-run: constraints and indexes are
-- created only when they do not already exist.
-- ============================================================

USE retail_sales;

-- 1. Diagnose existing data before enforcing rules.
SELECT 'invalid_or_missing_order_status' AS check_name, COUNT(*) AS issue_count
FROM orders
WHERE status IS NULL
   OR status NOT IN ('Delivered', 'Shipped', 'Cancelled');

SELECT 'negative_or_missing_product_price' AS check_name, COUNT(*) AS issue_count
FROM products
WHERE price IS NULL OR price < 0;

SELECT 'invalid_order_item_quantity' AS check_name, COUNT(*) AS issue_count
FROM order_items
WHERE quantity IS NULL OR quantity <= 0;

SELECT 'negative_or_missing_order_item_price' AS check_name, COUNT(*) AS issue_count
FROM order_items
WHERE unit_price IS NULL OR unit_price < 0;

-- 2. Add CHECK constraints only when missing.
DROP PROCEDURE IF EXISTS add_retailiq_check_constraints;

DELIMITER $$
CREATE PROCEDURE add_retailiq_check_constraints()
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.table_constraints
        WHERE constraint_schema = DATABASE()
          AND table_name = 'orders'
          AND constraint_name = 'chk_orders_status'
          AND constraint_type = 'CHECK'
    ) THEN
        ALTER TABLE orders
        ADD CONSTRAINT chk_orders_status
        CHECK (status IS NOT NULL
               AND status IN ('Delivered', 'Shipped', 'Cancelled'));
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.table_constraints
        WHERE constraint_schema = DATABASE()
          AND table_name = 'products'
          AND constraint_name = 'chk_products_price'
          AND constraint_type = 'CHECK'
    ) THEN
        ALTER TABLE products
        ADD CONSTRAINT chk_products_price
        CHECK (price >= 0);
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.table_constraints
        WHERE constraint_schema = DATABASE()
          AND table_name = 'order_items'
          AND constraint_name = 'chk_order_items_quantity'
          AND constraint_type = 'CHECK'
    ) THEN
        ALTER TABLE order_items
        ADD CONSTRAINT chk_order_items_quantity
        CHECK (quantity > 0);
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.table_constraints
        WHERE constraint_schema = DATABASE()
          AND table_name = 'order_items'
          AND constraint_name = 'chk_order_items_unit_price'
          AND constraint_type = 'CHECK'
    ) THEN
        ALTER TABLE order_items
        ADD CONSTRAINT chk_order_items_unit_price
        CHECK (unit_price >= 0);
    END IF;
END$$
DELIMITER ;

CALL add_retailiq_check_constraints();
DROP PROCEDURE add_retailiq_check_constraints;

-- 3. Add indexes only when missing.
DROP PROCEDURE IF EXISTS add_retailiq_indexes;

DELIMITER $$
CREATE PROCEDURE add_retailiq_indexes()
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.statistics
        WHERE table_schema = DATABASE()
          AND table_name = 'orders'
          AND index_name = 'idx_orders_date_status'
    ) THEN
        CREATE INDEX idx_orders_date_status
        ON orders(order_date, status);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.statistics
        WHERE table_schema = DATABASE()
          AND table_name = 'customers'
          AND index_name = 'idx_customers_city'
    ) THEN
        CREATE INDEX idx_customers_city
        ON customers(city);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.statistics
        WHERE table_schema = DATABASE()
          AND table_name = 'products'
          AND index_name = 'idx_products_category'
    ) THEN
        CREATE INDEX idx_products_category
        ON products(category);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.statistics
        WHERE table_schema = DATABASE()
          AND table_name = 'order_items'
          AND index_name = 'idx_order_items_product'
    ) THEN
        CREATE INDEX idx_order_items_product
        ON order_items(product_id);
    END IF;
END$$
DELIMITER ;

CALL add_retailiq_indexes();
DROP PROCEDURE add_retailiq_indexes;

-- 4. Review the resulting constraints and indexes.
SELECT table_name, constraint_name, constraint_type
FROM information_schema.table_constraints
WHERE constraint_schema = DATABASE()
  AND constraint_type = 'CHECK'
  AND constraint_name IN (
      'chk_orders_status',
      'chk_products_price',
      'chk_order_items_quantity',
      'chk_order_items_unit_price'
  )
ORDER BY table_name, constraint_name;

SELECT table_name, index_name, column_name, seq_in_index
FROM information_schema.statistics
WHERE table_schema = DATABASE()
  AND index_name IN (
      'idx_orders_date_status',
      'idx_customers_city',
      'idx_products_category',
      'idx_order_items_product'
  )
ORDER BY table_name, index_name, seq_in_index;
