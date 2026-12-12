-- Retail Sales Analysis Project
-- Database: MySQL 8+

CREATE DATABASE IF NOT EXISTS retail_sales;
USE retail_sales;

DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    city VARCHAR(60),
    signup_date DATE
);

CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    category VARCHAR(60),
    price DECIMAL(10,2) NOT NULL
);

CREATE TABLE orders (
    order_id INT PRIMARY KEY,
    customer_id INT NOT NULL,
    order_date DATE NOT NULL,
    status VARCHAR(20),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE order_items (
    order_item_id INT PRIMARY KEY,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (order_id) REFERENCES orders(order_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

INSERT INTO customers VALUES
(1, 'Aarav Sen', 'Kolkata', '2025-01-12'),
(2, 'Riya Das', 'Delhi', '2025-02-03'),
(3, 'Kabir Roy', 'Kolkata', '2025-02-18'),
(4, 'Ananya Bose', 'Mumbai', '2025-03-01'),
(5, 'Ishaan Mehta', 'Pune', '2025-03-15'),
(6, 'Mira Ghosh', 'Delhi', '2025-04-09');

INSERT INTO products VALUES
(101, 'Wireless Mouse', 'Electronics', 799.00),
(102, 'Keyboard', 'Electronics', 1499.00),
(103, 'Notebook Set', 'Stationery', 299.00),
(104, 'Water Bottle', 'Lifestyle', 499.00),
(105, 'Desk Lamp', 'Home', 1199.00),
(106, 'Backpack', 'Lifestyle', 1899.00);

INSERT INTO orders VALUES
(1001, 1, '2025-04-01', 'Delivered'),
(1002, 2, '2025-04-03', 'Delivered'),
(1003, 1, '2025-04-10', 'Shipped'),
(1004, 3, '2025-04-12', 'Delivered'),
(1005, 4, '2025-04-15', 'Cancelled'),
(1006, 5, '2025-04-18', 'Delivered'),
(1007, 6, '2025-05-02', 'Delivered'),
(1008, 2, '2025-05-05', 'Shipped');

INSERT INTO order_items VALUES
(1, 1001, 101, 2, 799.00),
(2, 1001, 103, 3, 299.00),
(3, 1002, 102, 1, 1499.00),
(4, 1002, 104, 2, 499.00),
(5, 1003, 106, 1, 1899.00),
(6, 1003, 105, 1, 1199.00),
(7, 1004, 103, 5, 299.00),
(8, 1004, 104, 1, 499.00),
(9, 1005, 106, 1, 1899.00),
(10, 1006, 101, 1, 799.00),
(11, 1006, 105, 2, 1199.00),
(12, 1007, 102, 1, 1499.00),
(13, 1007, 103, 2, 299.00),
(14, 1008, 104, 3, 499.00);
