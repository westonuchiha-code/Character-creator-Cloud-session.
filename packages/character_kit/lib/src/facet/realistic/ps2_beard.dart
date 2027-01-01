// A beard with a shape of its own: one closed piece that grows out of the
// cheeks and the jaw, hangs from the chin and lies on the chest, and what
// it is braided or tied into. Its edge on the cheek is cut in strands by
// its picture, with its roots painted on the face under it
// (`ps2_beard_paint.dart`); the mouth stays free, so every face still
// shows.
part of 'ps2_shape.dart';

/// A beard. Degrees are round the head from the front, heights shares of
/// the head's height over the chin (under 0: hanging), lengths metres.
class LowBeard {
  const LowBeard({
    this.line = cheeks,
    this.sides = 90,
    required this.end,
    required this.full,
    required this.wide,
    this.deep = 0.6,
    this.out = 0,
    this.down = 5,
    this.wave = 0,
    this.waves = 3,
    this.cut = 0.03,
    this.tails = const [],
  });

  /// Where it begins on the cheek, by degrees round: under the lip, up
  /// beside the mouth to where a moustache ends, over the cheek to the ear.
  static const cheeks = <double>[
    0, 0.083, 11, 0.084, 18, 0.1, 24, 0.17, 31, 0.235, 42, 0.27, 56, 0.325, //
    70, 0.42, 80, 0.52, 90, 0.57,
  ];

  /// Its columns, from the front to the ear.
  static const columns = <double>[
    0, 11.25, 22.5, 33.75, 45, 56.25, 67.5, 78.75, 90, //
  ];

  final List<double> line;

  /// How far round it goes: to the ear (90), or on the chin alone.
  final double sides;

  /// How low it ends and how far it stands off the jaw, by degrees round.
  final List<double> end, full;

  /// Half its width by height, from its end up to the chin.
  final List<double> wide;

  /// How deep it is for its width where it hangs, and how much further
  /// forward its front is there.
  final double deep, out;

  /// Its rows under the jaw.
  final int down;

  /// How far its waves stand out and how many there are down it, and how
  /// deep its end is cut in strands (shares of its picture).
  final double wave, waves, cut;
  final List<LowBeardTail> tails;
}

/// What a beard is gathered into: a braid or a tail, with its ties.
class LowBeardTail {
  const LowBeardTail({
    this.x = 0,
    required this.from,
    required this.to,
    required this.thick,
    this.tip = 0.6,
    this.lumps = 0,
    this.lump = 0.28,
    this.ties = const [0],
    this.brush = 0.12,
  });

  /// How far to the side it hangs (metres; both sides where it is not 0),
  /// and from which height to which.
  final double x, from, to;
  final double thick, tip;

  /// The braid's crossings and how deep they are cut.
  final int lumps;
  final double lump;

  /// Where it is tied (0 its root, 1 its end) and how much of it is the
  /// loose brush under the last tie.
  final List<double> ties;
  final double brush;
}

/// The pieces of a beard's picture (shares of it).
abstract final class BeardAtlas {
  static const front = (x: 0.0, y: 0.0, w: 1.0, h: 0.66);
  static const back = (x: 0.0, y: 0.68, w: 0.48, h: 0.32);
  static const tail = (x: 0.5, y: 0.68, w: 0.3, h: 0.32);
  static const tie = (x: 0.82, y: 0.68, w: 0.18, h: 0.32);
}

/// A beard that is a piece of its own.
class LowBeardCut extends LowCut {
  const LowBeardCut(this.shape);
  final LowBeard shape;
}

extension Ps2Beard on Ps2Model {
  LowBeard? get beard => (wear.at(PartSlot.beard)?.cut as LowBeardCut?)?.shape;

