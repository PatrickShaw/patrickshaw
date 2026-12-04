#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = ["beautifulsoup4==4.13.4", "pypdf==5.6.0"]
# ///
"""Fetch web pages (or saved files) and print only the parts an agent needs.

Agents kept writing a fresh 15-40 line urllib/HTMLParser scraper for every page,
which costs output tokens and then sits in context forever. This replaces those.
"""

import argparse
import concurrent.futures
import io
import json
import re
import sys
import textwrap
import urllib.error
import urllib.parse
import urllib.request
from dataclasses import dataclass
from pathlib import Path

from bs4 import BeautifulSoup
from pypdf import PdfReader

# Plenty of shops (Shopify especially) 403 the default Python user agent
USER_AGENT = (
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/131.0 Safari/537.36"
)
DEFAULT_TIMEOUT_SECONDS = 25
DEFAULT_MAX_CHARS = 4000
DEFAULT_CONTEXT_CHARS = 300
DEFAULT_MAX_MATCHES = 8
MAX_WORKERS = 8
NOISE_TAGS = ["script", "style", "noscript", "svg", "nav", "footer", "header", "form", "iframe"]
SHOPIFY_CENTS_PER_UNIT = 100


@dataclass(frozen=True)
class Page:
    source: str
    status: int
    content_type: str
    body: bytes


def fetch(source: str, timeout: int) -> Page:
    path = Path(source).expanduser()
    if path.exists():
        content_type = "application/pdf" if path.suffix.lower() == ".pdf" else "text/html"
        return Page(source, 0, content_type, path.read_bytes())
    request = urllib.request.Request(
        source, headers={"User-Agent": USER_AGENT, "Accept-Language": "en-AU,en;q=0.9"}
    )
    with urllib.request.urlopen(request, timeout=timeout) as response:
        return Page(source, response.status, response.headers.get("Content-Type", ""), response.read())


def decode(page: Page) -> str:
    charset = re.search(r"charset=([\w-]+)", page.content_type)
    return page.body.decode(charset.group(1) if charset else "utf-8", errors="replace")


def is_pdf(page: Page) -> bool:
    return "pdf" in page.content_type or page.body[:5] == b"%PDF-"


def pdf_text(page: Page, pages: str | None) -> str:
    reader = PdfReader(io.BytesIO(page.body))
    wanted = parse_page_range(pages, len(reader.pages))
    return "\n".join(f"[page {n + 1}]\n{reader.pages[n].extract_text() or ''}" for n in wanted)


def parse_page_range(spec: str | None, total: int) -> list[int]:
    if not spec:
        return list(range(total))
    numbers: list[int] = []
    for part in spec.split(","):
        start, _, end = part.partition("-")
        numbers.extend(range(int(start) - 1, int(end or start)))
    return [n for n in numbers if 0 <= n < total]


def readable_text(soup: BeautifulSoup, selector: str | None) -> str:
    roots = soup.select(selector) if selector else [soup.find("main") or soup.body or soup]
    if selector and not roots:
        raise LookupError(f"selector matched nothing: {selector}")
    chunks = []
    for root in roots:
        for tag in root.find_all(NOISE_TAGS):
            tag.decompose()
        chunks.append(root.get_text("\n", strip=True))
    return re.sub(r"\n{2,}", "\n", "\n".join(chunks))


def grep(text: str, patterns: list[str], context: int, max_matches: int) -> str:
    hits = []
    for pattern in patterns:
        for match in list(re.finditer(pattern, text, re.IGNORECASE))[:max_matches]:
            start, end = max(0, match.start() - context), match.end() + context
            hits.append(f"[{pattern}] ...{text[start:end]}...".replace("\n", " "))
        if not any(h.startswith(f"[{pattern}]") for h in hits):
            hits.append(f"[{pattern}] no match")
    return "\n".join(hits)


def links(soup: BeautifulSoup, base: str, pattern: str | None) -> str:
    seen: dict[str, str] = {}
    for a in soup.find_all("a", href=True):
        url = urllib.parse.urljoin(base, a["href"])
        label = a.get_text(" ", strip=True)[:80]
        if (not pattern or re.search(pattern, url + " " + label, re.IGNORECASE)) and url not in seen:
            seen[url] = label
    return "\n".join(f"{label} -> {url}" for url, label in seen.items())


def images(soup: BeautifulSoup, base: str) -> str:
    sources = [img.get("data-src") or img.get("src") for img in soup.find_all("img")]
    return "\n".join(dict.fromkeys(urllib.parse.urljoin(base, s) for s in sources if s))


def meta(soup: BeautifulSoup) -> str:
    fields = {"title": soup.title.get_text(strip=True) if soup.title else ""}
    for tag in soup.find_all("meta"):
        key = tag.get("property") or tag.get("name")
        if key and (key.startswith(("og:", "product:", "twitter:")) or key == "description"):
            fields[key] = tag.get("content", "")
    return "\n".join(f"{k}: {v}" for k, v in fields.items() if v)


def walk_jsonld(node, wanted: str | None):
    if isinstance(node, list):
        for item in node:
            yield from walk_jsonld(item, wanted)
    elif isinstance(node, dict):
        types = node.get("@type")
        types = types if isinstance(types, list) else [types]
        if wanted is None or wanted in types:
            yield node
            if wanted is None:
                return
        for value in node.values():
            yield from walk_jsonld(value, wanted)


