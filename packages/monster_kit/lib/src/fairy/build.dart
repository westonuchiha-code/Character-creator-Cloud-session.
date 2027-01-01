/// Builds a fairy: the thinned figure in her skin, and her wings, ears,
/// horns, claws, roots, tail and skirt on it, all bent by one skeleton.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show FacetLook, TexRect, facetJoints, facetShade;
import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../mesher.dart';
import '../model.dart';
import 'figure.dart';
import 'grown.dart';
import 'moves.dart';
import 'paint.dart';
import 'rig.dart';
import 'worn.dart';

/// The most triangles a fairy has.
const fairyTriangles = 3199;

MonsterModel buildFairyModel(MonsterDesign design, FacetLook look) {
  var s = FairySpec(design);
  var rig = FairyRig(s);
  var b = _FairyBuilder(s, rig);
  var pieces = b.pieces();
  // With everything on at once she would weigh too much: her own figure
  // then has fewer triangles, never what she wears.
  for (var i = 0; i < 4; i++) {
    final over =
        pieces.fold(0, (n, p) => n + p.mesh.indices.length ~/ 3) -
        fairyTriangles;
    if (over <= 0) break;
    s = FairySpec(
      design,
      bodyTriangles: s.bodyTriangles - ((over + 10) / 60).ceil() * 60,
    );
    rig = FairyRig(s);
    b = _FairyBuilder(s, rig);
    pieces = b.pieces();
  }
  final paint = FairyPaint(s, look);
  final low = _Low(rig, pieces);
  final k = s.k;
  final bind = s.shape.bind;
  final head = bind['head']!;
  final (tipL, _) = b.fingers('L');
  final palm = (bind['handL']! * 0.45 + tipL.first * 0.55) - bind['handL']!;
  final model = MonsterModel(
    design: s.design,
    look: look,
    joints: [
      for (final j in rig.joints) MonsterJoint(j, rig.parent[j], rig.bind[j]!),
    ],
    pieces: pieces,
    page: paint.page,
    pageSize: paint.size,
    glowMap: paint.glowMap,
    cutOut: true,
    clips: [for (final m in fairyMoves) _bake(rig, m, low)],
    attach: [
      MonsterAttach(
        'mouth',
        'head',
        Vector3(0, (s.figure.top - head.y) * 0.16, 0.12) * k,
      ),
      MonsterAttach('core', 'chest', Vector3(0, 0, 0.03) * k),
      MonsterAttach(
        'head_top',
        'head',
        Vector3(0, s.figure.top - head.y, 0) * k,
      ),
      MonsterAttach('feet', 'body', Vector3(0, -rig.bind['body']!.y, 0)),
      for (final (n, side) in const [('L', 1.0), ('R', -1.0)]) ...[
        MonsterAttach(
          'hand_$n',
          'hand$n',
          Vector3(side * palm.x, palm.y, palm.z + 0.02) * k,
        ),
        MonsterAttach(
          'wing_$n',
          'wingTip$n',
          Vector3(side * FairyRig.wingAlong.x, 0.25, FairyRig.wingAlong.z) *
              (0.3 * s.wingSize * k),
        ),
      ],
    ],
    facts: {},
  );
  final (lo, hi) = model.bounds;
  model.facts.addAll({
    'rig': 'fairy',
    'height': hi.y,
    'bodyHeight': s.height,
    'wingspan': hi.x - lo.x,
    'flyHeight': s.flyHeight,
    'floats': true,
    'tail': s.tail,
    'sizeClass': s.height < 0.2 ? 'tiny' : 'small',
    if (s.sheer) 'seeThroughWings': true,
  });
  return model;
}

class _FairyBuilder {
  _FairyBuilder(this.s, this.rig);
  final FairySpec s;
  final FairyRig rig;
  late final f = s.figure;
  double get k => s.k;

  static String _joint(int j) => j == 0 ? 'body' : facetJoints[j];

  List<MonsterPiece> pieces() => [
    _figure('body', _clawed(s.shape.body), FairyTex.body),
    if (s.hasHair) _figure('hair', _hairShape(f.hair!), FairyTex.hair),
    ..._wings(),
    if (s.skirt != 'breeches') _skirt(),
    ?_ears(),
    ?_crown(),
    if (s.hair == 'twigs') _twigs(),
    ?_claws(),
    if (s.legs == 'roots') _roots(),
    ?_tail(),
    ...FairyGrown(s, rig).pieces(),
    ...FairyWorn(s, rig, waist: _waist, reach: _reach, hang: _hang).pieces(),
  ];

  Mesher _m(String joint) =>
      Mesher(rig.bind[joint]!, texels: 1024.0, joint: joint);

  MonsterPiece _done(String name, String joint, Mesher m) =>
      MonsterPiece(name, joint, m.build(), skin: m.skin());

