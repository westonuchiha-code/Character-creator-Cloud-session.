# font_kit

Our own pixel fonts, usable in game textures, Flutter apps and other programs.

- **Format** (`PixelFont`, `Glyph`): cell height, ascent, line gap, per-glyph
  bitmap + advance + left bearing + top row, kerning pairs, fallback glyph.
  Glyphs are written in code as rows of `#` and `.`. JSON kind `font`
  (`AssetType.font` in the Asset Locker).
- **Text** (`PixelFontText` on `PixelFont`): `measure`, `layout`, `draw` with word
  wrap (and Japanese line-break rules), left/centre/right, letter and line
  spacing, integer scale, colour, 1-dot outline, drop shadow; draws into a
  `PixelBuffer` (ARGB) or a pixel_kit `Sprite` (`PixelBuffer.ofSprite`).
- **Exports**: `exportTtf` (real TrueType: glyf outlines merged from the dots,
  cmap format 4, kern, OS/2, name, post), `exportBmFont` (PNG glyph sheet +
  BMFont-style JSON and .fnt), `PixelFont.toJson`.
- **Fonts**: `buildDialogFont()` - "Dialog": Latin, Latin-1, hiragana, katakana.

`TtfFile` (ttf_reader.dart) reads files back for tests. Outside check:
`python3 tool/verify_ttf.py file.ttf` (fontTools, Pillow). Flutter's own text
engine check and the review sheet: `tool/flutter_check` (`flutter test` there).
`dart run tool/export_dialog.dart <folder>` writes Dialog.ttf/.png/.fnt/.json.
