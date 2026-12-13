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
- **Fonts** (`allFonts`: a list of `FontInfo` id/name/builder, `buildFontById`):
  `buildDialogFont()` "Dialog" (Latin, Latin-1, hiragana, katakana, the model
  the others come from); `buildSmallFont()` "Small" (4x7 label print, no
  kana); `buildArcadeFont()` "Arcade" (8x8, two dot strokes, bold kana);
  `buildTerminalFont()` "Terminal" (8x16 cells, box drawing, shades, full
  width kana); `buildBlackletterFont()` "Blackletter" (gothic); 
  `buildHandwritingFont()` "Handwriting" (slanted, joined, uneven baseline,
  kana); `buildComicFont()` "Comic" (bold, irregular, small capitals for
  lower case, katakana); `buildRunesFont()` "Runes" (a made-up alphabet: the
  table is `runeStrokes`; `runesEncode`/`runesDecode` write and read it).
  Character sets: `charsets.dart`. Each font is its own folder under lib/src.

`TtfFile` (ttf_reader.dart) reads files back for tests. Outside check:
`python3 tool/verify_ttf.py file.ttf` (fontTools, Pillow). Flutter's own text
engine check and the review sheet: `tool/flutter_check` (`flutter test` there).
`dart run tool/export_dialog.dart <folder>` writes Dialog.ttf/.png/.fnt/.json;
`dart run tool/export_fonts.dart <folder>` writes every font's files and
`dart run tool/fonts_sheet.dart <out.png>` the review sheet of all of them
(`tool/preview.dart <id> <out.png> [text]` is a quick look at one).
`python3 tool/verify_ttf.py <ttf> [all|latin1|ascii]` takes the set the font
must have; `tool/flutter_check/test/fonts_flutter_test.dart` draws every
font's TTF in Flutter and compares it dot for dot.
