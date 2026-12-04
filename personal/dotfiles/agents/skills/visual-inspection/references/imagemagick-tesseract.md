# ImageMagick and Tesseract

Check `command -v magick`, `command -v tesseract`, and `tesseract --list-langs` before assuming availability. Keep temporary files inside the allowed workspace, prefix them with `tmp_rovo_`, and remove only files created for the current task. Don't overwrite the source image.

Example crop and OCR commands (set the input and region from the actual image):

```sh
INPUT="path/to/image.png"
CROP_GEOMETRY="800x600+120+240"
CROP="tmp_rovo_visual_crop.png"
OCR_LANGUAGE="eng"
OCR_SINGLE_BLOCK=6

magick identify "$INPUT"
magick "$INPUT" -crop "$CROP_GEOMETRY" +repage "$CROP"
tesseract "$CROP" stdout -l "$OCR_LANGUAGE" --psm "$OCR_SINGLE_BLOCK"
```

Choose the segmentation mode to match the source: `3` for a page, `6` for one text block, `7` for a single line, or `11` for scattered UI text. These are Tesseract's mode IDs, not accuracy settings. Use `tsv` output when word boxes and confidence scores help locate uncertain text; confidence isn't a guarantee.

Use `chi_tra` for Traditional Chinese or `chi_sim` for Simplified Chinese only if listed by `--list-langs`; combine with `eng` for mixed text. OCR recognises written characters, not Cantonese pronunciation. Don't silently substitute English-only recognition for Chinese text.

For before/after checks, use the same viewport, scale, crop and application state. Pixel differences can come from animation or font rendering, so inspect a difference image rather than treating every changed pixel as a defect.

## References

- [ImageMagick command-line processing](https://imagemagick.org/command-line-processing/)
- [Tesseract command-line usage](https://tesseract-ocr.github.io/tessdoc/Command-Line-Usage.html)
