---
name: web-extract
description: Read public web pages, PDFs and saved HTML from the shell with one reusable script instead of writing throwaway urllib/HTMLParser/BeautifulSoup scrapers. Load before fetching a page to read text, grep for terms, list links or images, pull JSON-LD Product/Review data, Shopify variant prices, or PDF text.
---

# Web extract

`scripts/web_extract.py` fetches one or more URLs (or local files) concurrently with a browser-like User-Agent and prints only what you asked for. It runs with `uv run --script`, so there's nothing to install.

**Use it instead of writing an inline scraper.** Every inline scraper costs output tokens to write and then sits in the context for the rest of the session. If the script can't do something you keep needing, add it to the script rather than working around it.

```sh
X=~/.agents/skills/web-extract/scripts/web_extract.py

$X URL                                  # readable text, capped at 4000 chars
$X URL --grep 'price' --grep 'in stock' # excerpts around matches only
$X URL1 URL2 URL3 --jsonld Product      # JSON-LD objects of one @type, one per line
$X URL --shopify                        # Shopify title, variants, prices, SKUs, stock
$X URL --links '/products/'             # deduped absolute links, regex filtered
$X URL --meta --images                  # title, og:/product: tags, image URLs
$X URL --select '.product-info'         # text from a CSS selector only
$X doc.pdf --pages 1-3 --grep 'torque'  # PDF text (URL or local path)
$X URL --save tmp_rovo_page.html        # keep the raw body; re-run modes on the file
```

Modes combine. Output is plain text with a `== source` header per page. Failures print `ERROR:` for that source and the exit code is 1.

## When should I use something else?

- **Logged-in pages, JavaScript-rendered content or bot walls**: use the browser (Camoufox) instead. Don't try to get past a block from here.
- **Library or API documentation**: Grounded MCP first.
- **Machine-readable APIs that already return JSON**: `curl -s URL | jq` is fine.

## How do I keep the output small?

- Start with `--grep`, `--jsonld` or `--shopify` rather than full text when you know what you're after.
- `--max-chars` is per source (default 4000, `0` for none). Raise it deliberately rather than by default.
- Fetch a page once with `--save`, then run other modes against the saved file instead of refetching.
