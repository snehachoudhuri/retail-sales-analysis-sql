-- Retail Sales Analysis: business questions and SQL solutions
USE retail_sales;

-- 1. View all customers from Kolkata.
SELECT *
FROM customers
WHERE city = 'Kolkata';

-- 2. List orders with customer names (INNER JOIN).
SELECT o.order_id, c.customer_name, o.order_date, o.status
FROM orders o
INNER JOIN customers c ON o.customer_id = c.customer_id
ORDER BY o.order_date;

-- 3. Calculate the value of each order.
SELECT order_id, SUM(quantity * unit_price) AS order_total
FROM order_items
GROUP BY order_id
ORDER BY order_total DESC;

-- 4. Calculate total revenue from non-cancelled orders.
SELECT SUM(oi.quantity * oi.unit_price) AS total_revenue
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.status <> 'Cancelled';

-- 5. Find the top 5 best-selling products by quantity.
SELECT p.product_name, SUM(oi.quantity) AS units_sold
FROM products p
JOIN order_items oi ON p.product_id = oi.product_id
JOIN orders o ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled'
GROUP BY p.product_id, p.product_name
ORDER BY units_sold DESC
LIMIT 5;

-- 6. Find customers who have placed more than one order.
SELECT c.customer_name, COUNT(o.order_id) AS number_of_orders
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.customer_name
HAVING COUNT(o.order_id) > 1;

-- 7. Show revenue by product category.
SELECT p.category, SUM(oi.quantity * oi.unit_price) AS category_revenue
FROM products p
JOIN order_items oi ON p.product_id = oi.product_id
JOIN orders o ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled'
GROUP BY p.category
ORDER BY category_revenue DESC;

-- 8. Find customers whose total spending is above the average customer spend.
SELECT c.customer_name,
       SUM(oi.quantity * oi.unit_price) AS total_spent
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.status <> 'Cancelled'
GROUP BY c.customer_id, c.customer_name
HAVING SUM(oi.quantity * oi.unit_price) >
(
    SELECT AVG(customer_total)
    FROM (
        SELECT SUM(oi2.quantity * oi2.unit_price) AS customer_total
        FROM orders o2
        JOIN order_items oi2 ON o2.order_id = oi2.order_id
        WHERE o2.status <> 'Cancelled'
        GROUP BY o2.customer_id
    ) AS customer_spending
);

-- 9. Create a reusable view for order-level sales.
CREATE OR REPLACE VIEW order_sales_summary AS
SELECT o.order_id, o.order_date, c.customer_name,
       SUM(oi.quantity * oi.unit_price) AS order_total
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.status <> 'Cancelled'
GROUP BY o.order_id, o.order_date, c.customer_name;

-- 10. Query the view.
SELECT *
FROM order_sales_summary
ORDER BY order_total DESC;
