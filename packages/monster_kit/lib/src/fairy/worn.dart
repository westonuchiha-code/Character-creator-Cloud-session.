/// The small things a fairy wears: round her neck, on her shoulders and
/// on her belt. Each lies on her own figure and bends with it.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show TexRect, facetJoints;
import 'package:engine3d/engine3d.dart';

import '../mesher.dart';
import '../model.dart';
import 'paint.dart';
import 'rig.dart';

class FairyWorn {
  /// [waist]: her outline where her belt goes (her skirt's own top, a
  /// little wider by the amount asked), from behind round by her right;
  /// [reach]: how far out her skirt is, a way round and at a height, and
  /// how it follows her legs there;
  /// [hang]: how a thing at a place on her skirt follows her legs.
  FairyWorn(
    this.s,
    this.rig, {
    required this.waist,
    required this.reach,
    required this.hang,
  });
  final FairySpec s;
  final FairyRig rig;
  final List<Vector3> Function(double down, double ease) waist;
  final (double, Map<String, double>) Function(double a, double y) reach;
  final Map<String, double> Function(Vector3 p) hang;
  late final _f = s.figure;
  double get _k => s.k;

  List<MonsterPiece> pieces() => [?_neck(), ?_belt()];

  static const _arms = {5, 6, 7, 8, 9, 10};

  /// How far her figure comes out from ([cx], [cz]) the way [a] (0 in
  /// front) at height [y].
  double _out(double y, double a, double cz, {bool arms = false}) {
    final m = _f.full;
    final dx = math.sin(a), dz = math.cos(a);
    var far = 0.0;
    for (var t = 0; t < m.idx.length; t += 3) {
      final cut = <(double, double)>[];
      for (var q = 0; q < 3; q++) {
        final i = m.idx[t + q], o = m.idx[t + (q + 1) % 3];
        if (!arms && _arms.contains(m.joints[i * 4])) continue;
        final y0 = m.pos[i * 3 + 1], y1 = m.pos[o * 3 + 1];
        if ((y0 - y) * (y1 - y) > 0 || (y0 - y1).abs() < 1e-9) continue;
        final v = (y - y0) / (y1 - y0);
        final p = m.at(i) + (m.at(o) - m.at(i)) * v;
        cut.add((p.x, p.z - cz));
      }
      if (cut.length < 2) continue;
      // (Where the way out crosses this cut.)
      final (ax, az) = cut[0];
      final (bx, bz) = cut[1];
      final s0 = ax * dz - az * dx, s1 = bx * dz - bz * dx;
      if (s0 * s1 > 0) continue;
      final v = (s0 - s1).abs() < 1e-9 ? 0.0 : s0 / (s0 - s1);
      final r = (ax + (bx - ax) * v) * dx + (az + (bz - az) * v) * dz;
      far = math.max(far, r);
    }
    return far;
  }

