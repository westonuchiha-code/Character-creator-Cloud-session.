/// What grows out of a fairy beyond a woman's own shape: an animal's lower
/// legs, claws and hooks, locks of fur, other ears, feelers, horns, eyes
/// and tails. Each starts inside her skin and follows her joints.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show TexRect;
import 'package:engine3d/engine3d.dart';

import '../mesher.dart';
import '../model.dart';
import 'paint.dart';
import 'rig.dart';

double _soft(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

typedef _Weights = Map<String, double>;

class FairyGrown {
  FairyGrown(this.s, this.rig);
  final FairySpec s;
  final FairyRig rig;
  double get k => s.k;
  late final bind = s.shape.bind;
  static const _sides = [('L', 1.0), ('R', -1.0)];

  Mesher _m(String joint) =>
      Mesher(rig.bind[joint]!, texels: 1024, joint: joint);
  MonsterPiece? _done(String name, String joint, Mesher m) => m.triangles == 0
      ? null
      : MonsterPiece(name, joint, m.build(), skin: m.skin());

  List<MonsterPiece> pieces() => [
    ?_lowerLegs(),
    ?_arms(),
    ?_ears(),
    ?_crown(),
    ?_eyes(),
    ?_mouth(),
    ?_tail(),
  ];

  /// A tube along [path] (full-sized), each ring [wide] across and [deep]
  /// toward [up], on its own joints; pointed where its last is nothing.
  void _limb(
    Mesher m,
    List<Vector3> path,
    List<double> wide,
    int sides,
    TexRect r,
    _Weights Function(int i) on, {
    List<double>? deep,
    Vector3? up,
    double u0 = 0,
    double u1 = 1,
    bool shut = false,
  }) {
    final n = path.length, d = deep ?? wide;
    final lens = <double>[0];
    for (var i = 1; i < n; i++) {
      lens.add(lens.last + (path[i] - path[i - 1]).length);
    }
    final rings = [
      for (var i = 0; i < n; i++)
        () {
          final t = (path[math.min(i + 1, n - 1)] - path[math.max(i - 1, 0)])
              .normalized();
          final top = up ?? Vector3(0, 0, 1);
          var a = top - t * top.dot(t);
          if (a.length < 1e-4) a = Vector3(1, 0, 0) - t * t.x;
          a.normalize();
          final b = t.cross(a);
          return [
            for (var j = 0; j < sides; j++)
              path[i] +
                  a * (math.cos(2 * math.pi * (j + 0.5) / sides) * d[i]) +
                  b * (math.sin(2 * math.pi * (j + 0.5) / sides) * wide[i]),
          ];
        }(),
    ];
    for (var i = 0; i + 1 < n; i++) {
      final tip = wide[i + 1] == 0;
      final ua = u0 + (u1 - u0) * lens[i] / lens.last;
      final ub = u0 + (u1 - u0) * lens[i + 1] / lens.last;
      final wa = on(i), wb = on(i + 1);
      final inside = tip
          ? path[i] - (path[i + 1] - path[i]) * 0.3
          : (path[i] + path[i + 1]) / 2;
      for (var j = 0; j < sides; j++) {
        final j1 = (j + 1) % sides;
        m.face(
          [
            rings[i][j] * k,
            rings[i][j1] * k,
            if (tip) path[i + 1] * k else rings[i + 1][j1] * k,
            if (!tip) rings[i + 1][j] * k,
          ],
          [
            r.at(ua, j / sides),
            r.at(ua, (j + 1) / sides),
            r.at(ub, tip ? (j + 0.5) / sides : (j + 1) / sides),
            if (!tip) r.at(ub, j / sides),
          ],
          inside: inside * k,
          weights: [wa, wa, wb, if (!tip) wb],
        );
      }
    }
    if (shut && wide.last > 0) {
      m.face(
        [for (final p in rings.last) p * k],
        [for (var j = 0; j < sides; j++) r.at(u1 * 0.98, j / sides)],
        inside: path[n - 2] * k,
        weights: [for (var j = 0; j < sides; j++) on(n - 1)],
      );
    }
  }

  /// A lock of fur or a feather: a flat point from [at] (in her skin),
  /// lying along [down] and lifting off her toward [out].
  void _lock(
    Mesher m,
    Vector3 at,
    Vector3 down,
    Vector3 out,
    double long,
    double wide,
    TexRect r,
    _Weights w, {
    double lift = 0.2,
  }) {
    final d = down.normalized();
    final o = (out - d * out.dot(d)).normalized(), b = d.cross(o);
    final tip = at + d * long + o * (long * lift);
    final base = [
      at + o * (wide * 0.5),
      at + b * wide - o * (wide * 0.25),
      at - b * wide - o * (wide * 0.25),
    ];
    for (var i = 0; i < 3; i++) {
      m.face(
        [base[i] * k, base[(i + 1) % 3] * k, tip * k],
        [r.at(0.3, 0.15 + i * 0.25), r.at(0.3, 0.4 + i * 0.25), r.at(1, 0.5)],
        inside: (at - d * 0.02) * k,
        weights: [w, w, w],
      );
    }
  }

  // ------------------------------------------------------------- her legs

  MonsterPiece? _lowerLegs() {
    final shape = s.shape.legShape;
    if (shape == null) return null;
    final m = _m('body');
    for (final (side, x) in _sides) {
      final knee = bind['lowerLeg$side']!, heel = bind['foot$side']!;
      final up = (knee - heel).normalized();
      final foot = {'foot$side': 1.0}, shin = {'lowerLeg$side': 1.0};
      final thigh = {'upperLeg$side': 1.0};

      Vector3 at(double y, double z, [double dx = 0]) =>
          Vector3(heel.x + x * dx, y, z);

      /// Short locks lying along her shin, [t] down her leg (1 at her knee,
      /// 2 at her heel).
      void locks(double t, int n, double long, double wide, TexRect r) {
        final p = s.shape.legMiddle(t, side);
        final q = s.shape.legMiddle(t + 0.05, side);
        final own = 0.05 - 0.018 * (t - 1);
        final thick = own * s.shape.legRound(t);
        for (var i = 0; i < n; i++) {
          final a = 2 * math.pi * (i + (t * 7 % 1)) / n;
          final o = Vector3(math.sin(a), 0, math.cos(a));
          _lock(
            m,
            p + o * (thick * 0.84),
            q - p,
            o,
            long * (i.isEven ? 1 : 0.8),
            wide,
            r,
            shin,
            lift: 0.05,
          );
        }
      }

      switch (s.legs) {
        case 'faun':
          final ground = shape.toe;
          _limb(
            m,
            [
              heel + up * 0.045,
              heel + Vector3(0, 0, -0.006),
              at(heel.y * 0.62, -shape.back * 0.5),
              at(heel.y * 0.34, ground - 0.02),
              at(0.055, ground),
            ],
            const [0.022, 0.032, 0.024, 0.024, 0.032],
            6,
            FairyTex.fur,
            (i) => i == 0 ? shin : foot,
            deep: const [0.026, 0.037, 0.026, 0.026, 0.034],
          );
          // A cloven hoof.
          for (final c in const [1.0, -1.0]) {
            _limb(
              m,
              [
                at(0.07, ground, c * 0.011),
                at(0.035, ground + 0.008, c * 0.0175),
                at(0.0, ground + 0.014, c * 0.019),
              ],
              const [0.012, 0.0165, 0.0165],
              4,
              FairyTex.hoof,
              (_) => foot,
              shut: true,
              deep: const [0.02, 0.036, 0.044],
            );
          }
          locks(1.3, 5, 0.06, 0.02, FairyTex.fur);
          locks(1.62, 4, 0.05, 0.016, FairyTex.fur);
          for (var i = 0; i < 4; i++) {
            final a = math.pi * (0.25 + 0.5 * i);
            final o = Vector3(math.sin(a), 0, math.cos(a));
            _lock(
              m,
              at(0.085, ground) + o * 0.018,
              Vector3(0, -1, 0),
              o,
              0.05,
              0.02,
              FairyTex.fur,
              foot,
            );
          }
        case 'bird':
          _limb(
            m,
            [
              heel + up * 0.06,
              heel + Vector3(0, 0, -0.004),
              at(heel.y * 0.55, -shape.back * 0.45),
              at(0.022, shape.toe - 0.012),
            ],
            const [0.011, 0.02, 0.014, 0.0165],
            5,
            FairyTex.scale,
            (i) => i == 0 ? shin : foot,
          );
          for (final (a, long) in const [
            (-0.55, 0.095), (0.02, 0.12), (0.6, 0.095), (3.14, 0.06), //
          ]) {
            final d = Vector3(x * math.sin(a), 0, math.cos(a));
            final from = at(0.02, shape.toe - 0.012);
            _limb(
              m,
              [
                from - d * 0.006,
                from + d * (long * 0.55) + Vector3(0, 0.004, 0),
                from + d * long + Vector3(0, -0.006, 0),
              ],
              const [0.014, 0.0125, 0.0105],
              3,
              FairyTex.scale,
              (_) => foot,
            );
            final end = from + d * long;
            _limb(
              m,
              [
                end + Vector3(0, -0.004, 0) - d * 0.008,
                end + d * 0.022 + Vector3(0, 0.004, 0),
                end + d * 0.046 + Vector3(0, -0.018, 0),
              ],
              const [0.0075, 0.0065, 0],
              3,
              FairyTex.claw,
              (_) => foot,
            );
          }
          locks(1.16, 6, 0.065, 0.02, FairyTex.feather);
          locks(1.4, 4, 0.05, 0.014, FairyTex.feather);
        case 'insect':
          _limb(
            m,
            [
              heel + up * 0.05,
              heel,
              at(heel.y * 0.5, -shape.back * 0.1),
              at(0.022, shape.toe),
            ],
            const [0.009, 0.0165, 0.0095, 0.0105],
            5,
            FairyTex.chitin,
            (i) => i == 0 ? shin : foot,
          );
          for (final a in const [-0.55, 0.55]) {
            final d = Vector3(math.sin(a), 0, math.cos(a));
            final from = at(0.022, shape.toe);
            _limb(
              m,
              [
                from - d * 0.005,
                from + d * 0.045 + Vector3(0, 0.014, 0),
                from + d * 0.085 + Vector3(0, -0.02, 0),
              ],
              const [0.0085, 0.006, 0],
              3,
              FairyTex.chitin,
              (_) => foot,
            );
          }
          // Spines down the back of her shins, a spur at each knee.
          final down = (heel - knee).normalized();
          final back = (Vector3(0, 0, -1) - down * -down.z).normalized();
          for (var i = 0; i < 5; i++) {
            final t = 0.14 + 0.17 * i;
            final c = s.shape.legMiddle(1 + t, side);
            final thick = (0.05 - 0.018 * t) * s.shape.legRound(1 + t);
            _lock(
              m,
              c + back * (thick * 0.7),
              back + down * 0.8,
              down,
              0.05 - 0.005 * i,
              0.0095,
              FairyTex.chitin,
              shin,
            );
          }
          _lock(
            m,
            knee + Vector3(0, 0.005, 0.018),
            Vector3(0, 0.8, 0.6),
            Vector3(0, 0, 1),
            0.065,
            0.018,
            FairyTex.chitin,
            thigh,
          );
      }
    }
    return _done('lower_legs', 'body', m);
  }

  // ------------------------------------------------------------- her arms

  MonsterPiece? _arms() {
    if (s.hands != 'fur' && s.hands != 'mantis') return null;
    final m = _m('body');
    for (final (side, _) in _sides) {
      final e = bind['lowerArm$side']!, w = bind['hand$side']!;
      final sh = bind['upperArm$side']!;
      final d = (w - e).normalized();
      final fore = {'lowerArm$side': 1.0}, hand = {'hand$side': 1.0};
      final under = d.cross(Vector3(0, 0, 1)).normalized();
      final low = under.y < 0 ? under : under * -1.0;
      if (s.hands == 'fur') {
        for (final (c, n, r, long, on) in [
          (e - (e - sh) * 0.06, 3, 0.036, 0.06, fore),
          (e + (w - e) * 0.5, 3, 0.04, 0.065, fore),
          (e + (w - e) * 0.9, 3, 0.03, 0.05, hand),
        ]) {
          for (var i = 0; i < n; i++) {
            final a = 2 * math.pi * (i + 0.4) / n;
            final o = low * math.cos(a) + Vector3(0, 0, math.sin(a));
            _lock(m, c + o * (r * 0.8), d, o, long, 0.021, FairyTex.fur, on);
          }
        }
        continue;
      }
      // The hook her hand has become, folding toward her forearm's spines.
      final z = Vector3(0, 0, 1);
      _limb(
        m,
        [
          w - d * 0.035,
          w + d * 0.01,
          w + d * 0.085 + z * 0.004,
          w + d * 0.165 + z * 0.032,
          w + d * 0.215 + z * 0.085,
          w + d * 0.222 + z * 0.14,
        ],
        const [0.012, 0.0185, 0.0165, 0.013, 0.008, 0],
        5,
        FairyTex.chitin,
        (i) => i == 0 ? fore : hand,
        deep: const [0.016, 0.027, 0.028, 0.022, 0.014, 0],
      );
      for (var i = 0; i < 4; i++) {
        final c = e + (w - e) * (0.22 + 0.2 * i);
        final o = (z + low * 0.45).normalized();
        _lock(
          m,
          c + o * 0.024,
          o + d * 0.45,
          d,
          0.062 - 0.006 * i,
          0.0105,
          FairyTex.chitin,
          fore,
        );
      }
      for (var i = 0; i < 3; i++) {
        final c = w + d * (0.055 + 0.044 * i) + z * (0.018 + 0.009 * i);
        _lock(m, c, z - d * 0.3, d, 0.032, 0.007, FairyTex.chitin, hand);
      }
    }
    return _done('arms', 'body', m);
  }

  // -------------------------------------------------------------- her ears

  MonsterPiece? _ears() {
    final t = switch (s.ears) {
      'deer' => FairyTex.deer,
      'bat' => FairyTex.bat,
      'fin' => FairyTex.fin,
      _ => null,
    };
    if (t == null) return null;
    final m = _m('head')..defaultWeights = {'head': 1};
    final size = s.shape.headSize, head = bind['head']!;
    for (final x in const [1.0, -1.0]) {
      final wide = s.hasHair ? 0.08 : 0.066;
      final base = Vector3(x * wide, head.y + size * 0.45, -0.006);
      // Along it: how far, half as wide, how cupped; then its lean.
      final (long, widths, cup, out, bend) = switch (s.ears) {
        'deer' => (
          0.185,
          const [0.02, 0.04, 0.046, 0.032, 0.0],
          0.021,
          Vector3(x, 0.34, -0.3),
          Vector3(0, -0.05, -0.015),
        ),
        'bat' => (
          0.19,
          const [0.036, 0.062, 0.06, 0.036, 0.0],
          0.026,
          Vector3(x * 0.62, 1, -0.12),
          Vector3(x * 0.03, 0, -0.01),
        ),
        _ => (
          0.14,
          const [0.03, 0.055, 0.075, 0.085, 0.088],
          0.004,
          Vector3(x, 0.14, -0.75),
          Vector3(x * 0.015, 0, 0),
        ),
      };
      final d = out.normalized();
      // (Its edges: one forward and down, one back and up.)
      var across = Vector3(0, 0, 1).cross(d);
      if (across.y < 0) across = across * -1.0;
      across = (across - d * across.dot(d)).normalized();
      final face = d.cross(across).normalized();
      final f = face.z < 0 ? face * -1.0 : face;
      final n = widths.length;
      final rows = [
        for (var i = 0; i < n; i++)
          () {
            final u = (i / (n - 1)) * 1.12 - 0.12;
            final c = base + d * (long * u) + bend * (u * u.abs());
            final w = widths[i], h = cup * (1 - 0.6 * i / (n - 1));
            return [c - across * w + f * (h * 0.4), c - f * h, c + across * w];
          }(),
      ];
      for (var i = 0; i + 1 < n; i++) {
        for (var q = 0; q < 2; q++) {
          final end = widths[i + 1] == 0;
          final p = [
            rows[i][q],
            rows[i][q + 1],
            if (end)
              base + d * long + bend
            else ...[
              rows[i + 1][q + 1],
              rows[i + 1][q],
            ],
          ];
          final ua = i / (n - 1), ub = (i + 1) / (n - 1);
          final uv = [
            t.at(ua, q / 2),
            t.at(ua, (q + 1) / 2),
            if (end)
              t.at(1, 0.5)
            else ...[
              t.at(ub, (q + 1) / 2),
              t.at(ub, q / 2),
            ],
          ];
          final mid =
              p.fold(Vector3.zero(), (a, b) => a + b) / (p.length * 1.0);
          for (final v in const [1.0, -1.0]) {
            m.face(
              [for (final c in p) c * k],
              uv,
              inside: (mid - f * (0.05 * v)) * k,
            );
          }
        }
      }
    }
    return _done('ears', 'head', m);
  }

  // ------------------------------------------------------------- her crown

  MonsterPiece? _crown() {
    if (!const {'moth', 'ram', 'stalks'}.contains(s.crown)) return null;
    final m = _m('head');
    final z = bind['head']!.z, top = s.figure.top, big = s.crownSize;
    for (final (side, x) in _sides) {
      final on = {'feeler$side': 1.0}, skin = {'head': 1.0};
      List<Vector3> path(List<(double, double, double)> at) {
        final (a0, b0, c0) = at.first;
        return [
          for (final (a, b, c) in at)
            Vector3(
              x * (a0 + (a - a0) * big),
              top + b0 + (b - b0) * big,
              z + c0 + (c - c0) * big,
            ),
        ];
      }

      // Her skin drawn up round its foot.
      void root(Vector3 at, Vector3 to, double r) {
        final d = (to - at).normalized();
        _limb(
          m,
          [at - d * 0.008, at + d * 0.018],
          [r * 1.9, r * 1.02],
          6,
          FairyTex.collar,
          (_) => skin,
          // (Soft horns stay her skin for longer.)
          u1: s.crown == 'stalks' ? 0.12 : 1,
        );
      }

      switch (s.crown) {
        case 'moth':
          final p = path(const [
            (0.024, -0.02, 0.07),
            (0.045, 0.05, 0.105),
            (0.085, 0.115, 0.115), //
            (0.135, 0.165, 0.1), (0.19, 0.19, 0.07),
          ]);
          root(p[0], p[1], 0.006);
          _limb(
            m,
            p,
            const [0.0056, 0.005, 0.0042, 0.0032, 0],
            3,
            FairyTex.horn,
            (_) => on,
          );
          final wide = [0.012, 0.036, 0.046, 0.036, 0.008];
          for (var i = 0; i + 1 < p.length; i++) {
            final d = (p[i + 1] - p[i]).normalized();
            final side0 = d.cross(Vector3(0, 0, 1)).normalized();
            final a = side0 * (wide[i] * big), b = side0 * (wide[i + 1] * big);
            final q = [p[i] - a, p[i] + a, p[i + 1] + b, p[i + 1] - b];
            const t = FairyTex.moth;
            final uv = [
              t.at(i / 4, 0), t.at(i / 4, 1), //
              t.at((i + 1) / 4, 1), t.at((i + 1) / 4, 0),
            ];
            final mid = (p[i] + p[i + 1]) / 2;
            for (final v in const [1.0, -1.0]) {
              m.face(
                [for (final c in q) c * k],
                uv,
                inside: (mid - Vector3(0, -0.2, 1) * (0.05 * v)) * k,
                weights: [on, on, on, on],
              );
            }
          }
        case 'ram':
          final p = path(const [
            (0.05, -0.032, 0.035), (0.076, 0.022, 0.008), //
            (0.118, 0.034, -0.045), (0.16, 0.0, -0.068),
            (0.178, -0.042, -0.035), (0.172, -0.044, 0.022),
            (0.168, -0.008, 0.05),
          ]);
          root(p[0], p[1], 0.022);
          _limb(
            m,
            p,
            const [0.026, 0.0275, 0.0255, 0.0215, 0.016, 0.0095, 0],
            5,
            FairyTex.horn,
            (_) => on,
            up: Vector3(1, 0, 0),
          );
        case 'stalks':
          for (final (at, r) in const [
            (
              [
                (0.024, -0.02, 0.06), (0.032, 0.06, 0.1), //
                (0.05, 0.15, 0.105), (0.05, 0.225, 0.15),
              ],
              0.0105,
            ),
            (
              [
                (0.052, -0.035, 0.03), (0.085, 0.03, 0.045), //
                (0.125, 0.09, 0.03), (0.15, 0.15, 0.06),
              ],
              0.009,
            ),
          ]) {
            final p = path(at);
            root(p[0], p[1], r);
            _limb(
              m,
              p,
              [r, r * 0.8, r * 0.62, 0],
              4,
              FairyTex.collar,
              (_) => on,
            );
          }
      }
    }
    return _done(s.crown, 'head', m);
  }

  // -------------------------------------------------------------- her eyes

  MonsterPiece? _eyes() {
    if (s.eyes != 'moon' && s.eyes != 'insect') return null;
    final m = _m('head')..defaultWeights = {'head': 1};
    final insect = s.eyes == 'insect';
    final size = s.shape.headSize;
    for (final x in const [1.0, -1.0]) {
      final (at, look) = s.shape.eye(x);
      final n = insect ? Vector3(x * 0.62, 0.12, 0.78).normalized() : look;
      final wide = (insect ? 0.19 : 0.14) * size;
      final tall = (insect ? 0.225 : 0.14) * size;
      final c = insect
          ? s.shape.fromHead(
              Vector3(
                x *
                    (s.face == 'mantis' ? 0.26 : 0.225) *
                    (s.hasHair ? 0.86 : 1),
                s.hasHair ? 0.575 : 0.615,
                s.hasHair ? 0.48 : 0.4,
              ),
            )
          : at - n * ((s.face == 'skull' ? 0.065 : 0.072) * size);
      var a = Vector3(0, 1, 0) - n * n.y;
      a.normalize();
      // (An insect's lean in over its brow.)
      final b0 = a.cross(n).normalized();
      if (insect) {
        a = (a - b0 * (x * 0.28 * b0.x)).normalized();
      }
      final b = a.cross(n).normalized();
      const sides = 9;
      // (Rings from its rim, in her head, to its middle.)
      final rings = [
        for (final e in const [1.5, 1.0, 0.5])
          [
            for (var j = 0; j < sides; j++)
              c +
                  n * (math.cos(e) * wide * (insect ? 0.95 : 1)) +
                  a * (math.cos(2 * math.pi * j / sides) * math.sin(e) * tall) +
                  b * (math.sin(2 * math.pi * j / sides) * math.sin(e) * wide),
          ],
      ];
      const t = FairyTex.eyeball;
      (double, double) uv(double r, int j) => t.at(
        0.5 + 0.49 * r * math.sin(2 * math.pi * j / sides),
        0.5 - 0.49 * r * math.cos(2 * math.pi * j / sides),
      );
      const out = [1.0, 0.67, 0.34];
      for (var q = 0; q < 3; q++) {
        for (var j = 0; j < sides; j++) {
          final j1 = j + 1 == sides ? 0 : j + 1;
          m.face(
            [
              rings[q][j] * k,
              rings[q][j1] * k,
              if (q == 2)
                (c + n * (wide * (insect ? 0.95 : 1))) * k
              else ...[
                rings[q + 1][j1] * k,
                rings[q + 1][j] * k,
              ],
            ],
            [
              uv(out[q], j),
              uv(out[q], j + 1),
              if (q == 2)
                t.at(0.5, 0.5)
              else ...[
                uv(out[q + 1], j + 1),
                uv(out[q + 1], j),
              ],
            ],
            inside: c * k,
          );
        }
      }
    }
    return _done('eyes', 'head', m);
  }

  // ------------------------------------------------- her nose, her jaws

  MonsterPiece? _mouth() {
    final shape = s.shape, size = shape.headSize;
    final m = _m('head')..defaultWeights = {'head': 1};
    Vector3 on(double x, double y, double out) =>
        shape.onFace(x, y) + Vector3(0, 0, out * size);
    switch (s.face) {
      case 'beast':
        // The bare pad of her nose, set in the end of her muzzle.
        final c = on(0, 0.33, 0);
        const rim = [
          (-0.085, 0.045), (0.0, 0.07), (0.085, 0.045), //
          (0.06, -0.035), (0.0, -0.075), (-0.06, -0.035),
        ];
        List<Vector3> ring(double k, double z) => [
          for (final (x, y) in rim)
            c + Vector3(x * k, y * k, z - 0.5 * x.abs() - 0.5 * y) * size,
        ];
        final a = ring(1.12, -0.03), b = ring(0.82, 0.045);
        const t = FairyTex.nose;
        (double, double) uv(double x, double y) =>
            t.at(0.5 + x * 5, 0.5 - y * 5.6);
        for (var i = 0; i < 6; i++) {
          final j = (i + 1) % 6;
          final (x0, y0) = rim[i];
          final (x1, y1) = rim[j];
          m.face(
            [a[i] * k, a[j] * k, b[j] * k, b[i] * k],
            [
              uv(x0, y0), uv(x1, y1), //
              uv(x1 * 0.75, y1 * 0.75), uv(x0 * 0.75, y0 * 0.75),
            ],
            inside: c * k,
          );
          m.face(
            [b[i] * k, b[j] * k, (c + Vector3(0, 0, 0.055 * size)) * k],
            [
              uv(x0 * 0.75, y0 * 0.75),
              uv(x1 * 0.75, y1 * 0.75),
              t.at(0.5, 0.5),
            ],
            inside: c * k,
          );
        }
      case 'mantis':
        // Two jaws that close sideways, and a feeler beside each.
        final mid = on(0, 0.12, 0);
        for (final x in const [1.0, -1.0]) {
          final all = {'head': 1.0};
          _limb(
            m,
            [
              on(x * 0.09, 0.17, -0.07),
              mid + Vector3(x * 0.15, 0.03, -0.05) * size,
              mid + Vector3(x * 0.13, -0.09, 0.05) * size,
              mid + Vector3(x * 0.015, -0.19, 0.07) * size,
            ],
            [0.045 * size, 0.056 * size, 0.045 * size, 0],
            5,
            FairyTex.chitin,
            (_) => all,
          );
          _limb(
            m,
            [
              on(x * 0.12, 0.17, -0.05),
              mid + Vector3(x * 0.24, -0.02, 0.0) * size,
              mid + Vector3(x * 0.21, -0.2, 0.09) * size,
            ],
            [0.018 * size, 0.014 * size, 0],
            3,
            FairyTex.chitin,
            (_) => all,
          );
        }
    }
    return _done(s.face == 'beast' ? 'nose' : 'jaws', 'head', m);
  }

  // -------------------------------------------------------------- her tail

  MonsterPiece? _tail() {
    if (!s.swayTail) return null;
    final m = _m('body');
    final seat = rig.bind['tail1']! / k;
    _Weights on(double l) {
      final c = _soft(0.3, 0.45, l), b = _soft(0.11, 0.26, l) - c;
      final a = _soft(-0.03, 0.06, l) - b - c;
      return {'body': 1 - a - b - c, 'tail1': a, 'tail2': b, 'tail3': c};
    }

    // Out of the small of her back, down and away.
    final path = [
      for (final (y, z) in const [
        (0.045, 0.04), (0.0, -0.012), (-0.055, -0.075), (-0.12, -0.13), //
        (-0.205, -0.172), (-0.3, -0.2), (-0.395, -0.245), (-0.47, -0.325),
        (-0.5, -0.43),
      ])
        seat + Vector3(0, y, z),
    ];
    final far = <double>[-0.055];
    for (var i = 1; i < path.length; i++) {
      far.add(far.last + (path[i] - path[i - 1]).length);
    }
    final up = Vector3(0, 0.4, -1);
    switch (s.tail) {
      case 'fox':
        _limb(
          m,
          path,
          const [0.02, 0.022, 0.032, 0.05, 0.066, 0.073, 0.067, 0.045, 0],
          5,
          FairyTex.foxTail,
          (i) => on(far[i]),
          up: up,
        );
        // (Locks standing off it, so its outline is fur.)
        for (var i = 4; i < 8; i++) {
          final r = const [0.066, 0.073, 0.067, 0.045][i - 4];
          final d = path[math.min(i + 1, 8)] - path[i - 1];
          for (var q = 0; q < 3; q++) {
            final a = 2 * math.pi * (q + 0.5 * (i % 2)) / 3;
            final o = Vector3(math.cos(a), 0, 0) + up * (math.sin(a) * 0.9);
            _lock(
              m,
              path[i] + o.normalized() * (r * 0.72),
              d,
              o,
              0.1,
              0.03,
              i > 5 ? FairyTex.foxTip : FairyTex.fur,
              on(far[i]),
            );
          }
        }
      case 'newt':
        const wide = [
          0.062, 0.058, 0.045, 0.035, 0.028, 0.021, 0.015, 0.009, 0.0, //
        ];
        _limb(
          m,
          path,
          wide,
          5,
          FairyTex.newt,
          (i) => on(far[i]),
          deep: const [
            0.03, 0.036, 0.036, 0.032, 0.028, 0.023, 0.018, 0.011, 0.0, //
          ],
          up: up,
        );
        // A frill down the top of it, and under its end.
        for (final (v, from) in const [(1.0, 1), (-1.0, 5)]) {
          for (var i = from; i < 8; i++) {
            List<Vector3> edge(int q) {
              final d = (path[math.min(q + 1, 8)] - path[q - 1]).normalized();
              final n = (up - d * up.dot(d)).normalized() * v;
              final h =
                  0.014 +
                  0.05 * math.sin(math.pi * (q - from + 0.4) / (8.6 - from));
              return [
                path[q] + n * (wide[q] * 0.5),
                path[q] + n * (wide[q] * 0.8 + h),
              ];
            }

            final a = edge(i), b = edge(i + 1);
            const t = FairyTex.fin;
            // (Inside the tile's own points: a smooth edge, as a newt's is.)
            final q0 = (i % 4) / 4, q1 = q0 + 0.25;
            for (final n in const [1.0, -1.0]) {
              m.face(
                [a[0] * k, b[0] * k, b[1] * k, a[1] * k],
                [t.at(0, q0), t.at(0, q1), t.at(0.76, q1), t.at(0.76, q0)],
                inside: ((a[0] + b[1]) / 2 + Vector3(n * 0.1, 0, 0)) * k,
                weights: [
                  on(far[i]),
                  on(far[i + 1]),
                  on(far[i + 1]),
                  on(far[i]),
                ],
              );
            }
          }
        }
      default:
        _limb(
          m,
          path.sublist(0, 4),
          const [0.05, 0.042, 0.03, 0.012],
          5,
          FairyTex.feather,
          (i) => on(far[i]),
          deep: const [0.026, 0.027, 0.024, 0.012],
          up: up,
        );
        // Long feathers fanned from it, the middle ones over the others.
        for (final (i, a) in const [-0.62, 0.62, -0.32, 0.32, 0.0].indexed) {
          const t = FairyTex.plume;
          final long = 0.62 - 0.18 * a.abs();
          List<Vector3> at(double u) {
            final l = 0.06 + long * u;
            // (Where the tail's own line is, that far down it.)
            var q = 1;
            while (q < 7 && far[q + 1] < l) {
              q++;
            }
            final f = (l - far[q]) / (far[q + 1] - far[q]);
            final c = path[q] + (path[q + 1] - path[q]) * f;
            final x = math.sin(a) * long * u;
            // (Narrow where it leaves her, broad by its eye.)
            final w =
                0.09 *
                math.sqrt(
                  math.sin(math.pi * (0.03 + 0.93 * math.pow(u, 1.25))),
                );
            final p = c + Vector3(x, -0.1 * a.abs() * u, 0) + up * (0.004 * i);
            // (Laid like a roof, each leaning out from the middle.)
            final b = Vector3(math.cos(a * 1.3), -math.sin(a * 1.3), 0) * w;
            return [p - b, p + b];
          }

          const cuts = [0.0, 0.25, 0.5, 0.78, 1.0];
          for (var q = 0; q < 4; q++) {
            final p = at(cuts[q]), r = at(cuts[q + 1]);
            final wa = on(0.06 + long * cuts[q]);
            final wb = on(0.06 + long * cuts[q + 1]);
            for (final n in const [1.0, -1.0]) {
              m.face(
                [p[0] * k, p[1] * k, r[1] * k, r[0] * k],
                [
                  t.at(cuts[q], 0),
                  t.at(cuts[q], 1),
                  t.at(cuts[q + 1], 1),
                  t.at(cuts[q + 1], 0),
                ],
                inside: ((p[0] + r[1]) / 2 - up * (0.1 * n)) * k,
                weights: [wa, wa, wb, wb],
              );
            }
          }
        }
    }
    return _done('tail', 'body', m);
  }
}
