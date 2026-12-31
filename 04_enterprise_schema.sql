-- ============================================================
-- RetailIQ | Phase 2: Enterprise Retail Schema
-- MySQL 8.0.16+
--
-- Prerequisites:
--   01_schema_and_data.sql
--   02_analysis_queries.sql
--   03_data_integrity_and_indexes.sql
--
-- This is an additive migration. It preserves the original
-- four tables and their records.
-- ============================================================

USE retail_sales;

-- 1. Store locations and sales channels.
CREATE TABLE IF NOT EXISTS stores (
    store_id INT PRIMARY KEY,
    store_name VARCHAR(100) NOT NULL UNIQUE,
    city VARCHAR(60) NOT NULL,
    sales_channel ENUM('Physical', 'Online') NOT NULL,
    opened_on DATE NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

INSERT INTO stores (store_id, store_name, city, sales_channel, opened_on, is_active)
VALUES
    (1, 'Kolkata Central', 'Kolkata', 'Physical', '2021-04-01', TRUE),
    (2, 'Delhi North', 'Delhi', 'Physical', '2022-01-15', TRUE),
    (3, 'Mumbai West', 'Mumbai', 'Physical', '2020-09-10', TRUE),
    (4, 'Pune City', 'Pune', 'Physical', '2023-02-01', TRUE),
    (5, 'RetailIQ Online', 'Kolkata', 'Online', '2021-01-01', TRUE)
ON DUPLICATE KEY UPDATE
    store_name = VALUES(store_name),
    city = VALUES(city),
    sales_channel = VALUES(sales_channel),
    opened_on = VALUES(opened_on),
    is_active = VALUES(is_active);

-- 2. Suppliers and product sourcing relationships.
CREATE TABLE IF NOT EXISTS suppliers (
    supplier_id INT PRIMARY KEY,
    supplier_name VARCHAR(120) NOT NULL,
    city VARCHAR(60) NOT NULL,
    lead_time_days SMALLINT NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT chk_suppliers_lead_time CHECK (lead_time_days > 0)
);

CREATE TABLE IF NOT EXISTS product_suppliers (
    product_id INT NOT NULL,
    supplier_id INT NOT NULL,
    supplier_sku VARCHAR(50) NOT NULL UNIQUE,
    cost_price DECIMAL(10,2) NOT NULL,
    is_primary BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (product_id, supplier_id),
    CONSTRAINT fk_product_suppliers_product
        FOREIGN KEY (product_id) REFERENCES products(product_id),
    CONSTRAINT fk_product_suppliers_supplier
        FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id),
    CONSTRAINT chk_product_suppliers_cost CHECK (cost_price >= 0)
);

-- 3. Add store attribution to existing orders, without replacing rows.
DROP PROCEDURE IF EXISTS retailiq_add_store_order_column;
DELIMITER $$
CREATE PROCEDURE retailiq_add_store_order_column()
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = DATABASE()
          AND table_name = 'orders'
          AND column_name = 'store_id'
    ) THEN
        ALTER TABLE orders ADD COLUMN store_id INT NULL;
    END IF;
END$$
DELIMITER ;
CALL retailiq_add_store_order_column();
DROP PROCEDURE retailiq_add_store_order_column;

-- Attribute existing starter orders deterministically to a store.
UPDATE orders
SET store_id = MOD(order_id, 5) + 1
WHERE store_id IS NULL;

ALTER TABLE orders MODIFY COLUMN store_id INT NOT NULL;

DROP PROCEDURE IF EXISTS retailiq_add_orders_store_fk;
DELIMITER $$
CREATE PROCEDURE retailiq_add_orders_store_fk()
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.table_constraints
        WHERE constraint_schema = DATABASE()
          AND table_name = 'orders'
          AND constraint_name = 'fk_orders_store'
          AND constraint_type = 'FOREIGN KEY'
    ) THEN
        ALTER TABLE orders
        ADD CONSTRAINT fk_orders_store
        FOREIGN KEY (store_id) REFERENCES stores(store_id);
    END IF;
END$$
DELIMITER ;
CALL retailiq_add_orders_store_fk();
DROP PROCEDURE retailiq_add_orders_store_fk;

-- 4. Capture historical cost and discount values at order-line level.
DROP PROCEDURE IF EXISTS retailiq_add_order_item_financial_columns;
DELIMITER $$
CREATE PROCEDURE retailiq_add_order_item_financial_columns()
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = DATABASE()
          AND table_name = 'order_items'
          AND column_name = 'unit_cost'
    ) THEN
        ALTER TABLE order_items ADD COLUMN unit_cost DECIMAL(10,2) NULL;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = DATABASE()
          AND table_name = 'order_items'
          AND column_name = 'discount_amount'
    ) THEN
        ALTER TABLE order_items
        ADD COLUMN discount_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00;
    END IF;
END$$
DELIMITER ;
CALL retailiq_add_order_item_financial_columns();
DROP PROCEDURE retailiq_add_order_item_financial_columns;

