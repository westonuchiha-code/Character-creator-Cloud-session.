import '../glyph.dart';

/// Letters and signs beyond ASCII that are drawn by hand.
const latinExtra = <String, String>{
  'Æ': '3:..#####/.#.#.../#..#.../#..###./#####../#..#.../#..#.../#..####',
  'æ': '5:.##.##./...#..#/.######/#..#.../#..#..#/.##.##.',
  'Ð': '3:.####./.#...#/.#...#/####.#/.#...#/.#...#/.#...#/.####.',
  'ð': '3:..##./...#./.###./#...#/#...#/#...#/#...#/.###.',
  'Þ': '3:#..../####./#...#/#...#/####./#..../#..../#....',
  'þ': '3:#..../#..../#.##./##..#/#...#/#...#/##..#/#.##./#..../#....',
  'Ø': '3:.###./#..##/#.#.#/#.#.#/#.#.#/##..#/#...#/.###.',
  'ø': '5:.####/#..##/#.#.#/##..#/#...#/####.',
  'ß': '3:.###./#...#/#...#/#..#./#.##./#...#/#...#/#.##.',
  '÷': '5:..#../...../#####/...../..#..',
  '×': '5:#...#/.#.#./..#../.#.#./#...#',
  '¿': '3:..#../...../..#../.#.../#..../#...#/#...#/.###.',
  '¡': '3:#/./#/#/#/#/#/#',
  '¢': '4:..#../.###./#.#.#/#.#../#.#.#/.###./..#..',
  '£': '3:..##./.#..#/.#.../####./.#.../.#.../.#.../#####',
  '¥': '3:#...#/.#.#./..#../.###./..#../.###./..#../..#..',
  '€': '3:.###./#...#/####./#..../####./#..../#...#/.###.',
  '©': '4:.#####./#.....#/#.###.#/#.#...#/#.###.#/#.....#/.#####.',
  '®': '4:.#####./#.....#/#.##..#/#.#.#.#/#.##..#/#.#.#.#/.#####.',
  '°': '3:.#./#.#/.#.',
  '±': '4:..#../..#../#####/..#../..#../...../#####',
  'µ': '5:#...#/#...#/#...#/#...#/#..##/#.##./#..../#....',
  'ª': '3:.##/..#/.##/#.#/.##/.../###',
  'º': '3:.#./#.#/#.#/#.#/.#./.../###',
  '²': '3:##./..#/.#./#../###',
  '³': '3:##./..#/.#./..#/##.',
  '¹': '3:.#./##./.#./.#./###',
  '«': '5:..#.#/.#.#./#.#../.#.#./..#.#',
  '»': '5:#.#../.#.#./..#.#/.#.#./#.#..',
  '§': '2:.###./#..../.#.../.###./#...#/.###./...#./....#/.###.',
  '¶': '3:.####/#.#.#/#.#.#/.##.#/..#.#/..#.#/..#.#/..#.#',
  '·': '8:#',
  '¨': '3:#.#',
  '´': '3:.#/#.',
  '¸': '11:.#./##.',
  '¯': '2:###',
  '¦': '3:#/#/#/#/#/./#/#/#/#',
  '¬': '7:#####/....#',
  '¤': '5:#...#/.###./.#.#./.###./#...#',
  '•': '6:.#./###/.#.',
  '—': '8:#######',
  '–': '8:#####',
  '‘': '3:.#/#./#.',
  '’': '3:.#/.#/#.',
  '‚': '10:.#/.#/#.',
  '“': '3:.#..#/#..#./#..#.',
  '”': '3:.#..#/.#..#/#..#.',
  '„': '10:.#..#/.#..#/#..#.',
  '‹': '6:.#/#./.#',
  '›': '6:#./.#/#.',
  '…': '10:#.#.#',
};

class _Accent {
  const _Accent(this.rows, this.anchor, {this.below = false});
  final List<String> rows;
  final int anchor;
  final bool below;
}

const _accents = <String, _Accent>{
  'grave': _Accent(['#..', '.#.'], 1),
  'acute': _Accent(['..#', '.#.'], 1),
  'circ': _Accent(['.#.', '#.#'], 1),
  'diaer': _Accent(['#.#'], 1),
  'tilde': _Accent(['.##.#', '#.##.'], 2),
  'ring': _Accent(['.#.', '#.#', '.#.'], 1),
  'ringcap': _Accent(['###', '#.#'], 1),
  'cedil': _Accent(['.#.', '##.'], 1, below: true),
};

/// Accent name, then "base+result" pairs.
const _compose = <String, String>{
  'grave': 'AÀ EÈ IÌ OÒ UÙ aà eè iì oò uù',
  'acute': 'AÁ EÉ IÍ OÓ UÚ YÝ aá eé ií oó uú yý',
  'circ': 'AÂ EÊ IÎ OÔ UÛ aâ eê iî oô uû',
  'diaer': 'AÄ EË IÏ OÖ UÜ aä eë iï oö uü yÿ',
  'tilde': 'AÃ NÑ OÕ aã nñ oõ',
  'ringcap': 'AÅ',
  'ring': 'aå',
  'cedil': 'CÇ cç',
};

/// Accented capitals and small letters, built from the base letter and a
/// mark drawn once: small letters carry the mark in rows 1-3 (a free row
/// between), capitals in rows 0-1 (the capital ring is 2 rows with a free row).
void addComposedLatin(Map<int, Glyph> glyphs) {
  _compose.forEach((name, pairs) {
    final acc = _accents[name]!;
    for (final p in pairs.split(' ')) {
      final r = p.runes.toList();
      var base = glyphs[r[0]]!;
      if (r[0] == 0x69) base = glyphs[0x131]!; // dotless i
      glyphs[r[1]] = _put(base, acc, upper: r[0] < 0x61);
    }
  });
}

Glyph _put(Glyph base, _Accent a, {required bool upper}) {
  final ah = a.rows.length;
  final aw = a.rows.first.length;
  final int accTop;
  if (a.below) {
    accTop = 11;
  } else if (upper) {
    accTop = (ah == 3 ? 2 : 1) - ah + 1;
  } else {
    accTop = 3 - ah + 1;
  }
  final bx = (base.width - 1) ~/ 2;
  final ax = bx - a.anchor;
  final minX = ax < 0 ? ax : 0;
  final maxX = ax + aw > base.width ? ax + aw : base.width;
  final top = accTop < base.top ? accTop : base.top;
  final bottom = a.below ? accTop + ah : base.top + base.height;
  final w = maxX - minX, h = bottom - top;
  final grid = List.generate(h, (_) => List<bool>.filled(w, false));
  for (var y = 0; y < base.height; y++) {
    for (var x = 0; x < base.width; x++) {
      if (base.ink(x, y)) grid[base.top + y - top][x - minX] = true;
    }
  }
  for (var y = 0; y < ah; y++) {
    for (var x = 0; x < aw; x++) {
      if (a.rows[y][x] == '#') grid[accTop + y - top][ax + x - minX] = true;
    }
  }
  final rows = grid.map((r) => r.map((b) => b ? '#' : '.').join()).join('/');
  return Glyph.parse(rows, top: top, left: minX, advance: base.advance);
}
