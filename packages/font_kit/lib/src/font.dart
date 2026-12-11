import 'glyph.dart';

/// A pixel font: glyph bitmaps, metrics and a kerning table.
///
/// Rows of the cell are numbered from the top; the baseline sits between row
/// [ascent] - 1 and row [ascent]. Everything is in whole font pixels.
class PixelFont {
  PixelFont({
    required this.name,
    required this.cellHeight,
    required this.ascent,
    required this.glyphs,
    required this.fallback,
    this.lineGap = 0,
    this.xHeight = 0,
    this.capHeight = 0,
    Map<int, int>? kerning,
    this.description = '',
  }) : kerning = kerning ?? {};

  /// Asset Locker kind of the font's JSON.
  static const kind = 'font';

  final String name;
  final String description;

  /// Height of the cell: ascent + descent.
  final int cellHeight;

  /// Rows above the baseline.
  final int ascent;

  /// Extra rows between lines (added to [cellHeight] for the line height).
  final int lineGap;
  final int xHeight, capHeight;
  final Map<int, Glyph> glyphs;

  /// Drawn for characters the font does not have (also the TTF's .notdef).
  final Glyph fallback;

  /// Pair adjustments in pixels (negative = closer), see [pairKey].
  final Map<int, int> kerning;

  int get descent => cellHeight - ascent;
  int get lineHeight => cellHeight + lineGap;

  static int pairKey(int a, int b) => (a << 21) | b;

  bool has(int codePoint) => glyphs.containsKey(codePoint);
  Glyph glyphFor(int codePoint) => glyphs[codePoint] ?? fallback;
  int kern(int a, int b) => kerning[pairKey(a, b)] ?? 0;

  /// Every character the font draws, in order.
  List<int> get codePoints => glyphs.keys.toList()..sort();

  /// Sets pairs from text like `{'AV': -1}` (two characters each).
  void addKerning(Map<String, int> pairs) {
    pairs.forEach((k, v) {
      final r = k.runes.toList();
      if (r.length != 2) throw ArgumentError('Kerning pair "$k" needs 2 chars');
      kerning[pairKey(r[0], r[1])] = v;
    });
  }

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'version': 1,
    'name': name,
    'description': description,
    'cellHeight': cellHeight,
    'ascent': ascent,
    'lineGap': lineGap,
    'xHeight': xHeight,
    'capHeight': capHeight,
    'fallback': fallback.toJson(),
    'glyphs': {
      for (final cp in codePoints)
        String.fromCharCode(cp): glyphs[cp]!.toJson(),
    },
    'kerning': [
      for (final e
          in (kerning.entries.toList()..sort((a, b) => a.key.compareTo(b.key))))
        [
          String.fromCharCode(e.key >> 21),
          String.fromCharCode(e.key & 0x1FFFFF),
          e.value,
        ],
    ],
  };

  factory PixelFont.fromJson(Object? json) {
    final j = json as Map<String, dynamic>;
    final gj = j['glyphs'] as Map<String, dynamic>;
    final font = PixelFont(
      name: j['name'] as String,
      description: j['description'] as String? ?? '',
      cellHeight: (j['cellHeight'] as num).toInt(),
      ascent: (j['ascent'] as num).toInt(),
      lineGap: (j['lineGap'] as num?)?.toInt() ?? 0,
      xHeight: (j['xHeight'] as num?)?.toInt() ?? 0,
      capHeight: (j['capHeight'] as num?)?.toInt() ?? 0,
      fallback: Glyph.fromJson(j['fallback'] as Map<String, dynamic>),
      glyphs: {
        for (final e in gj.entries)
          e.key.runes.first: Glyph.fromJson(e.value as Map<String, dynamic>),
      },
    );
    for (final k in (j['kerning'] as List? ?? const [])) {
      final l = k as List;
      font.kerning[pairKey(
        (l[0] as String).runes.first,
        (l[1] as String).runes.first,
      )] = (l[2] as num)
          .toInt();
    }
    return font;
  }
}
