// Bloody shoe prints: a sole the size of the one its character wears
// (measured on it: character_kit's FootSole), printed with its tread, from fresh out of a pool to almost
// gone. One picture (an atlas) a shoe: the levels across, the left foot
// over the right.
part of 'spatter.dart';

/// How much blood is on the sole.
enum PrintLevel {
  soaked(
    'Soaked',
    'Stepped straight out of a pool: thick, squeezed out '
        'round the edge',
  ),
  heavy('Heavy', 'The whole tread, wet'),
  medium('Medium', 'The tread clear, wearing thin'),
  light('Light', 'Only where the foot presses hardest'),
  faint('Faint', 'The last traces');

  const PrintLevel(this.label, this.note);
  final String label, note;
}

/// The treads a print can have, by name, for a sheet.
const shoePrintTreads = [
  'bars', 'waffle', 'diamond', 'lug', 'wave', 'plain', 'grind', 'wheel', //
  'hex', 'runner', 'bare',
];

/// A shoe's prints: every level, left and right, in one picture.
class ShoePrints {
  /// A sole [length] by [breadth] metres, drawn at [cell] metres a
  /// texel.
  ShoePrints({
    required this.id,
    required this.tread,
    required this.length,
    required this.breadth,
    this.cell = 0.0025,
  });

  final String id, tread;
  final double length, breadth, cell;
  int get width => (breadth / cell).round();
  int get height => (length / cell).round();

  /// Clear texels round a print (what is squeezed out and dropped).
  static const room = 10;

  /// One print's place in the picture, texels.
  int get tileWidth => (width + 2 * room + 7) ~/ 8 * 8;
  int get tileHeight => (height + 2 * room + 7) ~/ 8 * 8;

  late final Spatter picture = Spatter._(
    'shoe_$id',
    SpatterGroup.print,
    'Shoe prints',
    _floor,
    (p) {
      for (final level in PrintLevel.values) {
        for (final left in [true, false]) {
          final sub = _Pad(
            tileWidth,
            tileHeight,
            p.seed + level.index * 131 + (left ? 0 : 57),
            false,
            even: true,
          );
          _paintPrint(sub, this, level, left);
          final x0 = level.index * tileWidth, y0 = left ? 0 : tileHeight;
          for (var y = 0; y < tileHeight; y++) {
            for (var x = 0; x < tileWidth; x++) {
              final to = (y0 + y) * p.w + x0 + x, from = y * tileWidth + x;
              p.t[to] = sub.t[from];
              p.hi[to] = sub.hi[from];
            }
          }
        }
      }
    },
    width: tileWidth * PrintLevel.values.length,
    height: tileHeight * 2,
    lay: 'toes up',
    across: tileWidth * PrintLevel.values.length * cell,
  );

  /// One print by itself, a [tileWidth] by [tileHeight] picture.
  Spatter single(PrintLevel level, {required bool left}) {
    final x0 = level.index * tileWidth, y0 = left ? 0 : tileHeight;
    final all = picture.tones, w = picture.width;
    return Spatter._(
        'shoe_${id}_${left ? 'left' : 'right'}_foot_${level.name}',
        SpatterGroup.print,
        '${left ? 'Left' : 'Right'} foot, ${level.label.toLowerCase()}',
        _floor,
        (_) {},
        width: tileWidth,
        height: tileHeight,
        lay: 'toes up',
        across: tileWidth * cell,
      )
      .._map = Uint8List.fromList([
        for (var y = 0; y < tileHeight; y++)
          ...all.sublist((y0 + y) * w + x0, (y0 + y) * w + x0 + tileWidth),
      ]);
  }

  /// Where each print is: `[x, y, width, height]` texels, and one
  /// print's size in the world.
  Map<String, Object?> layoutJson() => {
    'size': [picture.width, picture.height],
    'metresPerTexel': cell,
    'tileMetres': [
      double.parse((tileWidth * cell).toStringAsFixed(4)),
      double.parse((tileHeight * cell).toStringAsFixed(4)),
    ],
    'toes': 'up',
    'levels': [for (final l in PrintLevel.values) l.name],
    'prints': {
      for (final l in PrintLevel.values)
        l.name: {
          'left_foot': [l.index * tileWidth, 0, tileWidth, tileHeight],
          'right_foot': [
            l.index * tileWidth,
            tileHeight,
            tileWidth,
            tileHeight,
          ],
        },
    },
  };
}

