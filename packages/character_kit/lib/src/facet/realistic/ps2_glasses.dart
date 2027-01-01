// Glasses on the low-poly head: a frame with rims of its own shape, a
// bridge and two arms over the ears, and the lenses, see-through. They
// stand off this very face: far enough out that nose, brow and cheeks
// clear them.
part of 'ps2_shape.dart';

/// A pair of glasses. Lengths are shares of the head's height.
class LowGlasses {
  const LowGlasses({
    this.wide = 0.25,
    this.high = 0.19,
    this.apart = 0.17,
    this.y = 0.515,
    this.square = 2,
    this.drop = 0,
    this.lift = 0,
    this.rim = 0.018,
    this.low,
    this.deep = 0.018,
    this.wrap = 0.9,
    this.bridge = 0.545,
    this.bar,
    this.thick = 0.016,
    this.arm = 0.022,
    this.up = false,
  });

  /// A lens: how wide and high, how far its middle is from the nose and
  /// how high it sits.
  final double wide, high, apart, y;

  /// Its shape: 2 round, more squarer; [drop] its foot drawn in under the
  /// eye and out toward the nose's far side (an aviator's); [lift] its
  /// outer corner up.
  final double square, drop, lift;

  /// How wide its rim is, and [low] round its lower half (null: the same).
  final double rim;
  final double? low;

  /// How thick the frame is, and how much it curves round the face.
  final double deep, wrap;

  /// The bridge's height, a second bar over it, and how thick they are.
  final double bridge, thick;
  final double? bar;

  /// How high the arms are.
  final double arm;

  /// Pushed up on the hair (or the hat).
  final bool up;
}

extension Ps2Glasses on Ps2Model {
  static const around = 16;

  // The front of the face as it is built at [x], [h] (shares).
  double _faceAt(double x, double h) {
    final px = x * f.headH, py = f.chinY + h * f.headH;
    double? best;
    for (final s in sheets) {
      if (s.name != 'head') continue;
      for (var i = 0; i + 1 < s.rows; i++) {
        for (var j = 0; j + 1 < s.cols; j++) {
          final a = corners[s.at(i, j)].at, b = corners[s.at(i + 1, j)].at;
          final c = corners[s.at(i + 1, j + 1)].at;
          final d = corners[s.at(i, j + 1)].at;
          for (final (p, q, r) in [(a, b, c), (a, c, d)]) {
            final w =
                (q.$2 - r.$2) * (p.$1 - r.$1) + (r.$1 - q.$1) * (p.$2 - r.$2);
            if (w.abs() < 1e-12) continue;
            final u =
                ((q.$2 - r.$2) * (px - r.$1) + (r.$1 - q.$1) * (py - r.$2)) / w;
            final v =
                ((r.$2 - p.$2) * (px - r.$1) + (p.$1 - r.$1) * (py - r.$2)) / w;
            if (u < 0 || v < 0 || u + v > 1) continue;
            final z = p.$3 * u + q.$3 * v + r.$3 * (1 - u - v);
            if (best == null || z > best) best = z;
          }
        }
      }
    }
    // (Past its side: level with the ears.)
    return best == null ? 0 : (best - f.headZ) / f.headH;
  }