  /// One of the figure's own meshes, tiny, on its place of the page.
  MonsterPiece _figure(String name, FigureMesh m, TexRect r) {
    // (Only the corners still in use.)
    final to = <int, int>{};
    for (final i in m.idx) {
      to.putIfAbsent(i, () => to.length);
    }
    final n = to.length;
    final origin = rig.bind['body']!;
    final pos = Float32List(n * 3), nor = Float32List(n * 3);
    final uv = Float32List(n * 2), colors = Uint32List(n);
    final index = Uint16List(n * 4), weight = Float32List(n * 4);
    to.forEach((i, o) {
      final p = m.at(i) * k - origin, v = m.normal(i);
      pos.setAll(o * 3, [p.x, p.y, p.z]);
      nor.setAll(o * 3, [v.x, v.y, v.z]);
      uv[o * 2] = (r.x + m.uv[i * 2] * r.w) / 1024;
      uv[o * 2 + 1] = (r.y + m.uv[i * 2 + 1] * r.h) / 1024;
      final c = (facetShade(v).clamp(0.0, 1.0) * 255).round();
      colors[o] = 0xFF000000 | c << 16 | c << 8 | c;
      var sum = 0.0;
      for (var q = 0; q < 4; q++) {
        sum += m.weights[i * 4 + q];
      }
      for (var q = 0; q < 4; q++) {
        final j = m.joints[i * 4 + q];
        index[o * 4 + q] = j < facetJoints.length ? j : 0;
        weight[o * 4 + q] = m.weights[i * 4 + q] / sum;
      }
    });
    return MonsterPiece(
      name,
      'body',
      Mesh(
        positions: pos,
        normals: nor,
        uvs: uv,
        colors: colors,
        indices: Uint32List.fromList([for (final i in m.idx) to[i]!]),
        // (Drawn without a depth buffer, hair goes over the head.)
        sortOffsets: name != 'hair'
            ? null
            : Float32List.fromList([
                for (var t = 0; t < m.idx.length; t += 3)
                  ...() {
                    final n =
                        m.normal(m.idx[t]) +
                        m.normal(m.idx[t + 1]) +
                        m.normal(m.idx[t + 2]);
                    return (n * (0.03 * k)).storage;
                  }(),
              ]),
      ),
      skin: MonsterSkin(
        [for (var j = 0; j < facetJoints.length; j++) _joint(j)],
        index,
        weight,
      ),
    );
  }

  // ---------------------------------------------------------------- hands

  static bool _onHand(FigureMesh m, int i, int hand) {
    var w = 0.0;
    for (var q = 0; q < 4; q++) {
      if (m.joints[i * 4 + q] == hand) w += m.weights[i * 4 + q];
    }
    return w > 0.6;
  }

  /// The ends of her fingers on [side], and the way they point.
  (List<Vector3>, Vector3) fingers(String side) {
    final hand = facetJoints.indexOf('hand$side');
    final bind = s.shape.bind, wrist = bind['hand$side']!;
    final d = (wrist - bind['lowerArm$side']!).normalized();
    final m = _clawed(s.shape.body);
    final at =
        <(double, Vector3)>[
          for (final i in m.idx.toSet())
            if (_onHand(m, i, hand)) ((m.at(i) - wrist).dot(d), m.at(i)),
        ]..sort((a, b) {
          final c = b.$1.compareTo(a.$1);
          return c != 0 ? c : a.$2.z.compareTo(b.$2.z);
        });
    final far = at.first.$1;
    final tips = <Vector3>[];
    for (final (l, p) in at) {
      if (l < far - 0.05 || tips.length == 4) break;
      if (tips.every((t) => (t - p).length > 0.0155)) tips.add(p);
    }
    return (tips, d);
  }

  /// With claws her fingers are longer too.
  FigureMesh _clawed(FigureMesh m) {
    if (s.hands != 'claws') return m;
    final pos = List.of(m.pos);
    for (final side in const ['L', 'R']) {
      final hand = facetJoints.indexOf('hand$side');
      final wrist = f.bind['hand$side']!;
      final d = (wrist - f.bind['lowerArm$side']!).normalized();
      for (var i = 0; i < m.count; i++) {
        if (!_onHand(m, i, hand)) continue;
        final l = (m.at(i) - wrist).dot(d);
        final more = math.max(0.0, l - 0.08) * 0.55;
        pos[i * 3] += d.x * more;
        pos[i * 3 + 1] += d.y * more;
        pos[i * 3 + 2] += d.z * more;
      }
    }
    return FigureMesh(pos, m.nor, m.uv, m.joints, m.weights, m.idx);
  }

  MonsterPiece? _claws() {
    final clawed = const {'claws', 'long', 'fur'}.contains(s.hands);
    if (!clawed && s.legs != 'claws') return null;
    final m = _m('body');
    if (clawed) {
      // (A beast's are short and thick.)
      final (long, fat) = s.hands == 'fur' ? (0.7, 1.3) : (1.0, 1.0);
      for (final side in const ['L', 'R']) {
        final (tips, d) = fingers(side);
        m.defaultWeights = {'hand$side': 1};
        for (final t in tips) {
          tubeAlong(
            m,
            [
              (t - d * 0.014) * k,
              (t + d * (0.016 * long)) * k,
              (t + d * (0.05 * long) + Vector3(0, -0.012, 0.006)) * k,
            ],
            [0.0068 * fat * k, 0.0058 * fat * k, 0],
            Vector3(0, 0, 1),
            3,
            FairyTex.claw,
          );
        }
      }
    }
    if (s.legs == 'claws') {
      for (final (side, x) in const [('L', 1.0), ('R', -1.0)]) {
        m.defaultWeights = {'foot$side': 1};
        final a = f.bind['foot$side']!;
        for (final dx in const [-0.024, 0.004, 0.03]) {
          final p = Vector3(a.x + x * dx, 0.017, 0.155 - dx.abs() * 0.5);
          final out = Vector3(x * dx * 0.5, 0, 1).normalized();
          tubeAlong(
            m,
            [
              p * k,
              (p + out * 0.045 + Vector3(0, 0.012, 0)) * k,
              (p + out * 0.095 + Vector3(0, -0.012, 0)) * k,
            ],
            [0.014 * k, 0.011 * k, 0],
            Vector3(0, 1, 0),
            4,
            FairyTex.claw,
          );
        }
        // One at the heel.
        final h = Vector3(a.x, 0.03, -0.045);
        tubeAlong(
          m,
          [
            h * k,
            (h + Vector3(0, 0.012, -0.03)) * k,
            (h + Vector3(0, -0.01, -0.07)) * k,
          ],
          [0.012 * k, 0.009 * k, 0],
          Vector3(0, 1, 0),
          3,
          FairyTex.claw,
        );
      }
    }
    return _done('claws', 'body', m);
  }

