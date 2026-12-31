-- ============================================================
-- RetailIQ | Phase 2: Dataset and Relational Integrity Checks
-- Run after 04_enterprise_schema.sql and scripts/generate_data.py.
-- ============================================================

USE retail_sales;

-- A. Volume checks: targets include the original starter rows.
SELECT 'customers' AS table_name, COUNT(*) AS actual_rows, 1000 AS expected_minimum
FROM customers
UNION ALL
SELECT 'products', COUNT(*), 150 FROM products
UNION ALL
SELECT 'orders', COUNT(*), 10000 FROM orders
UNION ALL
SELECT 'order_items', COUNT(*), 20000 FROM order_items
UNION ALL
SELECT 'stores', COUNT(*), 5 FROM stores
UNION ALL
SELECT 'suppliers', COUNT(*), 20 FROM suppliers
UNION ALL
SELECT 'payments', COUNT(*), 10000 FROM payments
UNION ALL
SELECT 'inventory', COUNT(*), 750 FROM inventory;

-- B. Assertions fail the workflow if the target model is incomplete.
DROP PROCEDURE IF EXISTS assert_retailiq_phase2;
DELIMITER $$
CREATE PROCEDURE assert_retailiq_phase2()
BEGIN
    DECLARE row_count BIGINT DEFAULT 0;
    DECLARE issue_count BIGINT DEFAULT 0;

    SELECT COUNT(*) INTO row_count FROM customers;
    IF row_count < 1000 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: expected at least 1,000 customers';
    END IF;

    SELECT COUNT(*) INTO row_count FROM products;
    IF row_count < 150 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: expected at least 150 products';
    END IF;

    SELECT COUNT(*) INTO row_count FROM orders;
    IF row_count < 10000 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: expected at least 10,000 orders';
    END IF;

    SELECT COUNT(*) INTO row_count FROM order_items;
    IF row_count < 20000 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: expected at least 20,000 order items';
    END IF;

    SELECT COUNT(*) INTO row_count FROM stores;
    IF row_count <> 5 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: expected five stores';
    END IF;

    SELECT COUNT(*) INTO row_count FROM suppliers;
    IF row_count <> 20 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: expected twenty suppliers';
    END IF;

    SELECT COUNT(*) INTO row_count FROM inventory;
    IF row_count <> 750 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: expected 750 store/product inventory balances';
    END IF;

    SELECT COUNT(DISTINCT product_id) INTO row_count FROM product_suppliers;
    IF row_count <> 150 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: every product must have supplier coverage';
    END IF;

    SELECT COUNT(*) INTO issue_count
    FROM (
        SELECT product_id
        FROM product_suppliers
        GROUP BY product_id
        HAVING SUM(is_primary) <> 1
    ) AS products_with_invalid_primary_supplier;
    IF issue_count > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: each product must have exactly one primary supplier';
    END IF;

    SELECT COUNT(*) INTO row_count FROM payments;
    IF row_count <> (SELECT COUNT(*) FROM orders) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: every order must have one payment record';
    END IF;

    SELECT COUNT(*) INTO issue_count
    FROM orders o
    LEFT JOIN stores s ON s.store_id = o.store_id
    WHERE s.store_id IS NULL;
    IF issue_count > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: orders with missing store references';
    END IF;

    SELECT COUNT(*) INTO issue_count
    FROM order_items
    WHERE unit_cost IS NULL OR unit_cost < 0 OR discount_amount < 0;
    IF issue_count > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: invalid order-line financial values';
    END IF;

    SELECT COUNT(*) INTO issue_count
    FROM inventory
    WHERE quantity_on_hand < 0 OR reorder_level < 0;
    IF issue_count > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: invalid inventory quantities';
    END IF;

    SELECT COUNT(*) INTO issue_count
    FROM inventory i
    LEFT JOIN (
        SELECT store_id, product_id, SUM(quantity_change) AS movement_balance
        FROM inventory_movements
        GROUP BY store_id, product_id
    ) m
      ON m.store_id = i.store_id
     AND m.product_id = i.product_id
    WHERE m.movement_balance IS NULL
       OR m.movement_balance <> i.quantity_on_hand;
    IF issue_count > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: inventory does not reconcile to stock movements';
    END IF;

    SELECT COUNT(*) INTO issue_count
    FROM inventory_movements
    WHERE movement_type = 'SALE'
      AND (quantity_change >= 0 OR order_item_id IS NULL);
    IF issue_count > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: invalid sale inventory movement';
    END IF;

    SELECT COUNT(*) INTO issue_count
    FROM sales_return_items sri
    JOIN order_items oi ON oi.order_item_id = sri.order_item_id
    WHERE sri.quantity > oi.quantity;
    IF issue_count > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: returned quantity exceeds purchased quantity';
    END IF;

    SELECT COUNT(*) INTO issue_count
    FROM sales_returns sr
    JOIN orders o ON o.order_id = sr.order_id
    WHERE o.status <> 'Delivered';
    IF issue_count > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: returns must reference delivered orders';
    END IF;

    SELECT COUNT(*) INTO row_count FROM sales_returns;
    IF row_count = 0 OR row_count <> (SELECT COUNT(*) FROM sales_return_items) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: each return must have one return line';
    END IF;

    SELECT COUNT(*) INTO issue_count
    FROM payments p
    JOIN orders o ON o.order_id = p.order_id
    WHERE (o.status = 'Cancelled' AND p.payment_status <> 'Failed')
       OR (o.status = 'Delivered' AND p.payment_status = 'Failed');
    IF issue_count > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phase 2 failed: payment status conflicts with order status';
    END IF;

    SELECT 'RetailIQ Phase 2 validation passed' AS result;
END$$
DELIMITER ;

CALL assert_retailiq_phase2();
DROP PROCEDURE assert_retailiq_phase2;