  // In front of all it has on by [gap] (collars, hoods, scarves, chains).
  V3 _overChest(V3 p, double gap, List<(V3, V3, V3)> worn) {
    double? z;
    for (final (dx, dy) in const [
      (0.0, 0.0), (0.016, 0.0), (-0.016, 0.0), (0.0, 0.02), (0.0, -0.02), //
    ]) {
      final x = p.$1 + dx, y = p.$2 + dy;
      for (final (a, b, c) in worn) {
        final d = (b.$2 - c.$2) * (a.$1 - c.$1) + (c.$1 - b.$1) * (a.$2 - c.$2);
        if (d.abs() < 1e-10) continue;
        final u = ((b.$2 - c.$2) * (x - c.$1) + (c.$1 - b.$1) * (y - c.$2)) / d;
        final v = ((c.$2 - a.$2) * (x - c.$1) + (a.$1 - c.$1) * (y - c.$2)) / d;
        if (u < -0.001 || v < -0.001 || u + v > 1.001) continue;
        final at = a.$3 * u + b.$3 * v + c.$3 * (1 - u - v);
        if (z == null || at > z) z = at;
      }
    }
    return z == null || p.$3 >= z + gap ? p : (p.$1, p.$2, z + gap);
  }

  // The joints it follows: the head to well under the chin, then the chest
  // it lies on.
  /// Moves the beard's corners out to where the head as it is drawn, flat
  /// from corner to corner, is nowhere through it. (Each is off the head's
  /// round shape already, but an angular jaw has its corners between the
  /// beard's.) Its edge goes the other way, into the cheek as drawn: off it
  /// anywhere, light shows between the two from the side.
  void _offJaw(List<V3> front, int cols, int rows, List<V3> placed) {
    final head = sheets.firstWhere((s) => s.name == 'head');
    final top = front.fold(-1e9, (m, p) => math.max(m, p.$2));
    final t = triangles(head, placed);
    final skin = [
      for (var i = 0; i < t.length; i += 3)
        [for (var n = 0; n < 3; n++) placed[head.ids[t[i + n]]]],
    ].where((a) => a.any((p) => p.$2 < top)).toList();
    // How far out the head is on the way from its middle through [p].
    double? out(V3 p, double l) {
      final dx = p.$1 / l, dz = (p.$3 - f.headZ) / l;
      double? best;
      for (final a in skin) {
        // (Across the way out, and up.)
        double s(V3 q) => q.$1 * dz - (q.$3 - f.headZ) * dx;
        double r(V3 q) => q.$1 * dx + (q.$3 - f.headZ) * dz;
        final s0 = s(a[0]), s1 = s(a[1]), s2 = s(a[2]);
        if (s0 > 0 && s1 > 0 && s2 > 0 || s0 < 0 && s1 < 0 && s2 < 0) continue;
        final y0 = a[0].$2 - p.$2, y1 = a[1].$2 - p.$2, y2 = a[2].$2 - p.$2;
        final d = (y1 - y2) * (s0 - s2) + (s2 - s1) * (y0 - y2);
        if (d.abs() < 1e-12) continue;
        final u = ((y1 - y2) * -s2 + (s2 - s1) * -y2) / d;
        final v = ((y2 - y0) * -s2 + (s0 - s2) * -y2) / d;
        if (u < 0 || v < 0 || u + v > 1) continue;
        final at = r(a[0]) * u + r(a[1]) * v + r(a[2]) * (1 - u - v);
        if (at > 0 && (best == null || at > best)) best = at;
      }
      return best;
    }

    const cuts = 4;
    final gap = 0.001 * _size;
    final less = List<double>.filled(cols, 0);
    for (var j = 0; j + 1 < cols; j++) {
      for (var n = 0; n <= cuts; n++) {
        final w = n / cuts;
        final p = _add(_mul(front[j], 1 - w), _mul(front[j + 1], w));
        final z = p.$3 - f.headZ, l = math.sqrt(p.$1 * p.$1 + z * z);
        final skin = out(p, l);
        if (skin == null) continue;
        final over = l - skin + 1.5 * gap;
        if (n < cuts) less[j] = math.max(less[j], over);
        if (n > 0) less[j + 1] = math.max(less[j + 1], over);
      }
    }
    // (The rows under it come in with it, less and less: alone it leaves a
    // ridge. Both sides alike, however the face is cut; not under the lip,
    // where nothing is seen past it.)
    const ease = [1.0, 0.72, 0.42, 0.16];
    for (var i = 0; i < ease.length && i < rows; i++) {
      for (var j = 0; j < cols; j++) {
        final c = i * cols + j, p = front[c], z = p.$3 - f.headZ;
        final deg = math.atan2(p.$1, z).abs() * 180 / math.pi;
        final both = (less[j] + less[cols - 1 - j]) / 2 * rSmooth(10, 26, deg);
        final l = math.sqrt(p.$1 * p.$1 + z * z);
        final k = (l - math.min(both, 0.0055 * _size) * ease[i]) / l;
        front[c] = (p.$1 * k, p.$2, f.headZ + z * k);
      }
    }
    for (var pass = 0; pass < 6; pass++) {
      final more = List<double>.filled(front.length, 0);
      for (var i = 0; i < rows; i++) {
        for (var j = 0; j + 1 < cols; j++) {
          final a = i * cols + j, b = a + cols;
          for (final c in [
            [a, b, b + 1],
            [a, b + 1, a + 1],
          ]) {
            for (var m = 0; m <= cuts; m++) {
              for (var n = 0; n + m <= cuts; n++) {
                final w = [m / cuts, n / cuts, 1 - (m + n) / cuts];
                var p = (0.0, 0.0, 0.0), edge = 0.0;
                for (var q = 0; q < 3; q++) {
                  if (c[q] < cols) edge += w[q];
                  p = _add(p, _mul(front[c[q]], w[q]));
                }
                if (edge > 0.5) continue;
                final z = p.$3 - f.headZ;
                final l = math.sqrt(p.$1 * p.$1 + z * z);
                if (l < 1e-6) continue;
                // (The edge stays, so the rest of the piece goes as much
                // further.)
                final need = ((out(p, l) ?? 0) + gap - l) / (1 - edge);
                if (need <= 0) continue;
                for (var q = 0; q < 3; q++) {
                  if (w[q] == 0 || c[q] < cols) continue;
                  more[c[q]] = math.max(more[c[q]], need);
                }
              }
            }
          }
        }
      }
      if (more.every((m) => m == 0)) break;
      for (final (c, m) in more.indexed) {
        if (m == 0) continue;
        final p = front[c], z = p.$3 - f.headZ;
        final l = math.sqrt(p.$1 * p.$1 + z * z);
        front[c] = (p.$1 * (l + m) / l, p.$2, f.headZ + z * (l + m) / l);
      }
    }
  }

