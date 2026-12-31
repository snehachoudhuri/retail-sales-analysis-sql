"""Generate a deterministic synthetic RetailIQ dataset in MySQL.

Usage:
    python scripts/generate_data.py

Environment variables:
    MYSQL_HOST, MYSQL_PORT, MYSQL_USER, MYSQL_PASSWORD, MYSQL_DATABASE

The script is repeatable: it uses stable IDs and INSERT IGNORE / UPSERT
semantics so rerunning with the same seed does not duplicate records.
It does not delete the original starter records.
"""

from __future__ import annotations

import os
import random
from datetime import date, datetime, timedelta
from decimal import Decimal, ROUND_HALF_UP
from typing import Iterable, Sequence

import mysql.connector


SEED = int(os.getenv("RETAILIQ_SEED", "20261231"))
TARGET_CUSTOMERS = 1_000
TARGET_PRODUCTS = 150
TARGET_ORDERS = 10_000
BATCH_SIZE = 500

FIRST_NAMES = [
    "Aarav", "Aditi", "Advait", "Aisha", "Ananya", "Arjun", "Diya",
    "Ishaan", "Kabir", "Kavya", "Meera", "Mira", "Neel", "Nisha",
    "Riya", "Rohan", "Sana", "Vihaan", "Vivaan", "Zoya"
]
LAST_NAMES = [
    "Banerjee", "Basu", "Chatterjee", "Das", "Dutta", "Ghosh",
    "Gupta", "Iyer", "Kapoor", "Mehta", "Mukherjee", "Nair",
    "Roy", "Sen", "Sharma", "Singh", "Sinha", "Verma"
]
CITIES = ["Kolkata", "Delhi", "Mumbai", "Pune", "Bengaluru", "Hyderabad", "Chennai"]
CATEGORIES = ["Electronics", "Home", "Lifestyle", "Stationery", "Accessories"]
PRODUCT_TYPES = [
    "Wireless Mouse", "Mechanical Keyboard", "USB-C Hub", "Desk Lamp",
    "Notebook Set", "Water Bottle", "Travel Backpack", "Phone Stand",
    "Bluetooth Speaker", "Monitor Riser", "Laptop Sleeve", "LED Strip",
    "Charging Cable", "Office Chair", "Storage Organizer"
]
SUPPLIER_NAMES = [
    "Eastern Trade Co.", "Metro Wholesale", "BluePeak Distributors",
    "Summit Supply House", "Nova Components", "Urban Source Ltd.",
    "Prime Merchants", "Vertex Imports", "Aster Retail Supply",
    "Crestline Traders", "Golden Route Supply", "Northstar Goods",
    "Evergreen Distributors", "Pioneer Wholesale", "Atlas Product House",
    "Silverline Components", "Harbor Trading", "BrightPath Supply",
    "Central Merchandise", "Keystone Retail Partners"
]
SUPPLIER_CITIES = ["Kolkata", "Delhi", "Mumbai", "Pune", "Chennai", "Bengaluru"]
PAYMENT_METHODS = ["UPI", "Card", "NetBanking", "COD", "Wallet"]
RETURN_REASONS = [
    "Damaged item", "Wrong product", "Not as described",
    "Changed mind", "Missing components"
]
START_DATE = date(2024, 1, 1)
END_DATE = date(2025, 12, 31)


def money(value: Decimal | float | int) -> Decimal:
    """Return a monetary value rounded to two decimal places."""
    return Decimal(str(value)).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)


def random_date(rng: random.Random, start: date, end: date) -> date:
    """Choose a deterministic random date from an inclusive range."""
    span = (end - start).days
    return start + timedelta(days=rng.randint(0, span))


def make_customer_row(customer_id: int, rng: random.Random) -> tuple:
    full_name = f"{rng.choice(FIRST_NAMES)} {rng.choice(LAST_NAMES)}"
    city = rng.choice(CITIES)
    signup = random_date(rng, date(2023, 1, 1), END_DATE)
    return customer_id, full_name, city, signup


def make_product_row(product_id: int, rng: random.Random) -> tuple:
    product_type = rng.choice(PRODUCT_TYPES)
    suffix = f" Model {product_id - 100:03d}"
    name = product_type + suffix
    category = rng.choice(CATEGORIES)
    price = money(rng.randint(199, 12_999))
    return product_id, name, category, price


def line_financials(quantity: int, unit_price: Decimal, unit_cost: Decimal,
                    discount_rate: Decimal) -> tuple[Decimal, Decimal]:
    """Return (discount amount, extended unit cost) for one order line."""
    if quantity <= 0:
        raise ValueError("quantity must be positive")
    if unit_price < 0 or unit_cost < 0:
        raise ValueError("prices cannot be negative")
    if discount_rate < 0 or discount_rate > Decimal("0.50"):
        raise ValueError("discount_rate must be between 0 and 0.50")
    gross = unit_price * quantity
    discount = money(gross * discount_rate)
    return discount, money(unit_cost * quantity)