/// Whether the tread stands proud at ([x], [y]) millimetres (across from
/// the sole's middle, up from the heel) on a sole [w] by [h].
bool _proud(String tread, double x, double y, double w, double h) {
  final ny = y / h;
  final arch = ny > 0.36 && ny < 0.5;
  double mod(double a, double b) => a - b * (a / b).floorToDouble();
  switch (tread) {
    case 'bars':
      if (x.abs() < 3) return false;
      return mod(y, 17) > 5;
    case 'waffle':
      if (arch) return mod(x + 5, 20) > 5;
      return mod(x + 5, 16) > 5 && mod(y, 16) > 5;
    case 'diamond':
      if (ny > 0.86 || ny < 0.07) return mod(y, 8) > 3;
      final a = mod(x + y, 22), b = mod(x - y, 22);
      return a > 5 && b > 5;
    case 'lug':
      if (arch) return mod(y, 20) > 12 && x.abs() < w * 0.24;
      final edge = x.abs() > w * 0.27;
      if (edge) return mod(y + x.abs() * 0.3, 32) > 9;
      return mod(y + 8, 26) > 9 && x.abs() > 4;
    case 'wave':
      return mod(y + 5 * math.sin(x / 7), 14) > 5;
    case 'plain':
      return true;
    case 'grind':
      return mod(x + 6, 18) > 5 && mod(y, 24) > 5;
    case 'wheel':
      return ny < 0.33 || mod(x + y * 0.5, 15) > 5;
    case 'hex':
      final row = (y / 14).floor();
      final cx = mod(x + (row.isOdd ? 8 : 0), 16) - 8, cy = mod(y, 14) - 7;
      return math.max(cx.abs(), cx.abs() * 0.5 + cy.abs() * 0.87) < 6;
    case 'runner':
      if (x.abs() < 3.5) return false;
      return mod(y - x.abs() * 0.7, 19) > 6 && (ny < 0.4 || ny > 0.44);
    default:
      return true;
  }
}

/// A bare foot: heel, the outside of the arch, the ball, five toes.
/// ([nx] 0 the inside to 1, [ny] 0 the heel to 1.)
bool _barefoot(double nx, double ny) {
  bool oval(double x, double y, double rx, double ry) {
    final a = (nx - x) / rx, b = (ny - y) / ry;
    return a * a + b * b < 1;
  }

  if (oval(0.5, 0.15, 0.31, 0.145)) return true;
  if (oval(0.5, 0.655, 0.47, 0.125)) return true;
  if (ny > 0.13 && ny < 0.66) {
    final u = (ny - 0.13) / 0.53;
    final inner = 0.56 + 0.1 * math.sin(math.pi * u) - 0.1 * u;
    if (nx > inner && nx < 0.83 + 0.1 * u) return true;
  }
  return oval(0.17, 0.905, 0.155, 0.085) ||
      oval(0.4, 0.915, 0.085, 0.052) ||
      oval(0.58, 0.89, 0.08, 0.048) ||
      oval(0.745, 0.85, 0.077, 0.044) ||
      oval(0.89, 0.795, 0.072, 0.04);
}

/// Whether a shoe's sole is at ([nx], [ny]): narrow at the arch, bent a
/// little inwards, round at both ends.
bool _sole(String tread, double nx, double ny) {
  if (ny <= 0 || ny >= 1) return false;
  final dressy = tread == 'plain';
  final half = _curve(
    dressy
        ? const [(0, 0.27), (0.14, 0.27), (0.4, 0.2), (0.68, 0.5), (1, 0.34)]
        : const [
            (0, 0.38), (0.14, 0.4), (0.38, 0.345), (0.7, 0.5), //
            (0.88, 0.45), (1, 0.4),
          ],
    ny,
  );
  final mid = _curve(const [
    (0, 0.5), (0.36, 0.545), (0.7, 0.5), (1, 0.44), //
  ], ny);
  // (Both ends round off: a circle's end at the heel, a longer one at
  // the toe.)
  final end = ny < 0.13
      ? math.sqrt(1 - math.pow(1 - ny / 0.13, 2))
      : ny > 0.8
      ? math.sqrt(1 - math.pow((ny - 0.8) / 0.2, 2.2))
      : 1.0;
  if ((nx - mid).abs() > half * end) return false;
  return switch (tread) {
    // (A heel, and the ball of the foot; nothing between them.)
    'plain' => ny < 0.2 || ny > 0.5 + 0.07 * math.cos((nx - 0.5) * 5),
    // (The plate in the arch: it slides on a rail, not on the ground.)
    'grind' => ny < 0.37 || ny > 0.57,
    // (The wheel in the heel, by itself, then the sole.)
    'wheel' => ny > 0.33 || (ny > 0.05 && ny < 0.25 && (nx - mid).abs() < 0.17),
    _ => true,
  };
}