  // The head's side at [z], [h] (shares).
  double _sideAt(double z, double h) {
    var lo = 30.0, hi = 160.0;
    for (var i = 0; i < 14; i++) {
      final mid = (lo + hi) / 2;
      if ((_headAt(mid, h).$3 - f.headZ) / f.headH > z) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return _headAt((lo + hi) / 2, h).$1 / f.headH;
  }

  // A lens's edge at [a] (0: outer, up over the top), [out] past it.
  (double, double) _edge(LowGlasses s, double a, double out) {
    final c = math.cos(a), n = math.sin(a);
    double p(double v) => v.sign * math.pow(v.abs(), 2 / s.square).toDouble();
    var x = p(c) * (s.wide / 2 + out), y = p(n) * (s.high / 2 + out);
    final foot = math.max(0.0, -y / (s.high / 2));
    x = x * (1 - s.drop * foot) + s.drop * 0.16 * s.wide * foot;
    y += s.lift * x / (s.wide / 2) * (y > 0 ? 1 : 0.35);
    return (s.apart + x, s.y + y);
  }

  /// Where a lens's edge is at [a], across and up from its middle (-1 to 1).
  (double, double) lensAt(LowGlasses s, double a) {
    final (x, y) = _edge(s, a, 0);
    return ((x - s.apart) / (s.wide / 2), (y - s.y) / (s.high / 2));
  }

  /// Whether pushed-up glasses are stuck in the hair: hair that stands up
  /// tall over short sides, which no arms reach round.
  bool get glassesInHair {
    final puff = hair.shape?.puff, on = hat;
    return (glasses?.up ?? false) &&
        puff != null &&
        puff.wide < 0.45 &&
        (on == null || on.band > 0);
  }

  void _glasses(LowGlasses s) {
    final k = f.headH;
    double turn(int j) => 2 * math.pi * j / around;
    double rim(double a) => s.low == null
        ? s.rim
        : _lerp(s.low!, s.rim, rSmooth(-0.25, 0.1, math.sin(a)));

    // How far out the middle must be for all of it to clear the face.
    var mid = _faceAt(0, s.bridge) + 0.012;
    for (var j = 0; j < around; j++) {
      final (x, y) = _edge(s, turn(j), rim(turn(j)));
      if (x < 0.01 || x > 0.3) continue;
      mid = math.max(mid, _faceAt(x, y) + 0.014 + s.wrap * x * x);
    }
    double front(double x) => mid - s.wrap * x * x;

    // Pushed up it turns about the ears, and goes out over what is there.
    const earY = 0.57, earZ = -0.04, tilt = 46 * math.pi / 180;
    var push = 0.0;
    final stuck = glassesInHair;
    V3 raw(double x, double y, double z) {
      if (!s.up) return (x * k, f.chinY + y * k, f.headZ + z * k);
      if (stuck) {
        // (Just over the hairline, leaning back a little.)
        final up = y - s.y;
        return (
          x * k,
          f.chinY + (capLine(0) + 0.15 + up * 0.96) * k,
          f.headZ + (z + push - up * 0.27) * k,
        );
      }
      final dy = y - earY, dz = z - earZ + push;
      return (
        x * k,
        f.chinY + (earY + dy * math.cos(tilt) + dz * math.sin(tilt)) * k,
        f.headZ + (earZ + dz * math.cos(tilt) - dy * math.sin(tilt)) * k,
      );
    }

    if (s.up) {
      final at = [for (final c in corners) c.at];
      final solid = <(V3, V3, V3)>[];
      for (final sheet in [...sheets, ...hairSheets, ...hatSheets]) {
        if (!const {
          'head', 'cap', 'locks', 'crown', 'brim', //
        }.contains(sheet.name)) {
          continue;
        }
        final t = triangles(sheet, at);
        for (var i = 0; i < t.length; i += 3) {
          solid.add((
            at[sheet.ids[t[i]]],
            at[sheet.ids[t[i + 1]]],
            at[sheet.ids[t[i + 2]]],
          ));
        }
      }
      // (Nothing over any of the rims' corners, seen from the ears. Moved
      // out they come over another place: looked at again.)
      if (stuck) {
        // (The lenses just out of the hair, the frame's back in it.)
        final way = (0.0, 0.0, k);
        var most = -1.0;
        for (var j = 0; j < around; j++) {
          final (x, y) = _edge(s, turn(j), 0);
          final p = _sub(raw(x, y, front(x)), way);
          for (final (a, b, c) in solid) {
            final hit = _along(p, way, a, b, c);
            if (hit != null) most = math.max(most, hit - 1);
          }
        }
        push = most + 0.004;
      }
      final from = (0.0, f.chinY + earY * k, f.headZ + earZ * k);
      for (var go = 0; go < 14 && !stuck; go++) {
        var most = 0.0;
        for (var j = 0; j < around; j++) {
          for (final (out, back) in [(rim(turn(j)), s.deep), (0.0, 0.0)]) {
            final (x, y) = _edge(s, turn(j), out);
            final to = raw(x, y, front(x) - back);
            // (Seen level from the head's middle too: a brim turned up in
            // front of them.)
            for (final eye in [from, (0.0, to.$2, f.headZ)]) {
              final way = _sub(to, eye);
              for (final (a, b, c) in solid) {
                final hit = _along(eye, way, a, b, c);
                if (hit != null && hit > 1) {
                  most = math.max(most, (hit - 1) * _len(way) / k + 0.01);
                }
              }
            }
          }
        }
        if (most == 0) break;
        push += most;
      }
    }

    for (final side in const [1.0, -1.0]) {
      int c(double x, double y, double z) => _c(
        raw(x * side, y, z),
        const {FJ.head: 1},
        head: 1,
        side: side.toInt(),
      );
      final colP = [for (var j = 0; j <= around; j++) 360.0 * j / around];
      List<int> loop(double Function(double a) out, double back) {
        final row = [
          for (var j = 0; j < around; j++)
            () {
              final (x, y) = _edge(s, turn(j), out(turn(j)));
              // (Its back edge never in the temple.)
              return c(
                x,
                y,
                math.max(front(x) - back, _faceAt(x.abs(), y) + 0.006),
              );
            }(),
        ];
        return row..add(row.first);
      }

      final inner = loop((_) => 0, 0);
      _sheet(
        'rim',
        GAtlas.rim,
        [loop(rim, s.deep), loop(rim, 0), inner],
        colP: colP,
        rowP: const [0, 1, 2],
        into: glassSheets,
      );
      // (In strips from its outer corner to the nose, so what is painted
      // on it runs straight.)
      const half = around ~/ 2;
      _sheet(
        'lens',
        GAtlas.lens,
        [
          for (var j = 0; j <= half; j++)
            if (j == 0 || j == half)
              List.filled(3, inner[j])
            else
              () {
                final (tx, ty) = _edge(s, turn(j), 0);
                final (bx, by) = _edge(s, -turn(j), 0);
                final x = (tx + bx) / 2;
                final out = 0.006 * math.sin(turn(j));
                return [
                  inner[j],
                  c(x, (ty + by) / 2, front(x) + out),
                  inner[around - j],
                ];
              }(),
        ],
        colP: const [1, 0, -1],
        rowP: [for (var j = 0; j <= half; j++) lensAt(s, turn(j)).$1],
        into: lensSheets,
      ).face = 2;

      // The arm: from the rim's outer corner, over the ear, down behind.
      final (hx, _) = _edge(s, 0, rim(0));
      final hy = s.y + s.high * 0.24 + s.lift * 0.8;
      final a = s.arm / 2, t = math.min(s.arm, 0.022) / 2;
      final z0 = front(hx);
      final way = stuck
          ? [
              // (Straight back into the hair.)
              (hx - 0.012, hy, z0 - s.deep * 0.4, a * 1.15),
              (hx - 0.012, hy, z0 - s.deep * 1.6, a * 1.15),
              for (var i = 1; i < 5; i++)
                (hx - 0.012 - 0.02 * i, hy, z0 - 0.04 - 0.045 * i, a),
            ]
          : [
              (hx - 0.012, hy, front(hx) - s.deep * 0.4, a * 1.15),
              (hx + 0.008, hy, front(hx) - s.deep * 1.6, a * 1.15),
              (0.0, _lerp(hy, 0.572, 0.7), 0.16, a),
              (0.0, 0.582, -0.02, a),
              (0.0, 0.575, -0.085, a),
              (0.0, 0.5, -0.125, a * 0.75),
            ];
      _sheet(
        'arm',
        GAtlas.arm,
        [
          for (final (i, (x0, y, z, half)) in way.indexed)
            () {
              final skin = _sideAt(z, math.min(y, 0.6)) + 0.006 + t;
              final x = stuck
                  ? x0
                  : i < 2
                  ? math.max(x0, skin)
                  : skin;
              final row = [
                for (final (dx, dy) in const [
                  (-1.0, 1.0), (1.0, 1.0), (1.0, -1.0), (-1.0, -1.0), //
                ])
                  c(x + dx * t, y + dy * half, z),
              ];
              return row..add(row.first);
            }(),
        ],
        colP: const [0, 1, 2, 3, 4],
        rowP: [for (var i = 0; i < way.length; i++) i / (way.length - 1)],
        into: glassSheets,
      );
    }

    // Over the nose.
    for (final y in [s.bridge, ?s.bar]) {
      // (Where the rim is at that height, on the nose's side.)
      var x = 0.05;
      var near = 9.0;
      for (var j = 0; j < 64; j++) {
        final a = math.pi / 2 + math.pi * j / 63;
        final (ex, ey) = _edge(s, a, rim(a) * 0.5);
        if ((ey - y).abs() < near) {
          near = (ey - y).abs();
          x = ex;
        }
      }
      final t = s.thick / 2;
      _sheet(
        'bridge',
        GAtlas.bridge,
        [
          for (final at in const [-1.0, 0.0, 1.0])
            () {
              final z = at == 0
                  ? math.max(front(0), _faceAt(0, y) + 0.012 + s.deep) + 0.004
                  : front(x);
              final row = [
                for (final (dy, dz) in const [
                  (1.0, 0.0), (-1.0, 0.0), (-1.0, 1.0), (1.0, 1.0), //
                ])
                  _c(
                    raw(
                      at * x,
                      y + (at == 0 ? 0.008 : 0) + dy * t,
                      z - dz * s.deep,
                    ),
                    const {FJ.head: 1},
                    head: 1,
                  ),
              ];
              return row..add(row.first);
            }(),
        ],
        colP: const [0, 1, 2, 3, 4],
        rowP: const [0, 0.5, 1],
        into: glassSheets,
      );
    }
  }

  // How far along [way] from [from] the triangle is hit (in [way]s).
  static double? _along(V3 from, V3 way, V3 a, V3 b, V3 c) {
    final e1 = _sub(b, a), e2 = _sub(c, a), p = _cross(way, e2);
    final d = _dot(e1, p);
    if (d.abs() < 1e-14) return null;
    final s = _sub(from, a), u = _dot(s, p) / d;
    if (u < 0 || u > 1) return null;
    final q = _cross(s, e1), v = _dot(way, q) / d;
    if (v < 0 || u + v > 1) return null;
    final t = _dot(e2, q) / d;
    return t > 0 ? t : null;
  }
}

/// The pieces of the glasses' own picture (texels of [HAtlas.size]).
abstract final class GAtlas {
  static const rim = PRect(0, 0, 512, 128);
  static const arm = PRect(0, 128, 256, 128);
  static const bridge = PRect(256, 128, 256, 128);
  static const lens = PRect(0, 256, 512, 256);
}
