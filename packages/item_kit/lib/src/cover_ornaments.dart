part of 'paint.dart';

// The Cover Studio's ornaments: small binder's tools drawn dot by dot at
// the size they are stamped (a dot is a texel in the PS1 look), never
// drawn bigger and shrunk: emblems for the picture slot, fleurons,
// corner pieces and rule styles. They are put on like the lettering
// (gilt, blind, ink), so one drawing serves every finish.

/// A pixel ornament, [w] by [h] dots.
class CoverOrnament {
  CoverOrnament._(this.w, this.h, this._on);

  /// Rows of dots ('#': on). [mirror]: only the left half is drawn, its
  /// last column the middle.
  factory CoverOrnament(List<String> rows, {bool mirror = false}) {
    final n = rows.first.length;
    final w = mirror ? 2 * n - 1 : n, h = rows.length;
    final on = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      assert(rows[y].length == n, 'row $y of an ornament');
      for (var x = 0; x < w; x++) {
        final i = mirror && x >= n ? 2 * (n - 1) - x : x;
        if (rows[y].codeUnitAt(i) == 0x23) on[y * w + x] = 1;
      }
    }
    return CoverOrnament._(w, h, on);
  }

  /// A shape by rule, [size] dots square ([inside] gets a dot's middle,
  /// -1..1 each way).
  factory CoverOrnament.by(int size, bool Function(double u, double v) inside) {
    final on = Uint8List(size * size);
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final u = (x + 0.5) / size * 2 - 1, v = (y + 0.5) / size * 2 - 1;
        if (inside(u, v)) on[y * size + x] = 1;
      }
    }
    return CoverOrnament._(size, size, on);
  }

  final int w, h;
  final Uint8List _on;

  bool at(int x, int y) =>
      x >= 0 && y >= 0 && x < w && y < h && _on[y * w + x] != 0;
}

/// The first emblems (star, moon, sword, skull, sun) from their
/// outlines, one flat stamp, 21 dots.
CoverOrnament _outlineEmblem(String id) {
  final layers = _emblemLayers(id);
  return CoverOrnament.by(21, (u, v) {
    var on = false;
    for (final (f, fill, _) in layers) {
      // (Details cut back out: an eye's pupil, a skull's sockets.)
      if (f(u * 1.04, v * 1.04) < 0) on = fill != 2;
    }
    return on;
  });
}

/// A cog: eight teeth, a ring, a hub.
CoverOrnament _gear() => CoverOrnament.by(21, (u, v) {
  final r = math.sqrt(u * u + v * v);
  if (r < 0.17) return true;
  if (r < 0.36) return false;
  if (r < 0.7) return true;
  if (r > 0.97) return false;
  final a = (math.atan2(v, u) / (2 * math.pi) * 8 + 8.5) % 1;
  return (a - 0.5).abs() < 0.24;
});

/// A compass star: four long points, four short, a pierced middle.
CoverOrnament _compass() => CoverOrnament.by(21, (u, v) {
  final a = u.abs(), b = v.abs();
  if (a + b < 0.12) return false;
  if (a * 4.2 + b <= 1 || b * 4.2 + a <= 1) return true;
  final p = (u + v).abs() / math.sqrt2, q = (u - v).abs() / math.sqrt2;
  return p * 3.6 + q <= 0.56 || q * 3.6 + p <= 0.56;
});

