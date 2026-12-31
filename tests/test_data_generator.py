import random
import unittest
from decimal import Decimal

from scripts.generate_data import (
    line_financials,
    make_customer_row,
    make_product_row,
    random_date,
)


class DataGeneratorTests(unittest.TestCase):
    def test_customer_generation_is_reproducible(self):
        first = make_customer_row(7, random.Random(42))
        second = make_customer_row(7, random.Random(42))
        self.assertEqual(first, second)
        self.assertEqual(first[0], 7)
        self.assertIn(first[2], {
            "Kolkata", "Delhi", "Mumbai", "Pune",
            "Bengaluru", "Hyderabad", "Chennai"
        })

    def test_product_generation_is_reproducible(self):
        first = make_product_row(107, random.Random(21))
        second = make_product_row(107, random.Random(21))
        self.assertEqual(first, second)
        self.assertEqual(first[0], 107)
        self.assertGreater(first[3], Decimal("0"))

    def test_line_financials_calculate_discount(self):
        discount, extended_cost = line_financials(
            quantity=3,
            unit_price=Decimal("100.00"),
            unit_cost=Decimal("60.00"),
            discount_rate=Decimal("0.10")
        )
        self.assertEqual(discount, Decimal("30.00"))
        self.assertEqual(extended_cost, Decimal("180.00"))

    def test_line_financials_reject_invalid_quantity(self):
        with self.assertRaises(ValueError):
            line_financials(
                quantity=0,
                unit_price=Decimal("100.00"),
                unit_cost=Decimal("60.00"),
                discount_rate=Decimal("0.10")
            )

    def test_random_date_is_within_inclusive_range(self):
        result = random_date(
            random.Random(9),
            start=__import__("datetime").date(2024, 1, 1),
            end=__import__("datetime").date(2024, 1, 31)
        )
        self.assertGreaterEqual(result.isoformat(), "2024-01-01")
        self.assertLessEqual(result.isoformat(), "2024-01-31")


if __name__ == "__main__":
    unittest.main()