  int _beardCorner(V3 p) {
    final h = _heightOf(p);
    final head = rSmooth(-0.6, -0.12, h);
    final body = rSmooth(-0.16, -0.45, h);
    final spine = rSmooth(f.chestY, f.spineY, p.$2);
    final rest = 1 - head;
    return _c(p, {
      if (head > 0) FJ.head: head,
      if (rest * (1 - body) > 0) FJ.neck: rest * (1 - body),
      if (rest * body * (1 - spine) > 0) FJ.chest: rest * body * (1 - spine),
      if (rest * body * spine > 0) FJ.spine: rest * body * spine,
    }, head: rSmooth(-0.3, 0.02, h));
  }

  void _beard(LowBeard b) {
    final z = _size, k = f.headH;
    final worn = <(V3, V3, V3)>[];
    final placed = [for (final c in corners) c.at];
    for (final s in [...sheets, ...?gear[PartSlot.neck]]) {
      if (const {
        'head',
        'cap',
        'ear',
        'leg',
        'shoe',
        'heel',
      }.contains(s.name)) {
        continue;
      }
      final t = triangles(s, placed);
      for (var i = 0; i < t.length; i += 3) {
        final at = [for (var n = 0; n < 3; n++) placed[s.ids[t[i + n]]]];
        // (What the chin is over, and no further round.)
        if (at.every((p) => p.$3 < f.headZ || p.$1.abs() > 0.3 * z)) continue;
        worn.add((at[0], at[1], at[2]));
      }
    }
    final degs = [
      for (final d in LowBeard.columns.reversed) -d * b.sides / 90,
      for (final d in LowBeard.columns.skip(1)) d * b.sides / 90,
    ];
    const up = 5;
    final cols = degs.length, rows = up + b.down;
    const jaw = 0.02;
    final chin = _headAt(0, jaw, rTab(b.full, 0) * z).$3 + b.out * z;
    // Where it is [h] high, [deg] round: on the face over the jaw, and from
    // there down in a round of its own, as wide as it is full.
    V3 hung(double deg, double h) {
      final r = math.min(deg.abs() * 90 / b.sides, 90) * 0.93 * math.pi / 180;
      final w = rTab(b.wide, h) * z;
      return (
        w * math.sin(r) * deg.sign,
        f.chinY + h * k,
        chin - w * b.deep * (1 - math.cos(r)),
      );
    }

    V3 at(double deg, double h, double line) {
      final a = deg.abs();
      final grown = rSmooth(line, line - math.min(0.16, line - jaw + 0.03), h);
      final off = -0.0015 + (rTab(b.full, a) * z + 0.0015) * grown;
      final on = _headAt(deg, math.max(h, jaw), off), to = hung(deg, h);
      // (By the ear it stays on the jaw: nothing to see in behind it.)
      final t =
          rSmooth(0.28, -0.1, h) * grown * rSmooth(91, 73, a * 90 / b.sides);
      final p = (
        _lerp(on.$1, to.$1, t),
        f.chinY + h * k,
        _lerp(on.$3, to.$3, t),
      );
      return h < jaw ? p : _offHead(p, off);
    }

    final front = <V3>[];
    for (var i = 0; i <= rows; i++) {
      for (final deg in degs) {
        final a = deg.abs();
        final line = rTab(b.line, a), end = rTab(b.end, a);
        final turn = math.max(jaw, end);
        final h = i <= up
            ? _lerp(line, turn, i / up)
            : _lerp(turn, end, (i - up) / b.down);
        var p = at(deg, h, line);
        if (h < -0.1 && b.wave > 0) {
          final own = math.sin(h * b.waves * 2 * math.pi + a * 0.05);
          p = (
            p.$1 * (1 + 0.5 * b.wave / 0.01 * 0.1 * own),
            p.$2,
            p.$3 + b.wave * z * own * rSmooth(-0.1, -0.3, h),
          );
        }
        // (Further off it where the head pushes it down on the chest.)
        if (h < 0) {
          final off = 0.018 + 0.014 * rBell(h + 0.5, 0.3);
          p = _overChest(p, off * z, worn);
        }
        front.add(p);
      }
    }
    _offJaw(front, cols, rows, placed);
    // Its picture: across by how wide it is, down by how long.
    double across(int j) {
      var w = 0.0;
      for (var i = 0; i <= rows; i++) {
        w += _len(_sub(front[i * cols + j + 1], front[i * cols + j]));
      }
      return w / (rows + 1);
    }

    final us = <double>[0];
    for (var j = 0; j + 1 < cols; j++) {
      us.add(us.last + across(j));
    }
    final runs = List<double>.filled(front.length, 0);
    for (var c = cols; c < front.length; c++) {
      runs[c] = runs[c - cols] + _len(_sub(front[c], front[c - cols]));
    }
    final long = runs.reduce(math.max);
    beardLong = long;
    const pic = BeardAtlas.front, under = BeardAtlas.back;
    final uv = [
      for (var c = 0; c < front.length; c++)
        (
          pic.x + pic.w * (0.01 + 0.98 * us[c % cols] / us.last),
          pic.y + pic.h * (0.008 + 0.98 * runs[c] / long),
        ),
    ];
    final mid = _c(
      (0, f.chinY + 0.1 * k, f.headZ),
      const {FJ.head: 1},
      head: 1,
    );
    void sheet(
      String name,
      int rows,
      int cols,
      List<int> ids,
      List<(double, double)> uv, {
      bool wound = false,
    }) => beardSheets.add(
      PSheet(
          name,
          HAtlas.whole,
          rows,
          cols,
          ids,
          [for (var j = 0; j < cols; j++) j / (cols - 1)],
          [for (var i = 0; i < rows; i++) i / (rows - 1)],
          colP: [for (var j = 0; j < cols; j++) j.toDouble()],
          rowP: [for (var i = 0; i < rows; i++) i.toDouble()],
        )
        ..uv = uv
        ..wound = wound
        ..mid = name == 'beard' ? mid : null,
    );
    final ids = [for (final p in front) _beardCorner(p)];
    sheet('beard', rows + 1, cols, ids, uv);
    // Its back: from its end up behind it into the jaw's underside.
    final back = <int>[], backUv = <(double, double)>[];
    for (var i = 0; i < 4; i++) {
      for (var n = 0; n < cols; n++) {
        final j = cols - 1 - n;
        final c = rows * cols + j, end = front[c];
        final deg = degs[j];
        final root = _headAt(deg, 0.035, -0.012 * z);
        V3 p;
        if (i == 0) {
          p = end;
        } else if (i == 3 || _heightOf(end) > -0.02) {
          p = root;
        } else {
          // (Flat behind its front at that height, inside its outline.)
          final h = _lerp(_heightOf(end), 0.035, i / 3);
          final on = at(deg, h, rTab(b.line, deg.abs()));
          final side = hung(b.sides, h);
          p = (on.$1 * 0.9, on.$2, math.min(on.$3 - 0.004 * z, side.$3));
          p = _overChest(p, 0.006 * z, worn);
        }
        back.add(i == 0 ? ids[c] : _beardCorner(p));
        final (u, v) = uv[c];
        backUv.add((
          under.x + under.w * u,
          under.y + under.h * ((v / pic.h) * (1 - 0.22 * i)).clamp(0.0, 1.0),
        ));
      }
    }
    // (Wound to face back and down.)
    var out = 0.0;
    for (var i = 0; i < 3; i++) {
      for (var n = 0; n + 1 < cols; n++) {
        V3 p(int i, int n) => corners[back[i * cols + n]].at;
        final normal = _cross(
          _sub(p(i + 1, n), p(i, n)),
          _sub(p(i + 1, n + 1), p(i, n)),
        );
        out += _dot(normal, const (0, -0.4, -1));
      }
    }
    if (out < 0) {
      for (var i = 0; i < 4; i++) {
        final a = i * cols, b = a + cols;
        back.setRange(a, b, back.sublist(a, b).reversed.toList());
        backUv.setRange(a, b, backUv.sublist(a, b).reversed.toList());
      }
    }
    sheet('beardBack', 4, cols, back, backUv, wound: true);
    for (final t in b.tails) {
      for (final side in t.x == 0 ? const [1.0] : const [1.0, -1.0]) {
        // (From the beard's own end there, nearest to it.)
        var root = front[rows * cols];
        for (final p in front.skip(rows * cols)) {
          final x = t.x * side * z;
          if ((p.$1 - x).abs() < (root.$1 - x).abs()) root = p;
        }
        _beardTail(t, side, root.$3, worn, sheet);
      }
    }
  }