  /// The top of her shoulders at ([x], [z]), by her nearest corners.
  double _top(double x, double z) {
    final m = _f.full;
    final high = _f.bind['neck']!.y + 0.045;
    var y = -1.0;
    for (var t = 0; t < m.idx.length; t += 3) {
      final a = m.at(m.idx[t]), b = m.at(m.idx[t + 1]), c = m.at(m.idx[t + 2]);
      final d = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z);
      if (d.abs() < 1e-12) continue;
      final u = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d;
      final v = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d;
      if (u < 0 || v < 0 || u + v > 1) continue;
      final at = a.y * u + b.y * v + c.y * (1 - u - v);
      if (at < high) y = math.max(y, at);
    }
    return y;
  }

  /// The shares of her joints at her corner nearest [p].
  Map<String, double> _share(Vector3 p) {
    final m = _f.full;
    var best = 0, near = double.infinity;
    for (var i = 0; i < m.count; i++) {
      final d = (m.at(i) - p).length2;
      if (d < near) (near, best) = (d, i);
    }
    final out = <String, double>{};
    for (var q = 0; q < 4; q++) {
      final j = m.joints[best * 4 + q], w = m.weights[best * 4 + q];
      if (w <= 0) continue;
      final name = j == 0 || j >= facetJoints.length ? 'body' : facetJoints[j];
      out[name] = (out[name] ?? 0) + w;
    }
    return out;
  }

  Mesher _m(String joint) =>
      Mesher(rig.bind[joint]!, texels: 1024.0, joint: joint);
  MonsterPiece _done(String name, String joint, Mesher m) =>
      MonsterPiece(name, joint, m.build(), skin: m.skin());

  /// A face of her own metres; from both sides if [both].
  void _face(
    Mesher m,
    List<Vector3> p,
    List<(double, double)> uv,
    Vector3 inside, {
    bool both = false,
    Map<String, double> Function(Vector3 p)? weigh,
  }) {
    final mid = p.fold(Vector3.zero(), (a, b) => a + b) / (p.length * 1.0);
    for (final i in [inside, if (both) mid + (mid - inside)]) {
      m.face(
        [for (final v in p) v * _k],
        uv,
        inside: i * _k,
        weights: weigh == null ? null : [for (final v in p) weigh(v)],
      );
    }
  }

  /// A strip along [mid], [wide] across ([side] its way across), its face
  /// toward [up], bent at each place along; texels along [r].
  void _strip(
    Mesher m,
    List<Vector3> mid,
    List<double> wide,
    Vector3 side,
    Vector3 up,
    TexRect r,
    Map<String, double> Function(Vector3 p) weigh,
  ) {
    final n = mid.length - 1;
    for (var i = 0; i < n; i++) {
      final a = side * (wide[i] / 2), b = side * (wide[i + 1] / 2);
      _face(
        m,
        [mid[i] - a, mid[i] + a, mid[i + 1] + b, mid[i + 1] - b],
        [
          r.at(0.02 + 0.96 * i / n, 0.02),
          r.at(0.02 + 0.96 * i / n, 0.98),
          r.at(0.02 + 0.96 * (i + 1) / n, 0.98),
          r.at(0.02 + 0.96 * (i + 1) / n, 0.02),
        ],
        (mid[i] + mid[i + 1]) / 2 - up * 0.05,
        both: true,
        weigh: weigh,
      );
    }
  }

  MonsterPiece? _neck() {
    final m = _m('chest');
    final neck = _f.bind['neck']!;
    final cz = neck.z;
    switch (s.neck) {
      case 'ruff' || 'plumage':
        // Petals standing out round her neck; or feathers, in two rows,
        // lying over her shoulders.
        final down = s.neck == 'plumage';
        for (final (n, shift, long, wide, lift) in [
          if (down) (11, 0.0, 0.15, 0.07, 0.008),
          if (down)
            (10, 0.5, 0.095, 0.06, 0.02)
          else
            (10, 0.5, 0.1, 0.064, 0.0),
        ]) {
          for (var i = 0; i < n; i++) {
            final a = 2 * math.pi * (i + shift) / n;
            final out = Vector3(math.sin(a), 0, math.cos(a));
            final y = neck.y + (down ? 0.012 : 0.02) - 0.016 * math.cos(a);
            final r0 = _out(y, a, cz) - 0.004;
            final root = Vector3(0, y, cz) + out * r0;
            List<Vector3> at;
            if (!down) {
              // (Up off her neck, then falling over.)
              final up = i.isEven ? 0.3 : 0.14;
              at = [
                root,
                root + out * (long * 0.55) + Vector3(0, long * up, 0),
                root + out * long + Vector3(0, long * (up - 0.5), 0),
              ];
            } else {
              Vector3 on(double d) {
                final p = root + out * d;
                // (Past her shoulder or chest it bends down, held out by
                // what it hangs over.)
                var high = math.max(_top(p.x, p.z), y - d * 1.2);
                final over = math.min(high + lift, y + 0.02);
                final clear = _out(over, a, cz);
                final q =
                    Vector3(0, over, cz) +
                    out *
                        math.max(
                          r0 + d * 0.8,
                          math.min(clear, 0.15) + lift * 0.7,
                        );
                return q;
              }

              at = [root, on(long * 0.5), on(long)];
            }
            _strip(
              m,
              at,
              [wide * 0.8, wide, wide * 0.9],
              Vector3(out.z, 0, -out.x),
              (Vector3(0, 1, 0) + out * 0.4).normalized(),
              FairyTex.ruff,
              down
                  ? (p) {
                      // (On her chest more than her arms: a collar.)
                      final w = _share(p);
                      final arm = (w['upperArmL'] ?? 0) + (w['upperArmR'] ?? 0);
                      final l = p.x > 0 ? 'upperArmL' : 'upperArmR';
                      return {'chest': 1 - arm * 0.5, l: arm * 0.5};
                    }
                  : (_) => const {'chest': 0.6, 'neck': 0.4},
            );
          }
        }
      case 'beads' || 'scarf':
        final beads = s.neck == 'beads';
        const n = 12;
        // (Each place round: its upper edge, its fullest, its lower.)
        final rings = [
          for (var i = 0; i < n; i++)
            () {
              final a = 2 * math.pi * i / n;
              final out = Vector3(math.sin(a), 0, math.cos(a));
              final front = 0.5 + 0.5 * math.cos(a);
              final y = beads
                  ? neck.y + 0.012 - 0.075 * front * front
                  : neck.y + 0.028 - 0.03 * front;
              final h = beads ? 0.0105 : 0.026, fat = beads ? 0.013 : 0.026;
              Vector3 at(double dy, double o) =>
                  Vector3(0, y + dy, cz) +
                  out * (math.min(_out(y + dy, a, cz), 0.16) + o);
              return [at(h, -0.003), at(0, fat), at(-h, -0.003)];
            }(),
        ];
        for (var i = 0; i < n; i++) {
          final j = (i + 1) % n;
          for (var q = 0; q < 2; q++) {
            _face(
              m,
              [rings[i][q], rings[j][q], rings[j][q + 1], rings[i][q + 1]],
              [
                FairyTex.strap.at(i / n, q * 0.5),
                FairyTex.strap.at((i + 1) / n, q * 0.5),
                FairyTex.strap.at((i + 1) / n, q * 0.5 + 0.5),
                FairyTex.strap.at(i / n, q * 0.5 + 0.5),
              ],
              Vector3(0, rings[i][1].y, cz),
              weigh: (_) => beads
                  ? const {'chest': 0.85, 'neck': 0.15}
                  : const {'chest': 0.5, 'neck': 0.5},
            );
          }
        }
        if (beads) break;
        // Two ends thrown forward over one shoulder, one the longer.
        for (final (a, long) in const [(0.42, 0.24), (0.72, 0.17)]) {
          Vector3 on(double d) {
            final y = neck.y - 0.005 - d;
            final out = Vector3(math.sin(a), 0, math.cos(a));
            return Vector3(0, y, cz) +
                out * (math.min(_out(y, a, cz), 0.17) + 0.014 + 0.02 * a);
          }

          _strip(
            m,
            [on(0), on(long * 0.5), on(long)],
            const [0.04, 0.05, 0.056],
            Vector3(math.cos(a), 0, -math.sin(a)),
            Vector3(math.sin(a), 0, math.cos(a)),
            FairyTex.ruff,
            (_) => const {'chest': 1},
          );
        }
      case 'plates':
        for (final (side, x) in const [('L', 1.0), ('R', -1.0)]) {
          final sh = _f.bind['upperArm$side']!;
          final d = (_f.bind['lowerArm$side']! - sh).normalized();
          final front = Vector3(0, 0, 1);
          final up = front.cross(d) * x;
          final hi = up.y < 0 ? up * -1.0 : up;
          List<Vector3> ring(double t, double r) => [
            for (var j = 0; j <= 4; j++)
              () {
                final a = (j / 4 - 0.5) * 3.7;
                return sh +
                    d * t +
                    hi * (math.cos(a) * r) +
                    front * (math.sin(a) * r * 0.95);
              }(),
          ];
          final rs = [ring(-0.045, 0.034), ring(0.0, 0.066), ring(0.085, 0.07)];
          for (var q = 0; q < 2; q++) {
            for (var j = 0; j < 4; j++) {
              _face(
                m,
                [rs[q][j], rs[q][j + 1], rs[q + 1][j + 1], rs[q + 1][j]],
                [
                  FairyTex.plate.at(q / 2, j / 4),
                  FairyTex.plate.at(q / 2, (j + 1) / 4),
                  FairyTex.plate.at((q + 1) / 2, (j + 1) / 4),
                  FairyTex.plate.at((q + 1) / 2, j / 4),
                ],
                sh + d * (q * 0.05 - 0.01),
                both: true,
                weigh: (_) => {'upperArm$side': 0.7, 'chest': 0.3},
              );
            }
          }
        }
      default:
        return null;
    }
    return _done(s.neck == 'plates' ? 'shoulders' : 'collar', 'chest', m);
  }

  /// A ball of eight faces, its picture as seen from in front.
  void _ball(Mesher m, Vector3 at, double r, Map<String, double> w) {
    const t = FairyTex.charm;
    final p = [
      for (final (x, y, z) in const [
        (1.0, 0.0, 0.0), (-1.0, 0.0, 0.0), (0.0, 1.0, 0.0), //
        (0.0, -1.0, 0.0), (0.0, 0.0, 1.0), (0.0, 0.0, -1.0),
      ])
        Vector3(x, y, z),
    ];
    (double, double) uv(Vector3 v) =>
        t.at(0.5 + v.x * 0.42 - v.z * 0.1, 0.5 - v.y * 0.42 - v.z * 0.1);
    for (final x in const [0, 1]) {
      for (final y in const [2, 3]) {
        for (final z in const [4, 5]) {
          _face(
            m,
            [
              for (final i in [x, y, z]) at + p[i] * r,
            ],
            [
              for (final i in [x, y, z]) uv(p[i]),
            ],
            at,
            weigh: (_) => w,
          );
        }
      }
    }
  }

  MonsterPiece? _belt() {
    if (s.belt == 'none') return null;
    final m = _m('body');
    final tall = switch (s.belt) {
      'pouch' => 0.026,
      'berries' => 0.014,
      _ => 0.017,
    };
    final a = waist(-0.006, 0.001), b = waist(0.0, 0.009);
    final c = waist(tall, 0.011);
    final n = a.length - 1;
    final axis = Vector3(0, a[0].y, (a[0].z + a[n ~/ 2].z) / 2);
    Map<String, double> on(Vector3 p) => hang(p);
    for (var i = 0; i < n; i++) {
      for (final (p, q, v0, v1) in [(a, b, 0.0, 0.2), (b, c, 0.2, 1.0)]) {
        _face(
          m,
          [p[i], p[i + 1], q[i + 1], q[i]],
          [
            FairyTex.belt.at(i / n, v0),
            FairyTex.belt.at((i + 1) / n, v0),
            FairyTex.belt.at((i + 1) / n, v1),
            FairyTex.belt.at(i / n, v1),
          ],
          axis - Vector3(0, 0.05, 0),
          weigh: on,
        );
      }
    }
    // A place [down] from the top of her belt the way [a] (0 in front, her
    // left a quarter turn on), [ease] off her skirt as it is there; and
    // the way out from it.
    final cz = axis.z;
    (Vector3, Vector3) at(double a, double down, double ease) {
      final out = Vector3(math.sin(a), 0, math.cos(a));
      final y = axis.y - down;
      return (Vector3(0, y, cz) + out * (reach(a, y).$1 + ease), out);
    }

    // (Nothing hung on it swings otherwise than the skirt under it.)
    Map<String, double> like(Vector3 p) =>
        reach(math.atan2(p.x, p.z - cz), p.y).$2;

    switch (s.belt) {
      case 'button':
        final (p, out) = at(0, 0.008, 0.016);
        final side = Vector3(out.z, 0, -out.x);
        final w = on(p);
        // (Tipped as the skirt under it goes.)
        final low = reach(0, p.y - 0.045).$1 - reach(0, p.y).$1;
        List<Vector3> ring(double r, double o) => [
          for (var j = 0; j < 8; j++)
            p +
                out * (o + low * (1 - math.sin(j * math.pi / 4)) * 0.6) +
                side * (math.cos(j * math.pi / 4) * r) +
                Vector3(0, math.sin(j * math.pi / 4) * r, 0),
        ];
        final back = ring(0.041, -0.004), front = ring(0.041, 0.01);
        List<(double, double)> uv(double r) => [
          for (var j = 0; j < 8; j++)
            FairyTex.charm.at(
              0.5 + math.cos(j * math.pi / 4) * r,
              0.5 - math.sin(j * math.pi / 4) * r,
            ),
        ];
        final face = uv(0.47), rim = uv(0.5);
        _face(m, front, face, p - out * 0.1, weigh: (_) => w);
        for (var j = 0; j < 8; j++) {
          final l = (j + 1) % 8;
          _face(
            m,
            [front[j], front[l], back[l], back[j]],
            [face[j], face[l], rim[l], rim[j]],
            p,
            weigh: (_) => w,
          );
        }
      case 'needle':
        // Hung from the belt at her left hip in a loop of thread, its
        // point down and back; straight, and outside her skirt all along.
        final (p, out) = at(1.5, 0.004, 0.036);
        final (q, _) = at(2.05, 0.24, 0.036);
        final d = (q - p).normalized();
        final long = (q - p).length;
        var more = 0.0;
        for (var i = 1; i <= 12; i++) {
          final v = p + d * (long * i / 12);
          final a = math.atan2(v.x, v.z - cz);
          final r = math.sqrt(v.x * v.x + (v.z - cz) * (v.z - cz));
          more = math.max(more, (reach(a, v.y).$1 + 0.036 - r) / math.sin(a));
        }
        final off = Vector3(more, 0, 0);
        Vector3 v(double t) => (p + off + d * (long * t)) * _k;
        m.defaultWeights = on(p + d * (long * 0.55));
        tubeAlong(
          m,
          [v(-0.2), v(0.4), v(1.12)],
          [0.011 * _k, 0.01 * _k, 0],
          Vector3(0, 0, 1),
          4,
          FairyTex.charm,
        );
        // (Its eye, a long loop.)
        for (final q in const [1.0, -1.0]) {
          tubeAlong(
            m,
            [
              v(-0.18),
              v(-0.27) + Vector3(0, q * 0.007, q * 0.013) * _k,
              v(-0.36),
            ],
            [0.007 * _k, 0.007 * _k, 0.004 * _k],
            Vector3(1, 0, 0),
            3,
            FairyTex.charm,
            pointed: false,
          );
        }
        // (The thread it hangs in, belt to needle and round it.)
        final (knot, _) = at(1.5, 0.004, 0.0);
        m.defaultWeights = on(knot);
        final ring = p + off + out * 0.014;
        tubeAlong(
          m,
          [
            knot * _k,
            (knot + ring) * (0.5 * _k) + Vector3(0, 0.01, 0) * _k,
            ring * _k,
          ],
          [0.01 * _k, 0.01 * _k, 0.013 * _k],
          Vector3(0, 1, 0),
          4,
          FairyTex.belt,
          pointed: false,
        );
      case 'key':
        // Against her skirt and off it (further off a bare thigh, which
        // comes forward under it when she crouches).
        const a = -1.0, long = 0.16;
        final hang = s.skirt == 'breeches' ? 0.045 : 0.03;
        final (p, out) = at(a, 0.004, 0.016);
        final side = Vector3(out.z, 0, -out.x);
        final rows = [
          for (final t in const [0.0, 0.5, 1.0])
            at(a, 0.004 + long * t, 0.022 + hang * t).$1,
        ];
        for (final o in const [0.004, -0.004]) {
          for (var i = 0; i < 2; i++) {
            final h = out * o, t0 = 0.02 + 0.48 * i, t1 = 0.5 + 0.48 * i;
            _face(
              m,
              [
                rows[i] + h - side * 0.036, rows[i] + h + side * 0.036, //
                rows[i + 1] + h + side * 0.036, rows[i + 1] + h - side * 0.036,
              ],
              [
                FairyTex.charm.at(t0, 0.02), FairyTex.charm.at(t0, 0.98), //
                FairyTex.charm.at(t1, 0.98), FairyTex.charm.at(t1, 0.02),
              ],
              p - out * 0.1,
              both: true,
              weigh: like,
            );
          }
        }
      case 'pouch':
        const a = 1.15;
        Vector3 v(double down, double r) => at(a, down, r).$1 * _k;
        final (mid, out) = at(a, 0.05, 0.04);
        m.defaultWeights = like(mid);
        tubeAlong(
          m,
          [
            v(-0.012, 0.004), v(0.012, 0.036), v(0.038, 0.056), //
            v(0.074, 0.05), v(0.108, 0.034),
          ],
          [0.008 * _k, 0.034 * _k, 0.04 * _k, 0.031 * _k, 0],
          out,
          6,
          FairyTex.charm,
        );
      case 'berries':
        for (final (a, down) in const [
          (0.6, 0.026), (0.98, 0.048), (1.2, 0.02), (-0.42, 0.028), //
          (-1.85, 0.028),
        ]) {
          final (p, _) = at(a, down, 0.022);
          _ball(m, p, 0.0185, like(p));
        }
        for (final (a, turn) in const [
          (0.8, 0.22), (-0.62, -0.24), (-1.6, 0.22), //
        ]) {
          final (p, out) = at(a, 0.0, 0.012);
          final (q, _) = at(a + turn, 0.055, 0.03);
          final w = (q - p).cross(out).normalized() * 0.024;
          const t = FairyTex.leaf;
          _face(
            m,
            [p + w, q + w, q - w, p - w],
            [t.at(0, 0), t.at(1, 0), t.at(1, 1), t.at(0, 1)],
            p - out * 0.1,
            both: true,
            weigh: like,
          );
        }
    }
    return _done('belt', 'body', m);
  }
}