  // ----------------------------------------------------------------- hair

  /// Her bob; or drawn down to the middle of her back, evenly or in
  /// rags.
  FigureMesh _hairShape(FigureMesh h) {
    if (s.hair == 'bob') return h;
    final pos = List.of(h.pos), joints = List.of(h.joints);
    final weights = List.of(h.weights);
    final head = f.bind['head']!, neck = f.bind['neck']!;
    final from = head.y + 0.02;
    final ragged = s.hair == 'ragged';
    var foot = double.infinity;
    for (final i in h.idx) {
      foot = math.min(foot, h.pos[i * 3 + 1]);
    }
    for (var i = 0; i < h.count; i++) {
      final p = h.at(i);
      if (p.y > from) continue;
      final t = (from - p.y) / math.max(1e-6, from - foot);
      final behind = ((0.045 - p.z) / 0.1).clamp(0.0, 1.0);
      final a = math.atan2(p.x, p.z);
      final n = (math.sin(a * 23 + 1) + math.sin(a * 13)) / 2;
      final long = ragged
          ? (0.12 + 0.17 * behind) * (1 + 0.65 * n)
          : 0.05 + 0.27 * behind;
      final y = p.y - long * t;
      pos[i * 3 + 1] = y;
      // Over her shoulders, and down close to her back.
      final low = ((neck.y + 0.03 - y) / 0.1).clamp(0.0, 1.0);
      pos[i * 3] = p.x * (1 + 0.3 * low);
      if (behind > 0.4) {
        final back = f.backAt(math.min(y, neck.y)) - 0.02;
        pos[i * 3 + 2] = p.z + (math.min(p.z, back) - p.z) * low;
      } else {
        pos[i * 3 + 2] = p.z + 0.05 * low;
      }
      final w = 0.75 * low;
      for (var q = 0; q < 4; q++) {
        joints[i * 4 + q] = const [4, 2, 0, 0][q];
        weights[i * 4 + q] = [1 - w, w, 0.0, 0.0][q];
      }
    }
    return FigureMesh(pos, h.nor, h.uv, joints, weights, h.idx);
  }

  MonsterPiece _twigs() {
    final m = _m('head')..defaultWeights = {'head': 1};
    final head = f.bind['head']!, top = f.top;
    final mid = Vector3(0, top - 0.085, 0.0);
    for (var i = 0; i < 15; i++) {
      // Round the back of her head and over it, clear of the face.
      final a = (i * 2.399963) % (2 * math.pi) - math.pi;
      final up = 0.15 + 0.85 * ((i * 7 % 15) / 14);
      final back = math.cos(a) > 0.2 ? math.max(up, 0.72) : up;
      final flat = math.sqrt(math.max(0, 1 - back * back));
      final d = Vector3(math.sin(a) * flat, back, math.cos(a) * flat);
      final at = mid + Vector3(d.x * 0.066, d.y * 0.07, d.z * 0.088);
      final long = 0.09 + 0.08 * ((i * 5 % 15) / 14);
      final side = Vector3(d.z, 0.2, -d.x) * (i.isEven ? 0.03 : -0.03);
      final elbow = at + d * (long * 0.5) + side;
      final tip = elbow + d * (long * 0.6) - side * 0.7 + Vector3(0, 0.02, 0);
      tubeAlong(
        m,
        [(at - d * 0.012) * k, elbow * k, tip * k],
        [0.0095 * k, 0.006 * k, 0],
        Vector3(0, 1, 0.1),
        3,
        FairyTex.twig,
      );
      if (i % 3 == 0) {
        _leafCard(m, elbow, d + side * 8, 0.05);
      }
    }
    assert(head.y < top);
    return _done('twigs', 'head', m);
  }

  void _leafCard(Mesher m, Vector3 at, Vector3 out, double long) {
    final d = out.normalized();
    var w = d.cross(Vector3(0, 0, 1));
    if (w.length < 1e-3) w = Vector3(1, 0, 0);
    w = w.normalized() * (long * 0.38);
    final n = d.cross(w).normalized() * 0.001;
    final p = [at + w, at + d * long + w, at + d * long - w, at - w];
    final uv = [
      FairyTex.leaf.at(0, 0),
      FairyTex.leaf.at(1, 0),
      FairyTex.leaf.at(1, 1),
      FairyTex.leaf.at(0, 1),
    ];
    final mid = at + d * (long / 2);
    for (final side in const [1.0, -1.0]) {
      m.face([for (final q in p) q * k], uv, inside: (mid - n * side) * k);
    }
  }

  // ---------------------------------------------------------- ears, crown

