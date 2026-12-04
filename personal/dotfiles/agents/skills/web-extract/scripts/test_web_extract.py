"""Offline tests: uv run --with beautifulsoup4 --with pypdf python -m unittest -v test_web_extract.py"""

import importlib.util
import unittest
from pathlib import Path

from bs4 import BeautifulSoup

SPEC = importlib.util.spec_from_file_location("web_extract", Path(__file__).with_name("web_extract.py"))
web_extract = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(web_extract)

HTML = """
<html><head><title>Rail</title><meta property="og:type" content="product">
<script type="application/ld+json">
{"@type":"Product","name":"Rail","review":[{"@type":"Review","reviewBody":"smooth"}]}
</script></head>
<body><nav>Menu</nav><main><h1>Rail</h1><p>Price $53 in stock</p>
<a href="/products/a">A</a><a href="/products/a">A again</a><a href="/about">About</a>
<img data-src="/a.jpg"></main></body></html>
"""


def soup():
    return BeautifulSoup(HTML, "html.parser")


class WebExtractTest(unittest.TestCase):
    def test_page_range(self):
        self.assertEqual(web_extract.parse_page_range("1-2,5", 4), [0, 1])
        self.assertEqual(web_extract.parse_page_range(None, 2), [0, 1])

    def test_readable_text_drops_navigation(self):
        text = web_extract.readable_text(soup(), None)
        self.assertIn("Price $53", text)
        self.assertNotIn("Menu", text)

    def test_missing_selector_is_an_error(self):
        with self.assertRaises(LookupError):
            web_extract.readable_text(soup(), ".nope")

    def test_grep_reports_misses(self):
        out = web_extract.grep("Price $53 in stock", [r"\$\d+", "sold out"], 5, 3)
        self.assertIn("[\\$\\d+] ...rice $53 in s...", out)
        self.assertIn("[sold out] no match", out)

    def test_jsonld_finds_nested_type(self):
        self.assertIn('"reviewBody":"smooth"', web_extract.jsonld(soup(), "Review"))
        self.assertIn('"name":"Rail"', web_extract.jsonld(soup(), None))

    def test_links_are_absolute_deduped_and_filtered(self):
        out = web_extract.links(soup(), "https://shop.test/x", "/products/")
        self.assertEqual(out, "A -> https://shop.test/products/a")

    def test_images_and_meta(self):
        self.assertEqual(web_extract.images(soup(), "https://shop.test/"), "https://shop.test/a.jpg")
        self.assertIn("og:type: product", web_extract.meta(soup()))


if __name__ == "__main__":
    unittest.main()
