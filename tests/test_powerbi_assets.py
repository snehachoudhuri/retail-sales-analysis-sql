"""Sanity checks for the Power BI source assets shipped with RetailIQ."""
import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
POWERBI = ROOT / "powerbi"

class PowerBIAssetTests(unittest.TestCase):
    def test_theme_is_valid_json_and_has_palette(self):
        theme = json.loads((POWERBI / "theme.json").read_text(encoding="utf-8"))
        self.assertEqual(theme["name"], "RetailIQ | Midnight Teal")
        self.assertGreaterEqual(len(theme["dataColors"]), 6)

    def test_queries_exist_and_use_shared_connection(self):
        queries = sorted((POWERBI / "queries").glob("*.m"))
        self.assertGreaterEqual(len(queries), 14)
        for query in queries:
            content = query.read_text(encoding="utf-8")
            self.assertIn("let", content, query.name)
            self.assertIn("in", content, query.name)
            if query.name != "RetailIQ_Source.m":
                self.assertIn("RetailIQ_Source", content, query.name)

    def test_measures_cover_core_metrics(self):
        dax = (POWERBI / "measures" / "Measures.dax").read_text(encoding="utf-8")
        for item in ("Net Revenue =", "Gross Profit =", "Gross Margin % =",
                     "Average Order Value =", "Revenue MoM % =", "Return Rate % =",
                     "Payment Success Rate % =", "Low Stock Store-Product Pairs =",
                     "Champion Customers ="):
            self.assertIn(item, dax)

    def test_dashboard_has_four_pages(self):
        spec = (POWERBI / "DASHBOARD_SPEC.md").read_text(encoding="utf-8")
        for item in ("Executive Overview", "Product & Store Performance",
                     "Customer Intelligence", "Returns & Inventory"):
            self.assertIn(item, spec)

if __name__ == "__main__":
    unittest.main()