  MonsterPiece? _ears() {
    if (!const {'pointed', 'long', 'round'}.contains(s.ears)) return null;
    final m = _m('head')..defaultWeights = {'head': 1};
    final head = f.bind['head']!;
    final size = f.top - head.y;
    final (long, up, tall) = switch (s.ears) {
      'long' => (0.17, 0.42, 0.062),
      'round' => (0.03, 0.2, 0.058),
      _ => (0.075, 0.75, 0.06),
    };
    for (final x in const [1.0, -1.0]) {
      // (On the side of her head; with hair, out through it.)
      final wide = s.hasHair ? 0.082 : 0.069;
      final base = Vector3(x * wide, head.y + size * 0.42, -0.004);
      final out = Vector3(x, up, -0.42).normalized();
      final h = tall / 2;
      List<Vector3> at(double t, double w, double cup) => [
        base + out * (long * t) + Vector3(0, -w, 0.012 * (1 - t)),
        base + out * (long * t) + Vector3(x * -cup * 0.5, 0, -cup),
        base + out * (long * t) + Vector3(0, w, 0.002),
      ];
      final sunk = base - out * 0.02;
      final a = [
        sunk + Vector3(0, -h, 0.01),
        sunk + Vector3(0, 0, -0.012),
        sunk + Vector3(0, h, 0.004),
      ];
      final round = s.ears == 'round';
      final b = at(round ? 0.6 : 0.35, h * (round ? 1.15 : 1.05), 0.014);
      final tip = base + out * long;
      const t = FairyTex.ear;
      for (final face in const [1.0, -1.0]) {
        final n = Vector3(x * 0.3, 0, 1) * (0.05 * face);
        void quad(List<Vector3> p, List<(double, double)> uv) {
          final mid =
              p.fold(Vector3.zero(), (q, v) => q + v) / (p.length * 1.0);
          m.face([for (final v in p) v * k], uv, inside: (mid - n) * k);
        }

        for (var i = 0; i < 2; i++) {
          final v0 = i / 2, v1 = (i + 1) / 2;
          quad(
            [a[i], a[i + 1], b[i + 1], b[i]],
            [t.at(0, v0), t.at(0, v1), t.at(0.4, v1), t.at(0.4, v0)],
          );
          quad(
            [b[i], b[i + 1], tip],
            [t.at(0.4, v0), t.at(0.4, v1), t.at(1, 0.5)],
          );
        }
      }
    }
    return _done('ears', 'head', m);
  }

  MonsterPiece? _crown() {
    if (!const {'feelers', 'bent', 'horns', 'antlers'}.contains(s.crown)) {
      return null;
    }
    final m = _m('head');
    final z = f.bind['head']!.z, top = f.top;
    final big = s.crownSize;
    for (final (side, x) in const [('L', 1.0), ('R', -1.0)]) {
      m.defaultWeights = {'feeler$side': 1};
      void tube(List<(double, double, double)> at, List<double> r, int n) {
        final root = Vector3(at[0].$1, at[0].$2, at[0].$3);
        tubeAlong(
          m,
          [
            for (final (a, b, c) in at)
              Vector3(
                    x * (root.x + (a - root.x) * big),
                    top + root.y + (b - root.y) * big,
                    z + root.z + (c - root.z) * big,
                  ) *
                  k,
          ],
          [for (final v in r) v * k],
          Vector3(0, 0, 1),
          n,
          FairyTex.horn,
          pointed: r.last == 0,
        );
      }

      void knob((double, double, double) root, (double, double, double) p) {
        final (a, b, c) = p;
        knuckleAt(
          m,
          Vector3(
                x * (root.$1 + (a - root.$1) * big),
                top + root.$2 + (b - root.$2) * big,
                z + root.$3 + (c - root.$3) * big,
              ) *
              k,
          Vector3(x, 1, 0.4),
          0.0125 * k,
          FairyTex.knob,
        );
      }

      switch (s.crown) {
        case 'horns':
          tube(
            const [
              (0.042, -0.035, 0.045), (0.06, 0.03, 0.05), //
              (0.098, 0.11, 0.025), (0.108, 0.2, -0.03), (0.075, 0.29, -0.06),
            ],
            const [0.021, 0.0195, 0.0155, 0.0095, 0],
            6,
          );
        case 'antlers':
          tube(
            const [
              (0.036, -0.03, 0.04), (0.06, 0.05, 0.03), //
              (0.12, 0.11, 0.01), (0.135, 0.22, 0.0),
            ],
            const [0.013, 0.0115, 0.009, 0],
            4,
          );
          tube(
            const [
              (0.07, 0.06, 0.028),
              (0.068, 0.11, 0.07),
              (0.075, 0.16, 0.08),
            ],
            const [0.008, 0.006, 0],
            3,
          );
          tube(
            const [(0.12, 0.11, 0.01), (0.175, 0.13, 0.02), (0.2, 0.18, 0.02)],
            const [0.0075, 0.0055, 0],
            3,
          );
        case 'bent':
          // (One snapped over, both crooked.)
          final d = x > 0 ? 0.0 : -0.07;
          final tip = (0.12, 0.13 + d, 0.17);
          tube(
            [
              (0.026, -0.02, 0.06), (0.05, 0.07, 0.085), //
              (0.066, 0.15, 0.07), (0.1, 0.165 + d * 0.3, 0.12), tip,
            ],
            const [0.0062, 0.0055, 0.0062, 0.0046, 0.003],
            3,
          );
          knob((0.026, -0.02, 0.06), tip);
        default:
          const tip = (0.105, 0.23, 0.12);
          tube(
            const [
              (0.026, -0.02, 0.06), (0.035, 0.06, 0.08), //
              (0.055, 0.14, 0.09), (0.08, 0.2, 0.1), tip,
            ],
            const [0.0062, 0.0052, 0.0045, 0.0038, 0.003],
            3,
          );
          knob((0.026, -0.02, 0.06), tip);
      }
    }
    return _done(s.crown == 'horns' ? 'horns' : s.crown, 'head', m);
  }

  // ---------------------------------------------------------------- wings

  List<MonsterPiece> _wings() => [
    for (final (side, x) in const [('L', 1.0), ('R', -1.0)])
      for (final hind in const [false, true]) _wing(side, x, hind),
  ];