UPDATE order_items oi
JOIN products p ON p.product_id = oi.product_id
SET oi.unit_cost = ROUND(p.price * 0.60, 2)
WHERE oi.unit_cost IS NULL;

ALTER TABLE order_items MODIFY COLUMN unit_cost DECIMAL(10,2) NOT NULL;

-- 5. Current inventory and auditable stock movements.
CREATE TABLE IF NOT EXISTS inventory (
    store_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity_on_hand INT NOT NULL,
    reorder_level INT NOT NULL,
    last_updated DATETIME NOT NULL,
    PRIMARY KEY (store_id, product_id),
    CONSTRAINT fk_inventory_store
        FOREIGN KEY (store_id) REFERENCES stores(store_id),
    CONSTRAINT fk_inventory_product
        FOREIGN KEY (product_id) REFERENCES products(product_id),
    CONSTRAINT chk_inventory_on_hand CHECK (quantity_on_hand >= 0),
    CONSTRAINT chk_inventory_reorder CHECK (reorder_level >= 0)
);

CREATE TABLE IF NOT EXISTS inventory_movements (
    movement_id BIGINT PRIMARY KEY,
    store_id INT NOT NULL,
    product_id INT NOT NULL,
    movement_type ENUM('OPENING', 'RECEIPT', 'SALE', 'ADJUSTMENT') NOT NULL,
    quantity_change INT NOT NULL,
    order_item_id INT NULL,
    reference_note VARCHAR(120),
    movement_date DATETIME NOT NULL,
    CONSTRAINT fk_inventory_movements_store
        FOREIGN KEY (store_id) REFERENCES stores(store_id),
    CONSTRAINT fk_inventory_movements_product
        FOREIGN KEY (product_id) REFERENCES products(product_id),
    CONSTRAINT fk_inventory_movements_order_item
        FOREIGN KEY (order_item_id) REFERENCES order_items(order_item_id),
    UNIQUE KEY uq_inventory_movement_order_item (order_item_id),
    CONSTRAINT chk_inventory_movement_nonzero CHECK (quantity_change <> 0),
    CONSTRAINT chk_inventory_sale_direction
        CHECK (movement_type <> 'SALE' OR quantity_change < 0)
);

-- 6. Payment records. One payment attempt per order in this
-- portfolio model; partial/multiple captures are future work.
CREATE TABLE IF NOT EXISTS payments (
    payment_id BIGINT PRIMARY KEY,
    order_id INT NOT NULL UNIQUE,
    amount DECIMAL(12,2) NOT NULL,
    payment_method ENUM('UPI', 'Card', 'NetBanking', 'COD', 'Wallet') NOT NULL,
    payment_status ENUM('Paid', 'Pending', 'Failed') NOT NULL,
    transaction_reference VARCHAR(80) NOT NULL UNIQUE,
    payment_date DATETIME NOT NULL,
    CONSTRAINT fk_payments_order
        FOREIGN KEY (order_id) REFERENCES orders(order_id),
    CONSTRAINT chk_payments_amount CHECK (amount >= 0)
);

-- 7. Returns and returned order-line details.
CREATE TABLE IF NOT EXISTS sales_returns (
    return_id BIGINT PRIMARY KEY,
    order_id INT NOT NULL,
    return_date DATETIME NOT NULL,
    return_status ENUM('Requested', 'Approved', 'Rejected', 'Refunded') NOT NULL,
    return_reason VARCHAR(80) NOT NULL,
    CONSTRAINT fk_sales_returns_order
        FOREIGN KEY (order_id) REFERENCES orders(order_id),
    KEY idx_sales_returns_order_status (order_id, return_status)
);

CREATE TABLE IF NOT EXISTS sales_return_items (
    return_item_id BIGINT PRIMARY KEY,
    return_id BIGINT NOT NULL,
    order_item_id INT NOT NULL,
    quantity INT NOT NULL,
    refund_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT fk_sales_return_items_return
        FOREIGN KEY (return_id) REFERENCES sales_returns(return_id),
    CONSTRAINT fk_sales_return_items_order_item
        FOREIGN KEY (order_item_id) REFERENCES order_items(order_item_id),
    UNIQUE KEY uq_sales_return_order_item (return_id, order_item_id),
    CONSTRAINT chk_sales_return_quantity CHECK (quantity > 0),
    CONSTRAINT chk_sales_return_refund CHECK (refund_amount >= 0)
);

-- 8. Helpful index for store-level order reporting.
DROP PROCEDURE IF EXISTS retailiq_add_orders_store_date_index;
DELIMITER $$
CREATE PROCEDURE retailiq_add_orders_store_date_index()
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.statistics
        WHERE table_schema = DATABASE()
          AND table_name = 'orders'
          AND index_name = 'idx_orders_store_date'
    ) THEN
        CREATE INDEX idx_orders_store_date ON orders(store_id, order_date);
    END IF;
END$$
DELIMITER ;
CALL retailiq_add_orders_store_date_index();
DROP PROCEDURE retailiq_add_orders_store_date_index;

-- 9. Confirm the expanded model.
SHOW TABLES;
DESCRIBE orders;
DESCRIBE order_items;