def jsonld(soup: BeautifulSoup, wanted: str | None) -> str:
    found = []
    for script in soup.find_all("script", type="application/ld+json"):
        try:
            found.extend(walk_jsonld(json.loads(script.string or ""), wanted))
        except json.JSONDecodeError as error:
            found.append({"error": f"invalid JSON-LD: {error}"})
    # One compact object per line - pretty-printing roughly doubles the tokens
    return "\n".join(json.dumps(item, ensure_ascii=False, separators=(",", ":")) for item in found)


def shopify(source: str, timeout: int) -> str:
    """Shopify serves every product as JSON at <product url>.js, prices in cents."""
    parsed = urllib.parse.urlsplit(source)
    product = json.loads(fetch(f"{parsed.scheme}://{parsed.netloc}{parsed.path.rstrip('/')}.js", timeout).body)
    lines = [f"{product['title']} | vendor: {product.get('vendor')} | available: {product.get('available')}"]
    for v in product["variants"]:
        price = v["price"] / SHOPIFY_CENTS_PER_UNIT
        compare = v.get("compare_at_price")
        was = f" (was {compare / SHOPIFY_CENTS_PER_UNIT:.2f})" if compare else ""
        lines.append(
            f"- {v['title']}: {price:.2f}{was} | sku {v.get('sku')} | barcode {v.get('barcode')}"
            f" | available {v.get('available')}"
        )
    return "\n".join(lines)


def truncate(text: str, max_chars: int) -> str:
    if max_chars <= 0 or len(text) <= max_chars:
        return text
    return f"{text[:max_chars]}\n[... truncated {len(text) - max_chars} chars, raise --max-chars or use --grep]"


def extract(source: str, args: argparse.Namespace) -> str:
    if args.shopify:
        return shopify(source, args.timeout)
    page = fetch(source, args.timeout)
    if args.save:
        Path(args.save).expanduser().write_bytes(page.body)
    if is_pdf(page):
        text = pdf_text(page, args.pages)
        return grep(text, args.grep, args.context, args.max_matches) if args.grep else truncate(text, args.max_chars)
    soup = BeautifulSoup(decode(page), "html.parser")
    # Order matters: readable_text strips scripts and nav, so structured modes go first
    sections: list[tuple[str, str]] = []
    if args.meta:
        sections.append(("meta", meta(soup)))
    if args.jsonld is not None:
        sections.append(("jsonld", jsonld(soup, args.jsonld or None)))
    if args.links is not None:
        sections.append(("links", links(soup, source, args.links or None)))
    if args.images:
        sections.append(("images", images(soup, source)))
    if args.grep:
        sections.append(("grep", grep(readable_text(soup, args.select), args.grep, args.context, args.max_matches)))
    if not sections or args.text:
        sections.append(("text", readable_text(soup, args.select)))
    rendered = [f"-- {name}\n{body or '(none found)'}" if len(sections) > 1 else body or "(none found)"
                for name, body in sections]
    return truncate("\n".join(rendered), args.max_chars)


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Print the useful parts of web pages, PDFs or saved HTML files.",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=textwrap.dedent(
            """\
            Default output is readable text. Combine modes freely, e.g.
              web_extract.py URL --grep 'price' --grep 'in stock'
              web_extract.py URL1 URL2 --jsonld Product
              web_extract.py URL --links '/products/'
              web_extract.py URL --shopify
              web_extract.py doc.pdf --pages 1-3 --grep 'torque'
            """
        ),
    )
    parser.add_argument("sources", nargs="+", help="URLs or local file paths (fetched concurrently)")
    parser.add_argument("--text", action="store_true", help="include readable text alongside other modes")
    parser.add_argument("--select", help="CSS selector to limit text/grep to, e.g. '.product-info'")
    parser.add_argument("--grep", action="append", metavar="REGEX", help="excerpts around matches (repeatable)")
    parser.add_argument("--context", type=int, default=DEFAULT_CONTEXT_CHARS, help="chars either side of a match")
    parser.add_argument("--max-matches", type=int, default=DEFAULT_MAX_MATCHES, help="per --grep pattern")
    parser.add_argument("--links", nargs="?", const="", metavar="REGEX", help="list links, optionally filtered")
    parser.add_argument("--images", action="store_true", help="list image URLs")
    parser.add_argument("--meta", action="store_true", help="title, description and og:/product: meta tags")
    parser.add_argument("--jsonld", nargs="?", const="", metavar="TYPE", help="JSON-LD objects, e.g. Product")
    parser.add_argument("--shopify", action="store_true", help="product title, variants and prices via <url>.js")
    parser.add_argument("--pages", help="PDF pages, e.g. '1-3,7'")
    parser.add_argument("--save", help="also save the raw body here (single source only) to re-parse later")
    parser.add_argument("--max-chars", type=int, default=DEFAULT_MAX_CHARS, help="per source, 0 for no limit")
    parser.add_argument("--timeout", type=int, default=DEFAULT_TIMEOUT_SECONDS)
    args = parser.parse_args(argv)
    if args.save and len(args.sources) > 1:
        parser.error("--save only works with a single source")
    return args


def main(argv: list[str]) -> int:
    args = parse_args(argv)
    failed = False
    with concurrent.futures.ThreadPoolExecutor(max_workers=MAX_WORKERS) as pool:
        futures = {source: pool.submit(extract, source, args) for source in args.sources}
        for source, future in futures.items():
            print(f"== {source}")
            try:
                print(future.result())
            except (urllib.error.URLError, LookupError, KeyError, ValueError, OSError) as error:
                failed = True
                print(f"ERROR: {type(error).__name__}: {error}")
            print()
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