  MonsterPiece _wing(String side, double x, bool hind) {
    const n = 5;
    final j = '${hind ? 'hindWing' : 'wing'}$side';
    final tip = '${hind ? 'hindWingTip' : 'wingTip'}$side';
    final (x0, y0, wide) = hind ? fairyHindBox : fairyWingBox;
    final r = hind ? FairyTex.hindWing : FairyTex.wing;
    final m = _m(j);
    final root = rig.bind[j]!, along = FairyRig.wingAlong;
    final size = s.wingSize * k;
    // (Bellied a little, the lower pair a hair behind.)
    Vector3 at(double a, double b) {
      final belly = 0.05 * math.sin(math.pi * (a / 1.05).clamp(0.0, 1.0));
      return root +
          Vector3(
                x * along.x * a,
                b,
                along.z * a + belly - (hind ? 0.012 : 0),
              ) *
              size;
    }

    Map<String, double> weigh(double a) {
      final t = ((a - 0.32) / 0.36).clamp(0.0, 1.0);
      return {j: 1 - t, tip: t};
    }

    bool any(double a0, double a1, double b0, double b1) {
      for (var q = 0; q <= 8; q++) {
        for (var p = 0; p <= 8; p++) {
          final c = fairyWingTexel(
            s,
            a0 + (a1 - a0) * p / 8,
            b0 + (b1 - b0) * q / 8,
            hind: hind,
            shapeOnly: true,
          );
          if (c != 0) return true;
        }
      }
      return false;
    }

    for (var q = 0; q < n; q++) {
      for (var p = 0; p < n; p++) {
        final a0 = x0 + wide * p / n, a1 = x0 + wide * (p + 1) / n;
        final b0 = y0 + wide * q / n, b1 = y0 + wide * (q + 1) / n;
        if (!any(a0, a1, b0, b1)) continue;
        final pts = [at(a0, b0), at(a1, b0), at(a1, b1), at(a0, b1)];
        final uv = [
          for (final (u, v) in [
            (p, n - q),
            (p + 1, n - q),
            (p + 1, n - q - 1),
            (p, n - q - 1),
          ])
            // (A texel in from its neighbours on the page.)
            (r.x + 2 + (r.w - 4) * u / n, r.y + 2 + (r.h - 4) * v / n),
        ];
        final w = [weigh(a0), weigh(a1), weigh(a1), weigh(a0)];
        final mid = (pts[0] + pts[2]) / 2;
        // (See-through, one face is seen from both sides.)
        for (final z in s.sheer ? const [1.0] : const [1.0, -1.0]) {
          m.face(pts, uv, inside: mid - Vector3(0, 0, z * size), weights: w);
        }
      }
    }
    return MonsterPiece(
      'wing_${hind ? 'low_' : ''}$side',
      j,
      m.build(),
      skin: m.skin(),
      clear: s.sheer,
    );
  }

  // ---------------------------------------------------------------- skirt

  /// The trunk's outline at height [y]: half as wide, its front and back.
  (double, double, double) _girth(double y) {
    var w = 0.0, front = 0.0, back = 0.0;
    final m = f.full;
    final arms = {for (var j = 5; j <= 10; j++) j};
    for (var t = 0; t < m.idx.length; t += 3) {
      for (var q = 0; q < 3; q++) {
        final i = m.idx[t + q], o = m.idx[t + (q + 1) % 3];
        if (arms.contains(m.joints[i * 4]) || arms.contains(m.joints[o * 4])) {
          continue;
        }
        final a = m.at(i), b = m.at(o);
        if ((a.y - y) * (b.y - y) > 0 || (a.y - b.y).abs() < 1e-9) continue;
        final p = a + (b - a) * ((y - a.y) / (b.y - a.y));
        w = math.max(w, p.x.abs());
        front = math.max(front, p.z);
        back = math.min(back, p.z);
      }
    }
    return (w, front, back);
  }

  static const _cols = 14;
  late final _leg = f.bind['upperLegL']!.y, _knee = f.bind['lowerLegL']!.y;
  late final _top = (f.bind['body'] ?? f.bind['hips']!).y + 0.045;
  late final _wide = _girth(_leg);

  /// How long her skirt is (1: to her knee) in front and behind, how wide
  /// at its foot, and how it goes out on its way down.
  late final (double, double, double, double Function(double)) _cut =
      switch (s.skirt) {
        'petal' => (0.6, 0.6, 1.5, (t) => t),
        'rags' => (0.8, 0.8, 1.42, (t) => t),
        'leaves' => (0.52, 0.52, 1.3, (t) => t),
        'moss' => (0.74, 0.86, 1.34, (t) => t),
        // (A puff.)
        'web' => (0.52, 0.6, 1.95, (t) => math.pow(t, 0.55).toDouble()),
        // (Short in front, long behind.)
        'plumes' => (0.46, 1.3, 1.5, (t) => t),
        'patch' => (0.72, 0.78, 1.62, (t) => t),
        'plates' => (0.5, 0.56, 1.42, (t) => math.pow(t, 0.7).toDouble()),
        // (A dome, turning in again at its rim.)
        'cap' => (0.34, 0.34, 1.62, (t) => math.sin(t * 2.0) / 0.95),
        'train' => (0.95, 1.95, 1.26, (t) => t),
        // (Narrow, then curling out at its foot.)
        'bell' => (
          0.62,
          0.66,
          1.62,
          (t) => 0.55 * math.sin(t * 1.9) + 0.5 * t * t * t,
        ),
        'breeches' => (0.6, 0.6, 1.04, (t) => t),
        _ => (0.95, 0.95, 1.2, (t) => t),
      };