double _curve(List<(double, double)> pts, double x) {
  for (var i = 0; i + 1 < pts.length; i++) {
    final (x0, y0) = pts[i];
    final (x1, y1) = pts[i + 1];
    if (x > x1) continue;
    final f = (x - x0) / (x1 - x0);
    return y0 + (y1 - y0) * f * f * (3 - 2 * f);
  }
  return pts.last.$2;
}

void _paintPrint(_Pad p, ShoePrints s, PrintLevel level, bool left) {
  final w = s.width, h = s.height, mm = s.cell * 1000;
  final ox = (p.w - w) / 2, oy = (p.h - h) / 2;
  final bare = s.tread == 'bare';
  bool touch(double cx, double cy) =>
      bare ? _barefoot(cx / w, cy / h) : _sole(s.tread, cx / w, cy / h);

  final (cut, thick, rim) = switch (level) {
    PrintLevel.soaked => (-1.0, 1.75, 2.6),
    PrintLevel.heavy => (0.12, 1.3, 0.7),
    PrintLevel.medium => (0.36, 0.9, 0.0),
    PrintLevel.light => (0.53, 0.62, 0.0),
    PrintLevel.faint => (0.66, 0.35, 0.0),
  };
  for (var py = 0; py < p.h; py++) {
    for (var px = 0; px < p.w; px++) {
      // (Seen from above, toes up: the left foot's inside is on its
      // right.)
      final gx = px + 0.5 - ox, gy = p.h - (py + 0.5) - oy;
      final n1 = _noise(px / 9, py / 9, p.seed + 1);
      final n2 = _noise(px / 2.6, py / 2.6, p.seed + 2);
      final wob = rim > 0 ? 0.0 : (n2 - 0.5) * 1.2;
      final cx = (left ? w - gx : gx) + wob, cy = gy + wob * 0.7;
      final on = touch(cx, cy);
      final i = py * p.w + px;
      if (!on) {
        if (rim <= 0) continue;
        // (Squeezed out round the edge, more here than there.)
        final r = rim * (0.25 + 1.5 * n1);
        var near = false;
        for (var k = 0; k < 12 && !near; k++) {
          final a = k * _pi / 6;
          near = touch(cx + math.cos(a) * r, cy + math.sin(a) * r);
        }
        if (near) p.t[i] = level == PrintLevel.soaked ? 1.8 : 0.9;
        continue;
      }
      final ny = cy / h, nx = cx / w;
      // (It presses hardest under the heel, the ball and the outside.)
      double bell(double a, double at, double wide) =>
          math.exp(-math.pow((a - at) / wide, 2).toDouble());
      final press =
          0.62 * bell(ny, 0.13, 0.17) + 0.7 * bell(ny, 0.7, 0.18) + 0.16 * nx;
      final keep = 0.45 * press + 0.36 * n1 + 0.27 * n2;
      final up =
          bare || _proud(s.tread, (cx - w / 2) * mm, cy * mm, w * mm, h * mm);
      if (level == PrintLevel.soaked) {
        // (Full: the tread's grooves just show, thinner.)
        p.t[i] = up || n1 > 0.6 ? thick + 0.6 * (n1 - 0.4) : 0.95;
        if (n2 > 0.9 && up) p.hi[i] = 1;
        continue;
      }
      if (!up && !(level == PrintLevel.heavy && n1 > 0.66)) continue;
      if (keep < cut * 0.86) continue;
      final edge = keep < cut ? 0.55 : 1.0;
      p.t[i] = math.max(0.3, thick * edge * (0.75 + 0.5 * n1));
    }
  }
  if (level == PrintLevel.soaked) {
    p.scatter(p.w / 2, p.h / 2, p.h * 0.5, 16, r1: 1.7, hole: 0.3);
  } else if (level == PrintLevel.heavy) {
    p.scatter(p.w / 2, p.h / 2, p.h * 0.48, 5, r1: 1.2, hole: 0.3);
  }
}