  void _beardTail(
    LowBeardTail t,
    double side,
    double root,
    List<(V3, V3, V3)> worn,
    void Function(String, int, int, List<int>, List<(double, double)>) sheet,
  ) {
    final z = _size, k = f.headH;
    // (Two of them, each thinner: four sides do.)
    final sides = t.x == 0 ? 6 : 4;
    final rows = t.lumps == 0 ? 8 : t.lumps * 2;
    // (Loose, it is full between its ties.)
    double full(double v) {
      for (var i = 0; i + 1 < t.ties.length; i++) {
        final a = t.ties[i], b = t.ties[i + 1];
        if (v < a || v > b) continue;
        return 1 + 0.35 * math.sin(math.pi * (v - a) / (b - a));
      }
      return 1;
    }

    double thick(double v) => t.thick * z * _lerp(1, t.tip, v);
    // (It hangs in one line over what it lies on, not in and out of it.)
    const steps = 16;
    final line = [
      for (var i = 0; i <= steps; i++)
        () {
          final v = i / steps, r = thick(v);
          final h = _lerp(t.from, t.to, v);
          final p = (t.x * side * z, f.chinY + h * k, root - 0.6 * r);
          return _overChest(p, r + 0.004 * z, worn);
        }(),
    ];
    V3 path(double v) {
      final x = v.clamp(0.0, 1.0) * steps;
      var far = -1e9;
      for (var a = 0; a <= steps; a++) {
        if (a == x) far = math.max(far, line[a].$3);
        for (var b = a + 1; b <= steps && a <= x; b++) {
          if (b < x) continue;
          far = math.max(far, _lerp(line[a].$3, line[b].$3, (x - a) / (b - a)));
        }
      }
      return (line[0].$1, _lerp(line[0].$2, line[steps].$2, v), far);
    }

    void tube(
      String name,
      List<(double, double)> rings,
      ({double x, double y, double w, double h}) pic,
    ) {
      final ids = <int>[], uv = <(double, double)>[];
      for (final (i, (v, r)) in rings.indexed) {
        final c = path(v);
        // (Each ring square to the way it hangs there.)
        final way = _unit(_sub(path(v + 0.03), path(v - 0.03)));
        final deep = _cross(const (1, 0, 0), way);
        final row = [
          for (var j = 0; j < sides; j++)
            () {
              final a = 2 * math.pi * j / sides;
              return _beardCorner(
                _add(
                  _add(c, (r * math.sin(a), 0, 0)),
                  _mul(deep, -r * 0.85 * math.cos(a)),
                ),
              );
            }(),
        ];
        ids.addAll([...row, row.first]);
        for (var j = 0; j <= sides; j++) {
          // (The same picture round the front and the back.)
          final q = ((j / sides + 0.25) * 2) % 2, u = q <= 1 ? q : 2 - q;
          uv.add((
            pic.x + pic.w * (0.04 + 0.92 * u),
            pic.y + pic.h * (0.02 + 0.96 * i / (rings.length - 1)),
          ));
        }
      }
      sheet(name, rings.length, sides + 1, ids, uv);
    }

    final last = 1 - t.brush;
    tube('beardTail', [
      (0, 0),
      for (var i = 0; i <= rows; i++)
        (
          0.01 + (last - 0.01) * i / rows,
          thick(last * i / rows) *
              (t.lumps == 0
                  ? full(i / rows)
                  : i.isOdd
                  ? 1
                  : 1 - t.lump),
        ),
      (last + 0.35 * t.brush, thick(last) * 1.15),
      (last + 0.75 * t.brush, thick(last) * 0.8),
      (1, 0),
    ], BeardAtlas.tail);
    for (final at in t.ties) {
      final v = at * last, r = thick(v) * 1.12;
      final half = 0.011 * z / ((t.from - t.to) * k);
      tube('beardTie', [
        (v - half, r * 0.7),
        (v - half * 0.7, r),
        (v + half * 0.7, r),
        (v + half, r * 0.7),
      ], BeardAtlas.tie);
    }
  }
}