  /// Her outline under her skirt, [t] of the way down it, [ease] off her;
  /// from behind, round by her right, and back.
  List<Vector3> _round(double t, double ease) {
    final (long, tail, flare, way) = _cut;
    final foot = _leg - (_leg - _knee) * long;
    final y = _top + (foot - _top) * t;
    var (w, front, back) = _girth(math.max(y, _leg));
    if (y < _leg) (w, front, back) = _wide;
    final out = 1 + (flare - 1) * way(t);
    // (An animal's thighs go forward, and wider.)
    final (on, more) = s.shape.underSkirt(y);
    w *= more;
    final mid = (front + back) / 2 + on * 0.3;
    final deep = (front - back) / 2;
    final ring = [
      for (var i = 0; i <= _cols; i++)
        () {
          final a = 2 * math.pi * i / _cols - math.pi;
          final wave = 1 + 0.07 * t * (i.isEven ? 1 : -1);
          double sq(double v) => v.sign * math.pow(v.abs(), 0.86);
          final behind = tail == long
              ? 0.0
              : math.pow(0.5 - 0.5 * math.cos(a), 1.6) * (tail - long);
          return Vector3(
            sq(math.sin(a)) * (w + ease) * out * (i == _cols ? 1 : wave),
            y - (_leg - _knee) * behind * t,
            mid + sq(math.cos(a)) * (deep + ease) * out - 0.05 * behind * t,
          );
        }(),
    ];
    ring[_cols] = ring[0].clone();
    return ring;
  }

  /// Her outline at her belt, [down] from the top of her skirt.
  List<Vector3> _waist(double down, double ease) {
    final foot = _leg - (_leg - _knee) * _cut.$1;
    final t = s.skirt == 'breeches' ? 0.0 : down / (_top - foot);
    final r = _round(
      math.max(0, t),
      (s.skirt == 'breeches' ? 0.002 : 0.009) + ease,
    );
    return [for (final p in r) Vector3(p.x, _top - down, p.z)];
  }

  static const _shares = [0.0, 0.3, 0.62, 1.0];

  /// Her skirt's rows of corners (in breeches: her own outline there).
  late final _rings = [
    for (final t in _shares)
      _round(t, s.skirt == 'breeches' ? 0.004 : 0.009 + 0.012 * t),
  ];

  /// How far out her skirt is from the middle of her waist the way [a]
  /// (0 in front, her left a quarter turn on) at height [y]; and how that
  /// place of it follows her legs.
  (double, Map<String, double>) _reach(double a, double y) {
    final cz = (_rings[0][0].z + _rings[0][_cols ~/ 2].z) / 2;
    final dx = math.sin(a), dz = math.cos(a);
    // (Each column where it is at that height; below its foot, as there.)
    (Vector3, Map<String, double>) on(int i) {
      for (var q = 0; q + 1 < _rings.length; q++) {
        final p = _rings[q][i], o = _rings[q + 1][i];
        if (y > p.y) return (p, _hang(p));
        if (y < o.y) continue;
        final t = (p.y - y) / (p.y - o.y);
        return (p + (o - p) * t, _mixed(_hang(p), _hang(o), t));
      }
      return (_rings.last[i], _hang(_rings.last[i]));
    }

    var far = 0.0;
    var hang = const {'body': 1.0};
    final at = [for (var i = 0; i <= _cols; i++) on(i)];
    for (var i = 0; i < _cols; i++) {
      final (p, pw) = at[i];
      final (o, ow) = at[i + 1];
      final s0 = p.x * dz - (p.z - cz) * dx, s1 = o.x * dz - (o.z - cz) * dx;
      if (s0 * s1 > 0 || (s0 - s1).abs() < 1e-12) continue;
      final v = s0 / (s0 - s1);
      final q = p + (o - p) * v;
      final r = q.x * dx + (q.z - cz) * dz;
      if (r > far) (far, hang) = (r, _mixed(pw, ow, v));
    }
    return (far, hang);
  }

  static Map<String, double> _mixed(
    Map<String, double> a,
    Map<String, double> b,
    double t,
  ) => {for (final e in a.entries) e.key: e.value + (b[e.key]! - e.value) * t};

  /// How a place on her skirt follows her legs.
  Map<String, double> _hang(Vector3 p) {
    final t = ((_leg + 0.02 - p.y) / 0.2).clamp(0.0, 1.0) * 0.9;
    final l = (0.5 + p.x / 0.2).clamp(0.0, 1.0);
    return {'body': 1 - t, 'upperLegL': t * l, 'upperLegR': t * (1 - l)};
  }

  MonsterPiece _skirt() {
    final m = _m('body');
    const cols = _cols;
    const shares = _shares;
    final rings = _rings;
    final (_, f1, b1) = _wide;
    const r = FairyTex.skirt;
    for (var q = 0; q + 1 < rings.length; q++) {
      for (var i = 0; i < cols; i++) {
        final p = [
          rings[q][i],
          rings[q][i + 1],
          rings[q + 1][i + 1],
          rings[q + 1][i],
        ];
        final uv = [
          for (final (u, v) in [
            (i, shares[q]),
            (i + 1, shares[q]),
            (i + 1, shares[q + 1]),
            (i, shares[q + 1]),
          ])
            (r.x + 2 + (r.w - 4) * u / cols, r.y + 2 + (r.h - 4) * v),
        ];
        final mid = p.fold(Vector3.zero(), (a, b) => a + b) / 4;
        final axis = Vector3(0, mid.y, (f1 + b1) / 2);
        for (final inside in [axis, mid + (mid - axis)]) {
          m.face(
            [for (final v in p) v * k],
            uv,
            inside: inside * k,
            weights: [for (final v in p) _hang(v)],
          );
        }
      }
    }
    return _done('skirt', 'body', m);
  }

  // -------------------------------------------------------- roots and tail