def batched(rows: Sequence[tuple], size: int = BATCH_SIZE) -> Iterable[Sequence[tuple]]:
    for offset in range(0, len(rows), size):
        yield rows[offset:offset + size]


def insert_many(cursor, statement: str, rows: Sequence[tuple]) -> None:
    for batch in batched(rows):
        cursor.executemany(statement, batch)


def require_phase2_schema(cursor) -> None:
    required = {
        "stores", "suppliers", "product_suppliers", "inventory",
        "inventory_movements", "payments", "sales_returns",
        "sales_return_items"
    }
    cursor.execute("SHOW TABLES")
    present = {row[0] for row in cursor.fetchall()}
    missing = sorted(required - present)
    if missing:
        raise RuntimeError(
            "Phase 2 schema is missing. Run 04_enterprise_schema.sql first. "
            f"Missing tables: {', '.join(missing)}"
        )


def generate_dataset(connection, seed: int = SEED) -> dict:
    rng = random.Random(seed)
    cursor = connection.cursor()
    require_phase2_schema(cursor)

    # Reference suppliers.
    suppliers = [
        (
            supplier_id,
            name,
            SUPPLIER_CITIES[(supplier_id - 1) % len(SUPPLIER_CITIES)],
            rng.randint(3, 21),
            True
        )
        for supplier_id, name in enumerate(SUPPLIER_NAMES, start=1)
    ]
    insert_many(
        cursor,
        """INSERT IGNORE INTO suppliers
           (supplier_id, supplier_name, city, lead_time_days, is_active)
           VALUES (%s, %s, %s, %s, %s)""",
        suppliers
    )

    # Additional customers and products. The original six of each are kept.
    customers = [
        make_customer_row(customer_id, rng)
        for customer_id in range(7, TARGET_CUSTOMERS + 1)
    ]
    insert_many(
        cursor,
        """INSERT IGNORE INTO customers
           (customer_id, customer_name, city, signup_date)
           VALUES (%s, %s, %s, %s)""",
        customers
    )

    products = [
        make_product_row(product_id, rng)
        for product_id in range(107, 101 + TARGET_PRODUCTS + 1)
    ]
    insert_many(
        cursor,
        """INSERT IGNORE INTO products
           (product_id, product_name, category, price)
           VALUES (%s, %s, %s, %s)""",
        products
    )

    cursor.execute("SELECT customer_id FROM customers ORDER BY customer_id")
    customer_ids = [row[0] for row in cursor.fetchall()]
    cursor.execute("SELECT product_id, price FROM products ORDER BY product_id")
    product_rows = cursor.fetchall()
    product_ids = [row[0] for row in product_rows]
    price_by_product = {row[0]: money(row[1]) for row in product_rows}
    if len(customer_ids) != TARGET_CUSTOMERS or len(product_ids) != TARGET_PRODUCTS:
        raise RuntimeError("Unexpected customer/product count after seed insertion.")

    # Supplier assortment and indicative cost price per product.
    product_supplier_rows = []
    primary_cost = {}
    for product_id in product_ids:
        chosen = rng.sample(range(1, len(SUPPLIER_NAMES) + 1), rng.randint(1, 3))
        for position, supplier_id in enumerate(chosen):
            cost = money(price_by_product[product_id] * Decimal(str(rng.uniform(0.45, 0.72))))
            product_supplier_rows.append((
                product_id,
                supplier_id,
                f"SUP-{supplier_id:02d}-SKU-{product_id:04d}",
                cost,
                position == 0
            ))
            if position == 0:
                primary_cost[product_id] = cost
    insert_many(
        cursor,
        """INSERT IGNORE INTO product_suppliers
           (product_id, supplier_id, supplier_sku, cost_price, is_primary)
           VALUES (%s, %s, %s, %s, %s)""",
        product_supplier_rows
    )
    connection.commit()

    # New transactional orders; the original eight remain unchanged.
    order_rows = []
    order_metadata = {}
    order_item_rows = []
    next_order_item_id = 100
    store_ids = [1, 2, 3, 4, 5]

    for order_id in range(1009, 1009 + TARGET_ORDERS - 8):
        customer_id = rng.choice(customer_ids)
        store_id = rng.choice(store_ids)
        order_date = random_date(rng, START_DATE, END_DATE)
        status = rng.choices(
            ["Delivered", "Shipped", "Cancelled"],
            weights=[0.76, 0.16, 0.08],
            k=1
        )[0]
        order_rows.append((order_id, customer_id, order_date, status, store_id))
        order_metadata[order_id] = (order_date, status, store_id)

        line_count = rng.randint(1, 4)
        selected_products = rng.sample(product_ids, line_count)
        for product_id in selected_products:
            quantity = rng.randint(1, 4)
            unit_price = price_by_product[product_id]
            unit_cost = primary_cost[product_id]
            discount_rate = Decimal(str(rng.choices(
                [0.00, 0.05, 0.10, 0.15],
                weights=[0.40, 0.35, 0.20, 0.05],
                k=1
            )[0]))
            discount_amount, _ = line_financials(
                quantity, unit_price, unit_cost, discount_rate
            )
            order_item_rows.append((
                next_order_item_id,
                order_id,
                product_id,
                quantity,
                unit_price,
                unit_cost,
                discount_amount
            ))
            next_order_item_id += 1

    insert_many(
        cursor,
        """INSERT IGNORE INTO orders
           (order_id, customer_id, order_date, status, store_id)
           VALUES (%s, %s, %s, %s, %s)""",
        order_rows
    )
    connection.commit()

    insert_many(
        cursor,
        """INSERT IGNORE INTO order_items
           (order_item_id, order_id, product_id, quantity, unit_price,
            unit_cost, discount_amount)
           VALUES (%s, %s, %s, %s, %s, %s, %s)""",
        order_item_rows
    )
    connection.commit()

    # One payment record per order in this simplified model.
    cursor.execute(
        """SELECT o.order_id, o.status, o.order_date,
                  COALESCE(SUM(oi.quantity * oi.unit_price - oi.discount_amount), 0) AS order_total
           FROM orders o
           LEFT JOIN order_items oi ON oi.order_id = o.order_id
           GROUP BY o.order_id, o.status, o.order_date
           ORDER BY o.order_id"""
    )
    payment_rng = random.Random(seed + 11)
    payment_rows = []
    order_financials = []
    for order_id, status, order_date, total in cursor.fetchall():
        total = money(total)
        if status == "Cancelled":
            payment_status = "Failed"
            payment_amount = money(0)
        elif status == "Shipped" and payment_rng.random() < 0.06:
            payment_status = "Pending"
            payment_amount = total
        else:
            payment_status = "Paid"
            payment_amount = total
        method = payment_rng.choice(PAYMENT_METHODS)
        payment_date = datetime.combine(order_date, datetime.min.time()) + timedelta(
            days=payment_rng.randint(0, 2),
            hours=payment_rng.randint(8, 20)
        )
        payment_rows.append((
            order_id,
            order_id,
            payment_amount,
            method,
            payment_status,
            f"RETAILIQ-TXN-{order_id}",
            payment_date
        ))
        order_financials.append((order_id, status, order_date, total))

    insert_many(
        cursor,
        """INSERT INTO payments
           (payment_id, order_id, amount, payment_method, payment_status,
            transaction_reference, payment_date)
           VALUES (%s, %s, %s, %s, %s, %s, %s)
           ON DUPLICATE KEY UPDATE
             amount = VALUES(amount),
             payment_method = VALUES(payment_method),
             payment_status = VALUES(payment_status),
             transaction_reference = VALUES(transaction_reference),
             payment_date = VALUES(payment_date)""",
        payment_rows
    )
    connection.commit()

    # Generate a small, realistic set of returns for delivered order lines.
    return_rng = random.Random(seed + 29)
    cursor.execute(
        """SELECT oi.order_item_id, oi.order_id, oi.quantity, oi.unit_price,
                  oi.discount_amount, o.order_date, o.status
           FROM order_items oi
           JOIN orders o ON o.order_id = oi.order_id
           WHERE o.status = 'Delivered'
           ORDER BY oi.order_item_id"""
    )
    return_headers = []
    return_lines = []
    for item_id, order_id, quantity, unit_price, discount_amount, order_date, _status in cursor.fetchall():
        if return_rng.random() >= 0.035:
            continue
        return_id = 500_000 + item_id
        return_item_id = 600_000 + item_id
        returned_quantity = return_rng.randint(1, quantity)
        return_status = return_rng.choices(
            ["Refunded", "Approved", "Rejected"],
            weights=[0.75, 0.15, 0.10],
            k=1
        )[0]
        reason = return_rng.choice(RETURN_REASONS)
        return_date = datetime.combine(order_date, datetime.min.time()) + timedelta(
            days=return_rng.randint(2, 30),
            hours=return_rng.randint(8, 18)
        )
        net_line_total = money(Decimal(quantity) * money(unit_price) - money(discount_amount))
        refund = money(net_line_total * Decimal(returned_quantity) / Decimal(quantity))
        if return_status == "Rejected":
            refund = money(0)
        return_headers.append((return_id, order_id, return_date, return_status, reason))
        return_lines.append((return_item_id, return_id, item_id, returned_quantity, refund))

    insert_many(
        cursor,
        """INSERT IGNORE INTO sales_returns
           (return_id, order_id, return_date, return_status, return_reason)
           VALUES (%s, %s, %s, %s, %s)""",
        return_headers
    )
    insert_many(
        cursor,
        """INSERT IGNORE INTO sales_return_items
           (return_item_id, return_id, order_item_id, quantity, refund_amount)
           VALUES (%s, %s, %s, %s, %s)""",
        return_lines
    )
    connection.commit()

    # Inventory is reconciled from opening stock and non-cancelled sales.
    cursor.execute(
        """SELECT o.store_id, oi.product_id, SUM(oi.quantity) AS units_sold
           FROM orders o
           JOIN order_items oi ON oi.order_id = o.order_id
           WHERE o.status <> 'Cancelled'
           GROUP BY o.store_id, oi.product_id"""
    )
    sold_by_stock_key = {
        (store_id, product_id): int(units_sold)
        for store_id, product_id, units_sold in cursor.fetchall()
    }

    inventory_rng = random.Random(seed + 47)
    inventory_rows = []
    movement_rows = []
    movement_id = 1
    current_timestamp = datetime(2025, 12, 31, 23, 59, 59)

    for store_id in store_ids:
        for product_id in product_ids:
            units_sold = sold_by_stock_key.get((store_id, product_id), 0)
            ending_stock = inventory_rng.randint(5, 60)
            reorder_level = inventory_rng.randint(15, 35)
            opening_stock = units_sold + ending_stock
            inventory_rows.append((
                store_id, product_id, ending_stock,
                reorder_level, current_timestamp
            ))
            movement_rows.append((
                movement_id, store_id, product_id, "OPENING",
                opening_stock, None, "Synthetic opening balance",
                datetime(2023, 12, 31, 23, 59, 59)
            ))
            movement_id += 1

    cursor.execute(
        """SELECT oi.order_item_id, o.store_id, oi.product_id, oi.quantity, o.order_date
           FROM orders o
           JOIN order_items oi ON oi.order_id = o.order_id
           WHERE o.status <> 'Cancelled'
           ORDER BY oi.order_item_id"""
    )
    for item_id, store_id, product_id, quantity, order_date in cursor.fetchall():
        movement_rows.append((
            movement_id, store_id, product_id, "SALE",
            -int(quantity), item_id, f"Sale from order item {item_id}",
            datetime.combine(order_date, datetime.min.time()) + timedelta(hours=12)
        ))
        movement_id += 1

    insert_many(
        cursor,
        """INSERT INTO inventory
           (store_id, product_id, quantity_on_hand, reorder_level, last_updated)
           VALUES (%s, %s, %s, %s, %s)
           ON DUPLICATE KEY UPDATE
             quantity_on_hand = VALUES(quantity_on_hand),
             reorder_level = VALUES(reorder_level),
             last_updated = VALUES(last_updated)""",
        inventory_rows
    )
    insert_many(
        cursor,
        """INSERT IGNORE INTO inventory_movements
           (movement_id, store_id, product_id, movement_type, quantity_change,
            order_item_id, reference_note, movement_date)
           VALUES (%s, %s, %s, %s, %s, %s, %s, %s)""",
        movement_rows
    )

    connection.commit()

    counts = {}
    for table in [
        "customers", "products", "orders", "order_items", "stores",
        "suppliers", "product_suppliers", "inventory",
        "inventory_movements", "payments", "sales_returns",
        "sales_return_items"
    ]:
        cursor.execute(f"SELECT COUNT(*) FROM {table}")
        counts[table] = cursor.fetchone()[0]

    cursor.close()
    return counts


def main() -> None:
    config = {
        "host": os.getenv("MYSQL_HOST", "127.0.0.1"),
        "port": int(os.getenv("MYSQL_PORT", "3306")),
        "user": os.getenv("MYSQL_USER", "root"),
        "password": os.getenv("MYSQL_PASSWORD", ""),
        "database": os.getenv("MYSQL_DATABASE", "retail_sales"),
    }
    connection = mysql.connector.connect(**config)
    try:
        counts = generate_dataset(connection)
        print("RetailIQ synthetic dataset generation completed.")
        for table, count in counts.items():
            print(f"{table:24s} {count:>8,}")
    finally:
        connection.close()


if __name__ == "__main__":
    main()
