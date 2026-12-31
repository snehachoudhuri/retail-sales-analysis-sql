
-- =====================================================
-- RetailIQ
-- Phase 1: Data Integrity and Index Optimisation
-- MySQL 8.0+
-- =====================================================

USE retail_sales;

-- 1. Enforce valid order statuses
ALTER TABLE orders
ADD CONSTRAINT chk_order_status
CHECK (status IN ('Delivered', 'Shipped', 'Cancelled'));

-- 2. Ensure product prices are non-negative
ALTER TABLE products
ADD CONSTRAINT chk_product_price
CHECK (price >= 0);

-- 3. Ensure order quantities are positive
ALTER TABLE order_items
ADD CONSTRAINT chk_order_quantity
CHECK (quantity > 0);

-- 4. Ensure transaction prices are non-negative
ALTER TABLE order_items
ADD CONSTRAINT chk_unit_price
CHECK (unit_price >= 0);

-- 5. Index frequently queried columns

CREATE INDEX idx_orders_date_status
ON orders(order_date, status);

CREATE INDEX idx_customers_city
ON customers(city);

CREATE INDEX idx_products_category
ON products(category);

CREATE INDEX idx_order_items_product
ON order_items(product_id);

-- 6. Verify indexes
SHOW INDEX FROM orders;
SHOW INDEX FROM customers;
SHOW INDEX FROM products;
SHOW INDEX FROM order_items;