  MonsterPiece _roots() {
    final m = _m('body');
    for (final (side, x) in const [('L', 1.0), ('R', -1.0)]) {
      m.defaultWeights = {'foot$side': 1};
      final a = f.bind['foot$side']!;
      for (final (dx, dz, long) in const [
        (-0.018, 0.13, 0.15), (0.012, 0.15, 0.2), (0.034, 0.11, 0.13), //
        (0.03, -0.03, 0.12), (-0.012, -0.045, 0.16),
      ]) {
        final p = Vector3(a.x + x * dx, 0.03, dz);
        final d = Vector3(x * dx * 9, 0, dz > 0 ? 1.0 : -1.0).normalized();
        tubeAlong(
          m,
          [
            (p - d * 0.02) * k,
            (p + d * (long * 0.4) + Vector3(0, 0.004, 0)) * k,
            (p + d * long + Vector3(x * 0.02, -0.024, 0)) * k,
          ],
          [0.017 * k, 0.011 * k, 0],
          Vector3(0, 1, 0),
          4,
          FairyTex.root,
        );
      }
      // Strands climbing from the ankle to the knee.
      m.defaultWeights = {'lowerLeg$side': 1};
      final kn = f.bind['lowerLeg$side']!;
      for (final a0 in const [0.6, 3.4]) {
        Vector3 on(double t, double out) {
          final c = kn + (a - kn) * t;
          final g = a0 + t * 2.4;
          final rr = 0.05 - 0.016 * t + out;
          return Vector3(
            c.x + x * math.sin(g) * rr,
            c.y,
            c.z - 0.012 + math.cos(g) * rr,
          );
        }

        tubeAlong(
          m,
          [
            on(0.95, 0) * k,
            on(0.6, 0.004) * k,
            on(0.25, 0.008) * k,
            on(-0.1, 0.045) * k,
          ],
          [0.013 * k, 0.012 * k, 0.009 * k, 0],
          Vector3(0, 0, 1),
          3,
          FairyTex.root,
        );
      }
    }
    return _done('roots', 'body', m);
  }

  MonsterPiece? _tail() {
    if (s.tail != 'lion' && s.tail != 'whip') return null;
    final m = _m('body');
    final a = rig.bind['tail1']! / k;
    final path = [
      a + Vector3(0, 0.02, 0.03),
      a + Vector3(0, -0.05, -0.08),
      a + Vector3(0, -0.12, -0.14),
      a + Vector3(0, -0.22, -0.17),
      a + Vector3(0, -0.3, -0.2),
      a + Vector3(0, -0.4, -0.27),
      a + Vector3(0, -0.45, -0.37),
    ];
    final whip = s.tail == 'whip';
    final radii = whip
        ? [0.026, 0.021, 0.017, 0.014, 0.011, 0.007, 0.0]
        : [0.017, 0.0135, 0.012, 0.011, 0.01, 0.009, 0.007];
    final joints = ['body', 'tail1', 'tail2', 'tail2', 'tail3', 'tail3'];
    for (var i = 0; i + 1 < path.length; i++) {
      // (Piece by piece, each ring on its own joint, so it bends.)
      _ringed(m, path, radii, i, joints);
    }
    m.defaultWeights = {'tail3': 1};
    final d = (path[6] - path[5]).normalized();
    final end = path[6];
    if (whip) {
      // A spade of a barb.
      for (final z in const [1.0, -1.0]) {
        m.face(
          [
            (end - d * 0.02) * k,
            (end + d * 0.02 + Vector3(0.045, 0, 0)) * k,
            (end + d * 0.1) * k,
            (end + d * 0.02 - Vector3(0.045, 0, 0)) * k,
          ],
          [
            FairyTex.claw.at(0, 0.5),
            FairyTex.claw.at(0.4, 0),
            FairyTex.claw.at(1, 0.5),
            FairyTex.claw.at(0.4, 1),
          ],
          inside: (end + d * 0.04 + Vector3(0, z * 0.05, 0)) * k,
        );
      }
    } else {
      tubeAlong(
        m,
        [
          (end - d * 0.03) * k,
          (end + d * 0.03) * k,
          (end + d * 0.08 + Vector3(0, 0.01, 0)) * k,
          (end + d * 0.17 + Vector3(0, 0.05, 0)) * k,
        ],
        [0.009 * k, 0.034 * k, 0.03 * k, 0],
        Vector3(0, 1, 0),
        5,
        FairyTex.tuft,
      );
    }
    return _done('tail', 'body', m);
  }

  void _ringed(
    Mesher m,
    List<Vector3> path,
    List<double> r,
    int i,
    List<String> joints,
  ) {
    List<Vector3> ring(int q) {
      final d =
          (path[math.min(q + 1, path.length - 1)] - path[math.max(q - 1, 0)])
              .normalized();
      final x = Vector3(1, 0, 0), y = d.cross(x).normalized();
      return [
        for (var j = 0; j < 4; j++)
          path[q] +
              x * (math.cos(j * math.pi / 2) * r[q]) +
              y * (math.sin(j * math.pi / 2) * r[q]),
      ];
    }

    Map<String, double> on(int q) => {joints[math.min(q, 5)]: 1.0};
    final a = ring(i), b = ring(i + 1);
    final n = path.length - 1;
    const t = FairyTex.tail;
    final point = r[i + 1] == 0;
    for (var j = 0; j < 4; j++) {
      final j1 = (j + 1) % 4;
      m.face(
        [a[j] * k, a[j1] * k, b[j1] * k, if (!point) b[j] * k],
        [
          t.at(i / n, j / 4),
          t.at(i / n, (j + 1) / 4),
          t.at((i + 1) / n, (j + 1) / 4),
          if (!point) t.at((i + 1) / n, j / 4),
        ],
        inside: (path[i] + path[i + 1]) / 2 * k,
        weights: [on(i), on(i), on(i + 1), if (!point) on(i + 1)],
      );
    }
  }
}