final Map<String, CoverOrnament> _ornaments = {
  for (final id in ['star', 'moon', 'sword', 'skull', 'sun'])
    id: _outlineEmblem(id),
  'gear': _gear(),
  'compass': _compass(),
  // A hanging lantern, its flame behind the glass.
  'lamp': CoverOrnament([
    '.......##',
    '......#..',
    '......#..',
    '.......##',
    '......###',
    '....#####',
    '..#######',
    '.########',
    '...#.....',
    '...#.....',
    '...#....#',
    '...#....#',
    '...#...##',
    '...#...##',
    '...#..###',
    '...#..###',
    '...#...##',
    '...#.....',
    '...#.....',
    '.########',
    '..#######',
    '....#####',
    '.......##',
  ], mirror: true),
  // A door key, its bow a ring.
  'key': CoverOrnament([
    '...#####...',
    '..#######..',
    '.###...###.',
    '.##.....##.',
    '.##.....##.',
    '.##.....##.',
    '.###...###.',
    '..#######..',
    '...#####...',
    '....###....',
    '.....##....',
    '....####...',
    '.....##....',
    '.....##....',
    '.....##....',
    '.....##....',
    '.....##....',
    '.....#####.',
    '.....#####.',
    '.....##....',
    '.....####..',
    '.....####..',
    '.....##....',
  ]),
  // A breaking wave.
  'wave': CoverOrnament([
    '...........#####.......',
    '.........#########.....',
    '........####....####...',
    '.......####.......###..',
    '......####..###....##..',
    '.....####..#####...#...',
    '....#####..#####.......',
    '...######...###........',
    '..########.............',
    '.###########..........#',
    '###############....####',
    '#######################',
    '.......................',
    '..####.....####.....###',
    '##....#####....#####...',
  ]),
  // A moth, wings spread.
  'moth': CoverOrnament([
    '.......#....',
    '........#...',
    '.........#..',
    '..####....##',
    '.#######..##',
    '##########.#',
    '###..#####.#',
    '###..#####.#',
    '.#########.#',
    '..########.#',
    '....######.#',
    '...#######.#',
    '..########.#',
    '..###.####.#',
    '..########.#',
    '...######..#',
    '....####...#',
    '.....##.....',
  ], mirror: true),
  // The city's roofs under a moon.
  'skyline': CoverOrnament([
    '.................###...',
    '................#####..',
    '......#.........#####..',
    '......#..........###...',
    '.....###...............',
    '.....###......##.......',
    '.....#.#.....####......',
    '..##.###.##..#.##..###.',
    '..##.#.#.##.####...#.#.',
    '.###.###.##.##.##.####.',
    '.#.#.#.####.####..#.##.',
    '.###.######.#.###.####.',
    '#######################',
    '.......................',
    '.#####################.',
  ]),
  // A shield: a star over a chevron.
  'crest': CoverOrnament([
    '#########',
    '#########',
    '##.......',
    '##......#',
    '##.....##',
    '##....###',
    '##.....##',
    '##......#',
    '##.......',
    '##.....##',
    '##....###',
    '##...###.',
    '##..###..',
    '##.###...',
    '.##.#....',
    '.##......',
    '..##.....',
    '...##....',
    '....##...',
    '.....###.',
    '.......##',
  ], mirror: true),
  // Fleurons (a printer's flowers), for small slots and between lines.
  'fleuron_lozenge': CoverOrnament([
    '.......#',
    '..#...##',
    '####.###',
    '..#...##',
    '.......#',
  ], mirror: true),
  'fleuron_three': CoverOrnament([
    '......#',
    '.#...##',
    '###.###',
    '.#...##',
    '......#',
  ], mirror: true),
  'fleuron_bud': CoverOrnament([
    '...##...',
    '.####..#',
    '#####.##',
    '.####..#',
    '...##...',
  ], mirror: true),
  'fleuron_sprig': CoverOrnament([
    '.#......#',
    '###....##',
    '.###.#.##',
    '..######.',
    '.###.#.##',
    '###....##',
    '.#......#',
  ], mirror: true),
  // Corner pieces, drawn for the head corner by the left edge.
  'corner_deco': CoverOrnament([
    '#######',
    '#......',
    '#.#####',
    '#.#....',
    '#.#.###',
    '#.#.#..',
    '#.#.#..',
  ]),
  // A leaf laid in the corner, its midrib cut out.
  'corner_leaf': CoverOrnament([
    '##......',
    '#.##....',
    '.#.###..',
    '.##.###.',
    '..##.##.',
    '..###.#.',
    '...###..',
  ]),
  // A fan opened from the corner: five ribs and its scalloped edge.
  'corner_fan': CoverOrnament([
    '#######.#',
    '###.....#',
    '###.#...#',
    '#..#..##.',
    '#.#.#..#.',
    '#....##..',
    '#..#.#...',
    '...##....',
    '###......',
  ]),
  // A small pierced lozenge (inside a double frame's corners), and a
  // bigger one with its middle dot (a spine's foot).
  'corner_dot': CoverOrnament(['.#.', '#.#', '.#.']),
  'lozenge': CoverOrnament(['..#..', '.#.#.', '#.#.#', '.#.#.', '..#..']),
  // An open eye under three rays: lids, an iris ring, a pupil.
  'eye': CoverOrnament([
    '..........#',
    '....#.....#',
    '.....#.....',
    '.......####',
    '.....###...',
    '...###...##',
    '..##...####',
    '.##...##..#',
    '##....##..#',
    '.##...##..#',
    '..##...####',
    '...###...##',
    '.....###...',
    '.......####',
  ], mirror: true),
  // A six-petalled flower, its petals apart round a ring.
  'flower': CoverOrnament([
    '.........##',
    '........###',
    '........###',
    '...##...###',
    '..####...##',
    '..#####..#.',
    '...#####...',
    '....####.##',
    '.........#.',
    '....####.##',
    '...#####...',
    '..#####..#.',
    '..####...##',
    '...##...###',
    '........###',
    '........###',
    '.........##',
  ], mirror: true),
};

