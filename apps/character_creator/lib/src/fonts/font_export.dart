// Our own pixel fonts (packages/font_kit: Dialog, Small, Arcade,
// Terminal, Blackletter, Handwriting, Comic, Runes) as files a game
// loads: for each a TrueType file and a glyph sheet with BMFont metrics,
// as font_kit writes them, and one list file. The Fonts page and the
// Game pack write these (EXPORTS.md, "Fonts").
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart' show runInBackground;
import 'package:font_kit/font_kit.dart';

/// The fonts' list file.
const fontsListFile = 'fonts.json';

/// The sample line a font is shown with (Runes: the same letters, drawn
/// as its runes).
String fontSample(FontInfo f) => 'The quick brown fox 0123';

/// The files of font [id] (an id of [allFonts]) by name: `<id>.ttf` (a
/// real TrueType font: at a size of N times its cell height every dot is
/// N pixels), `<id>.png` (every glyph, white on clear, for
/// nearest-neighbour drawing), `<id>.fnt` (the sheet's BMFont metrics as
/// text, the layout most engines load) and `<id>.bmfont.json` (the same
/// metrics as JSON). Run in the background: building takes a moment.
Map<String, Uint8List> fontFilesJob(String id) {
  final font = buildFontById(id);
  if (font == null) throw ArgumentError.value(id, 'id', 'not a font');
  final sheet = exportBmFont(font, pageFile: '$id.png');
  return {
    '$id.ttf': exportTtf(font),
    '$id.png': sheet.png,
    '$id.fnt': utf8.encode(sheet.fnt),
    '$id.bmfont.json': utf8.encode(bmFontJsonText(sheet)),
  };
}

/// What the list file says of font [id], from its files.
Map<String, Object?> fontListEntry(String id, Map<String, Uint8List> files) {
  final info = fontInfoById(id)!;
  final bm = (jsonDecode(utf8.decode(files['$id.bmfont.json']!)) as Map)
      .cast<String, Object?>();
  final common = (bm['common']! as Map).cast<String, Object?>();
  return {
    'id': id,
    'name': info.name,
    'family': (bm['info']! as Map)['face'],
    'kana': info.hasKana,
    'cellHeight': (bm['info']! as Map)['size'],
    'lineHeight': common['lineHeight'],
    'base': common['base'],
    'glyphs': (bm['chars']! as List).length,
    'ttf': {'file': '$id.ttf', 'bytes': files['$id.ttf']!.length},
    'sheet': {
      'file': '$id.png',
      'bytes': files['$id.png']!.length,
      'width': common['scaleW'],
      'height': common['scaleH'],
    },
    'fnt': {'file': '$id.fnt', 'bytes': files['$id.fnt']!.length},
    'bmfontJson': {
      'file': '$id.bmfont.json',
      'bytes': files['$id.bmfont.json']!.length,
    },
  };
}

/// The list file of [entries] ([fontListEntry] each).
Uint8List fontsListBytes(List<Map<String, Object?>> entries) => utf8.encode(
  const JsonEncoder.withIndent(' ').convert({
    'kind': 'fonts',
    'version': 1,
    'filter': 'nearest',
    'fonts': entries,
  }),
);

/// Every file of the fonts [ids] (null: all eight) by name, with the
/// list file. Run in the background.
Map<String, Uint8List> fontSetJob(List<String>? ids) {
  final out = <String, Uint8List>{};
  final entries = <Map<String, Object?>>[];
  for (final id in ids ?? [for (final f in allFonts) f.id]) {
    final files = fontFilesJob(id);
    out.addAll(files);
    entries.add(fontListEntry(id, files));
  }
  out[fontsListFile] = fontsListBytes(entries);
  return out;
}

Future<Map<String, Uint8List>> fontSetInBackground(List<String>? ids) =>
    runInBackground(fontSetJob, ids);

/// A picture of [text] in font [id], [scale] dots a font dot, in
/// [color] on a clear ground, as a PNG. Run in the background.
Uint8List fontSampleJob((String id, String text, int scale, int color) job) {
  final (id, text, scale, color) = job;
  final font = buildFontById(id)!;
  final style = PixelTextStyle(scale: scale, color: color);
  final lay = font.layout(text, style: style);
  final size = font.measure(text, style: style);
  final buf = PixelBuffer(size.width + 2 * scale, size.height + 2 * scale);
  font.drawLayout(buf, lay, scale, scale);
  return buf.toPng();
}