/// Every corner of her, to find her lowest point in a pose.
class _Low {
  _Low(FairyRig rig, List<MonsterPiece> pieces) {
    for (final p in pieces) {
      final at = rig.bind[p.joint]!, skin = p.skin!;
      final pos = p.mesh.positions;
      final seen = <(int, int, int)>{};
      for (var i = 0; i < pos.length ~/ 3; i++) {
        final v = Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]) + at;
        if (!seen.add((
          (v.x * 1e5).round(),
          (v.y * 1e5).round(),
          (v.z * 1e5).round(),
        ))) {
          continue;
        }
        points.add([
          for (var q = 0; q < 4; q++)
            if (skin.weight[i * 4 + q] > 0)
              (
                skin.joints[skin.index[i * 4 + q]],
                v - rig.bind[skin.joints[skin.index[i * 4 + q]]]!,
                skin.weight[i * 4 + q],
              ),
        ]);
      }
    }
  }
  final points = <List<(String, Vector3, double)>>[];

  double of(Map<String, Matrix4> world) {
    final rows = {
      for (final e in world.entries)
        e.key: [for (var c = 0; c < 4; c++) e.value.entry(1, c)],
    };
    var lo = double.infinity;
    for (final p in points) {
      var y = 0.0;
      for (final (j, v, w) in p) {
        final m = rows[j]!;
        y += (m[0] * v.x + m[1] * v.y + m[2] * v.z + m[3]) * w;
      }
      lo = math.min(lo, y);
    }
    return lo;
  }
}

MonsterClip _bake(FairyRig rig, FairyMove mv, _Low low) {
  final s = rig.spec;
  final n = (mv.duration * monsterClipFps).round();
  final times = Float32List(n + 1);
  final place = Float32List((n + 1) * 3);
  final rot = {for (final j in rig.joints) j: Float32List((n + 1) * 4)};
  final last = <String, Quaternion>{};
  final over = mv.id == 'hit' ? List.filled(n + 1, 0.0) : null;
  for (var i = 0; i <= n; i++) {
    final t = mv.duration * i / n;
    times[i] = t;
    final pose = mv.pose(mv.loop && i == n ? 0 : t);
    if (s.swayTail) _wave(pose, mv, t, s.tail == 'plume');
    _clearSkirt(pose, s.armRoom);
    // Never through the ground; on it when she lies there.
    if (mv.id == 'ko') {
      final lo = low.of(rig.world(pose)) - 0.002 * s.height;
      if (lo < 0 || (mv.grounded?.call(t / mv.duration) ?? false)) {
        pose.at.y -= lo / s.height;
      }
    }
    over?[i] = low.of(rig.world(pose)) / s.height;
    final (at, turns) = rig.local(pose);
    place.setAll(i * 3, [at.x, at.y, at.z]);
    for (final j in rig.joints) {
      final q = turns[j] ?? Quaternion.identity();
      final p = last[j];
      if (p != null && p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w < 0) {
        q.setValues(-q.x, -q.y, -q.z, -q.w);
      }
      last[j] = q;
      rot[j]!.setAll(i * 4, [q.x, q.y, q.z, q.w]);
    }
  }
  if (over != null) _keepOff(over, place, s.height);
  return MonsterClip(
    id: mv.id,
    label: mv.label,
    duration: mv.duration,
    loop: mv.loop,
    group: mv.group,
    times: times,
    rotations: rot,
    rootPlace: place,
    events: [
      for (final (share, what, at) in mv.events)
        (share * mv.duration, what, at),
    ],
    effects: mv.worn(s),
    // (She flies about four of her heights a second.)
    rootSpeed: mv.id == 'fly' ? 4.2 * s.height : null,
  );
}

/// Tumbling over in the air, one with short legs and big wings would
/// sweep the ground with them: she goes up by what that needs, easing in
/// and out ([over]: her lowest point at each key, in her heights).
void _keepOff(List<double> over, Float32List place, double height) {
  const room = 0.06;
  final n = over.length - 1;
  final first = over.indexWhere((o) => o < room);
  if (first <= 0) return;
  final end = over.lastIndexWhere((o) => o < room);
  final up = (room - over.reduce(math.min)) * height;
  for (var i = 0; i <= n; i++) {
    final t = i < first
        ? i / first
        : i > end
        ? (n - i) / (n - end)
        : 1.0;
    place[i * 3 + 1] += up * t * t * (3 - 2 * t);
  }
}

/// Arms hanging down by her sides hang [room] further out (radians), the
/// less the higher or further forward they are held.
void _clearSkirt(FairyPose p, double room) {
  if (room == 0) return;
  FairyArm out(FairyArm a) {
    double fade(double v, double from, double to) {
      final t = ((v - from) / (to - from)).clamp(0.0, 1.0);
      return 1 - t * t * (3 - 2 * t);
    }

    final on = fade(a.out, 0.24, 0.9) * fade(a.fwd, 0.4, 0.9);
    return FairyArm(
      out: a.out + room * on,
      fwd: a.fwd,
      twist: a.twist,
      elbow: a.elbow,
      wrist: a.wrist,
      palm: a.palm,
      open: a.open,
    );
  }

  p.left = out(p.left);
  p.right = out(p.right);
}

/// Her new tails swing in every move: a wave running down them, in whole
/// turns (so every move starts and ends where the battle hover does), and
/// dying away as she falls.
const _lift = 0.16;

void _wave(FairyPose p, FairyMove mv, double t, bool fan) {
  final x = t / mv.duration;
  final turns = math.max(1, (mv.duration / 1.1).round());
  final a = 2 * math.pi * turns * x;
  // (A fan trails up behind her as she drops, and never props her up.)
  if (fan && mv.id == 'ko') {
    final up = (x / 0.5).clamp(0.0, 1.0);
    p.tailCurl += _lift * up * up * (3 - 2 * up);
  }
  final big = mv.id == 'ko' ? ((0.82 - x) / 0.4).clamp(0.0, 1.0) : 1.0;
  p.tailWave = [
    for (var i = 0; i < 3; i++) (0.14 + 0.07 * i) * big * math.sin(a - 0.8 * i),
  ];
}
