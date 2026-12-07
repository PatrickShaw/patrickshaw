---
name: visual-inspection
description: Inspect screenshots, photos, diagrams, scans, PDFs and video frames with overview, crops, OCR and verification. Load before making visual claims or checking UI appearance.
---

# Visual inspection

Get enough visual evidence to answer the question. A thumbnail, OCR result or tool output is only evidence and can be wrong.

## Choose the smallest useful source

- Existing images and PDFs: use the harness's image/PDF viewer. If PDFs aren't supported, render only the relevant pages with an available PDF renderer. Tesseract takes images, not PDF input.
- Browser: use Camoufox (load `camoufox`), not Chrome DevTools. Use the accessibility snapshot for text and controls, and a screenshot for appearance. A DOM tree doesn't prove what the page looks like. Prefer an element screenshot for specific detail, or native device scale when small text matters.
- macOS desktop: for authorised capture, prefer `screencapture -l` in [macOS window capture](references/macos-window-capture.md). Don't default to asking the user to select a screenshot or bring the window forward. Automated desktop capture needs user authorisation and any applicable workplace approval; a working command or MCP server is not proof of approval.
- Phone: follow the user's phone-access and claim/release rules before interacting. Prefer UI hierarchy for controls and screenshots for visual details.
- Video: inspect bounded timestamped frames with an available tool, such as FFmpeg. Sample more closely around the relevant event; don't claim sampled frames prove what happened between them.

Images and PDFs stay in the conversation context for later requests once opened. Before opening a large image, downscale or crop it to a task-local `tmp_rovo_` copy, for example `magick in.jpg -resize '1600x1600>' tmp_rovo_x.jpg`. For text, extract PDF text with `pdftotext` or `uv run --with pypdf`; render only relevant PDF pages. For many images, consider delegating inspection to a subagent that returns a text verdict.

Prefer a named window or region over the whole desktop. Don't start continuous recording or a camera feed just because capture is available. Avoid unrelated messages, credentials or other private windows. Local capture and OCR do not mean the model is local: images opened in a hosted harness are sent to that service.

When a capture needs redacting (account numbers, unrelated rows), first try to narrow the source so there's less to hide - filter, search, or clip tighter. Then mask what's left, and tell the user exactly what each mask covers and why. Unexplained black blocks look like missing or tampered evidence.

## Inspect, crop, then verify

1. Open an overview. Establish orientation, dimensions and the relevant area.
2. Inspect relevant regions at native resolution. Crop or tile a large image rather than shrinking tiny text into one overview. Keep overlap for context and note crop source coordinates.
3. Use OCR only where text extraction helps. Check important numbers, names and labels against pixels and report anything illegible.
4. For UI checks, pair screenshots with DOM/accessibility evidence where available. Use fresh element IDs, not guessed coordinates. Screenshot pixels can differ from desktop logical points, especially on Retina displays. User-provided desktop screenshots alone do not expose actionable UI elements.
5. If an authorised action changes the UI, capture the same target again and verify the result. A successful input call alone doesn't prove success.
6. Separate what is visible from what is inferred. Cite the file, page, window or frame timestamp. If the detail still isn't clear, ask for a better source instead of inventing it.

Don't use generative upscaling, heavy sharpening or thresholding as proof of missing detail. Preprocessing is a second view; keep the original and compare it.

## Respect capture restrictions

If endpoint security blocks a capture or automation tool, stop using it. Don't rename, re-sign, repackage, downgrade or switch launch methods to get around the block. Don't replace it with another automation tool until the relevant policy permits that use.

User consent, macOS Screen Recording/Accessibility permissions and workplace approval are separate requirements. Ask the user to grant missing OS permissions through the normal UI when intended use is approved; don't change security controls or infer approval from a successful launch. Use an approved capture workflow or ask the user for an image they are permitted to share.

## References to read when needed

- [macOS window capture](references/macos-window-capture.md) - read when capturing a macOS window without focusing it, checking Screen Recording access, resolving Window Server IDs, or relying on the 2026-11-13 tested results for covered/inactive native windows.
- [ImageMagick and Tesseract](references/imagemagick-tesseract.md) - read when using ImageMagick or Tesseract for crop, OCR, language, PSM, TSV confidence, or before/after image-diff work.