/// The emblems a cover's picture slot offers beyond the first seven.
const coverEmblemIds = [
  'lamp', 'key', 'gear', 'wave', 'moth', 'skyline', 'crest', 'compass', //
];

const _fleurons = [
  'fleuron_lozenge', 'fleuron_three', 'fleuron_bud', 'fleuron_sprig', //
];

/// [o]'s coverage with its corner at ([x0], [y0]), [s] texels a dot
/// (flipped across / down for the other corners).
(int, int, int, int, List<double>) _ornCov(
  CoverOrnament o,
  int x0,
  int y0,
  int s, {
  bool flipX = false,
  bool flipY = false,
}) {
  final w = o.w * s, h = o.h * s;
  final m = List<double>.filled(w * h, 0);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = flipX ? o.w - 1 - x ~/ s : x ~/ s;
      final j = flipY ? o.h - 1 - y ~/ s : y ~/ s;
      if (o.at(i, j)) m[y * w + x] = 1;
    }
  }
  return (x0, y0, w, h, m);
}

/// A rule's coverage, [w] texels long, [s] texels a dot: 'double' (two
/// hairlines), 'thick_thin', 'thin_thick', 'dotted', 'swell' (a hairline
/// with a lozenge in its middle) or a plain hairline.
(int, int, int, int, List<double>) _ruleCov(
  String style,
  int x0,
  int y0,
  int w,
  int s,
) {
  final rows = switch (style) {
    'double' => 3,
    'thick_thin' || 'thin_thick' => 4,
    'swell' => 5,
    _ => 1,
  };
  final h = rows * s;
  final m = List<double>.filled(math.max(0, w * h), 0);
  final mid = w / 2 / s;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = x ~/ s, j = y ~/ s;
      final on = switch (style) {
        'double' => j != 1,
        'thick_thin' => j != 2,
        'thin_thick' => j != 1,
        'dotted' => i.isEven,
        'swell' => () {
          final d = (i + 0.5 - mid).abs();
          if (d < 3) return d + (j - 2).abs() < 2.6;
          return j == 2 && d > 4;
        }(),
        _ => true,
      };
      if (on) m[y * w + x] = 1;
    }
  }
  return (x0, y0, w, h, m);
}
