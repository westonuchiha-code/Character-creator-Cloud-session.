// A leg goes down inside a shoe's shaft (the work boot, the high tops):
// in tights, in socks and bare, on every base, standing and with the
// ankles bent (walking, running, squatting, kneeling):
//  * the shoe is one closed shell that faces outward all round. (The
//    front of the work boot's shaft once faced into the boot on the
//    narrower bases: its collar and tongue were not drawn from outside,
//    and the leg showed over them);
//  * no point of the leg below the shaft's rim lies outside the shoe;
//    how far one does is measured in millimetres to the shoe's surface.
// The same on the exported .glb's own points, read back and played.
//
//   flutter test test/legwear_shoe_fit_test.dart
//     --dart-define=REPORT=true: every measure instead of the limits
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/body.dart' show buildShoe;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases, poseRig;

const _report = bool.fromEnvironment('REPORT');

/// The poses: standing, and moments the ankle bends in.
const _poses = <(String?, double)>[
  (null, 0),
  ('walk', 0.0),
  ('walk', 0.25),
  ('walk', 0.75),
  ('run', 0.3),
  ('run', 0.8),
  ('squatLow', 0.5),
  ('kneel', 0.5),
  ('kneel', 0.98),
];

/// The shoes with a shaft: a collar well over the ankle.
const _shafts = [
  'shoe_work_boot_timber',
  'shoe_platform_hi_quilted',
  'shoe_skate_mid',
];

/// How far out (mm) a leg in tights, or bare, may come with the ankle
/// bent (standing: not at all). A kid's shin is as thick as its shoe, and
/// the shaft reaches the thick of it.
const _bent = 2.5;

/// Those over it, held to what they measure now: on these the shaft
/// comes up to the knee (or close under it), which folds in it.
const _knownBent = {
  'Mini frame, small · shoe_platform_hi_quilted': 36.0,
  'Mini frame · shoe_platform_hi_quilted': 38.0,
  'Mini frame, big · shoe_platform_hi_quilted': 41.0,
  'Extreme sliders, short · shoe_work_boot_timber': 13.0,
  'Extreme sliders, short · shoe_platform_hi_quilted': 106.0,
  'Extreme sliders, short · shoe_skate_mid': 18.5,
};

/// Those out standing, held the same way.
const _knownRest = {'Extreme sliders, short · shoe_platform_hi_quilted': 2.0};

/// Crew socks standing: they are a little thicker than the leg, and a
/// small kid's fill the shaft.
const _socksRest = 2.5;

double _most(String pair, {required bool rest}) =>
    rest ? _knownRest[pair] ?? 0.05 : _knownBent[pair] ?? _bent;

bool _within(TexRect r, double u, double v) =>
    u >= r.x && u <= r.x + r.w && v >= r.y && v <= r.y + r.h;

/// One triangle: its corners as posed.
typedef _Tri = (Vector3, Vector3, Vector3);

/// How a mesh's triangles use the edges they share: how many edges two
/// triangles run along the same way (one of the two is inside out), and
/// how much the mesh holds (below 0: all of it is inside out).
(int, double) _shell(List<_Tri> tris) {
  String key(Vector3 p) =>
      '${(p.x * 2e5).round()},${(p.y * 2e5).round()},${(p.z * 2e5).round()}';
  final runs = <String, int>{};
  var holds = 0.0;
  for (final (a, b, c) in tris) {
    holds += a.dot(b.cross(c)) / 6;
    final k = [key(a), key(b), key(c)];
    if (k.toSet().length < 3) continue;
    for (var i = 0; i < 3; i++) {
      runs.update('${k[i]}>${k[(i + 1) % 3]}', (n) => n + 1, ifAbsent: () => 1);
    }
  }
  return (runs.values.where((n) => n > 1).length, holds);
}

double _toTri(Vector3 p, _Tri t) {
  final (a, b, c) = t;
  final n = (b - a).cross(c - a);
  if (n.length2 > 1e-20) {
    final on = p - n * ((p - a).dot(n) / n.length2);
    bool side(Vector3 u, Vector3 v) => (v - u).cross(on - u).dot(n) >= 0;
    if (side(a, b) && side(b, c) && side(c, a)) return (p - on).length;
  }
  double seg(Vector3 u, Vector3 v) {
    final d = v - u;
    final k = d.length2 < 1e-20 ? 0.0 : ((p - u).dot(d) / d.length2);
    return (p - (u + d * k.clamp(0.0, 1.0).toDouble())).length;
  }

  return math.min(seg(a, b), math.min(seg(b, c), seg(c, a)));
}

/// One foot of a posed character: its shoe, the plate over its opening
/// and the points of the leg (and the sock) going into it.
class _Foot {
  final shoe = <_Tri>[], lid = <_Tri>[], leg = <_Tri>[];

  /// The worst (metres) a point of the leg under the shaft's rim lies
  /// outside the shoe.
  double get outside {
    final up = Vector3.zero(), mid = Vector3.zero();
    for (final (a, b, c) in lid) {
      up.add((b - a).cross(c - a));
      mid.add((a + b + c) / (3.0 * lid.length));
    }
    up.normalize();
    final ex = (lid.first.$1 - mid);
    ex.sub(up * ex.dot(up));
    ex.normalize();
    final ey = up.cross(ex);
    // The rim: how high over the plate's middle it stands, all round.
    final rim = <(double, double)>[
      for (final (a, b, c) in lid)
        for (final p in [a, b, c])
          (math.atan2((p - mid).dot(ey), (p - mid).dot(ex)), (p - mid).dot(up)),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    double rimAt(double a) {
      for (var i = 0; i < rim.length; i++) {
        final (a1, h1) = rim[i];
        if (a1 < a) continue;
        final (a0, h0) = i == 0
            ? (rim.last.$1 - 2 * math.pi, rim.last.$2)
            : rim[i - 1];
        return a1 - a0 < 1e-9 ? h1 : h0 + (h1 - h0) * (a - a0) / (a1 - a0);
      }
      final (a0, h0) = rim.last;
      final (a1, h1) = (rim.first.$1 + 2 * math.pi, rim.first.$2);
      return h0 + (h1 - h0) * (a - a0) / (a1 - a0);
    }

    final all = [...shoe, ...lid];
    bool odd(List<_Tri> tris, Vector3 p, Vector3 way) {
      var n = 0;
      for (final (a, b, c) in tris) {
        final e1 = b - a, e2 = c - a, h = way.cross(e2), det = e1.dot(h);
        if (det.abs() < 1e-14) continue;
        final s = p - a, u = s.dot(h) / det;
        if (u < 0 || u > 1) continue;
        final q = s.cross(e1), v = way.dot(q) / det;
        if (v < 0 || u + v > 1) continue;
        if (e2.dot(q) / det > 0) n++;
      }
      return n.isOdd;
    }

    // (In the closed shoe, any way out will do, but not along its facets;
    // or in its open mouth, over the plate and under the rim: then the
    // shaft's wall is further out.)
    final way = (up + ex * 0.137 + ey * 0.071).normalized();
    bool inside(Vector3 p) {
      if (odd(all, p, way)) return true;
      final d = p - mid;
      final out = (d - up * d.dot(up)).normalized();
      return odd(shoe, p, (out + up * 0.0013).normalized());
    }

    var worst = 0.0;
    for (final (a, b, c) in leg) {
      final long = [
        (b - a).length,
        (c - b).length,
        (a - c).length,
      ].reduce(math.max);
      final n = math.max(1, (long / 0.008).ceil());
      for (var i = 0; i <= n; i++) {
        for (var j = 0; i + j <= n; j++) {
          final p = a + (b - a) * (i / n) + (c - a) * (j / n);
          final d = p - mid;
          final h = d.dot(up);
          if (h > rimAt(math.atan2(d.dot(ey), d.dot(ex))) - 0.0005) continue;
          if (inside(p)) continue;
          var near = double.infinity;
          for (final t in all) {
            near = math.min(near, _toTri(p, t));
          }
          worst = math.max(worst, near);
        }
      }
    }
    return worst;
  }
}

/// The feet of the figure under [root] as it is posed: its skins' body
/// page cut into shoes, legs and socks by their pictures.
List<_Foot> _feet(Node root, FacetSpec s) {
  final feet = [_Foot(), _Foot()];
  root.visit(Matrix4.identity(), (node, world) {
    final skin = node.skin, mesh = node.mesh;
    final part = node.name.split(RegExp('[:_]')).last;
    if (skin == null || mesh == null || (part != 'body' && part != 'hem')) {
      return;
    }
    final p = mesh.positions, uv = mesh.uvs, idx = mesh.indices;
    final bind = skin.bindPositions;
    for (var t = 0; t + 2 < idx.length; t += 3) {
      var u = 0.0, v = 0.0, x = 0.0, y = 0.0;
      final q = <Vector3>[];
      var flat = true;
      for (var k = 0; k < 3; k++) {
        final i = idx[t + k];
        u += uv[i * 2] * Tex.page / 3;
        v += uv[i * 2 + 1] * Tex.page / 3;
        x += bind[i * 3] / 3;
        y += bind[i * 3 + 1] / 3;
        flat =
            flat &&
            (uv[i * 2] - uv[idx[t] * 2]).abs() < 1e-6 &&
            (uv[i * 2 + 1] - uv[idx[t] * 2 + 1]).abs() < 1e-6;
        q.add(
          world.transformed3(Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2])),
        );
      }
      final foot = feet[x > 0 ? 0 : 1];
      final tri = (q[0], q[1], q[2]);
      if (_within(Tex.shoe, u, v)) {
        // (The plate over the opening is one dark texel.)
        (flat && y > s.shoeH * 0.9 ? foot.lid : foot.shoe).add(tri);
      } else if ((_within(Tex.leg, u, v) || _within(Tex.sock, u, v)) &&
          y < s.kneeY) {
        foot.leg.add(tri);
      }
    }
  });
  return feet;
}

/// A shoe built on its own (the left one, as it stands).
List<_Tri> _built(FacetSpec s) {
  final b = FacetBuilder(Tex.page.toDouble());
  buildShoe(b, s, 1);
  final m = b.build().mesh;
  Vector3 at(int c) {
    final i = m.indices[c] * 3;
    return Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]);
  }

  return [
    for (var t = 0; t + 2 < m.indices.length; t += 3)
      (at(t), at(t + 1), at(t + 2)),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every shoe faces outward all round, on every base', () {
    final wrong = <String>[];
    void check(String name, CharacterDesign d) {
      for (final shoe in FacetParts.fitting(PartSlot.shoes, d.body)) {
        for (final bottom in ['skirt_pleated_mini', 'jeans_skinny']) {
          final s = d.copyWith(bottom: bottom, shoes: shoe.id).toSpec();
          final (edges, holds) = _shell(_built(s));
          if (edges > 0 || holds <= 0) {
            wrong.add('$name, $bottom, ${shoe.id}: $edges edges');
          }
        }
      }
    }

    for (final (name, d) in equipBases) {
      check(name, d);
      // (And as narrow and as broad as the sliders go.)
      for (final build in [Proportions.min, Proportions.max]) {
        for (final feet in [-1.0, 1.0]) {
          check(
            '$name, build $build, feet $feet',
            d.copyWith(
              proportions: Proportions(build: build),
              tweaks: BodyTweaks(feet: feet),
            ),
          );
        }
      }
    }
    expect(wrong, isEmpty, reason: wrong.join('\n'));
  });

  test('legs stay inside the shaft, on every base, ankles bent too', () {
    final rows = <String>[];
    for (final (name, d) in equipBases) {
      for (final shoe in _shafts) {
        for (final socks in ['tights_opaque', 'plain', 'socks_crew_white']) {
          final model = FacetModel.build(
            d
                .copyWith(
                  bottom: 'skirt_pleated_mini',
                  shoes: shoe,
                  socks: socks,
                )
                .toSpec(),
          );
          final rig = facetRig(model, skinned: true);
          for (final (move, at) in _poses) {
            // (Crew socks are a tube that does not bend with the shoe:
            // standing only.)
            if (move != null && socks == 'socks_crew_white') continue;
            poseRig(rig, move, at);
            updateSkins(rig.root);
            for (final f in _feet(rig.root, model.spec)) {
              final pair = '$name · $shoe';
              expect(f.lid, isNotEmpty, reason: '$pair: no shaft');
              expect(f.leg, isNotEmpty, reason: pair);
              final mm = f.outside * 1000;
              final most = socks == 'socks_crew_white'
                  ? _socksRest
                  : _most(pair, rest: move == null);
              if (mm > (_report ? 0 : most)) {
                rows.add(
                  '$pair · $socks, ${move ?? 'standing'} $at: '
                  '${mm.toStringAsFixed(1)} mm',
                );
              }
            }
          }
        }
      }
    }
    // ignore: avoid_print
    if (_report) print(rows.join('\n'));
    if (!_report) expect(rows, isEmpty, reason: rows.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the exported .glb has the same shoe round the same legs', () async {
    final rows = <String>[];
    for (final (name, d) in equipBases) {
      for (final shoe in _shafts) {
        final pair = '$name · $shoe';
        final model = FacetModel.build(
          d
              .copyWith(
                bottom: 'skirt_pleated_mini',
                shoes: shoe,
                socks: 'tights_opaque',
              )
              .toSpec(),
        );
        final rig = facetRig(model);
        final moves = {for (final (move, _) in _poses) ?move};
        final glb = exportFacetGlb(
          model,
          clips: [for (final m in moves) bakeGlbClip(m, rig)],
          faces: false,
        );
        final file = await loadGltfModel(glb, name: 'file');
        for (final (move, at) in _poses) {
          if (move != null) {
            final clip = file.animations[move]!;
            clip.apply(clip.duration * at);
          }
          updateSkins(file.node);
          for (final f in _feet(file.node, model.spec)) {
            expect(f.lid, isNotEmpty, reason: '$pair: no shaft');
            expect(f.leg, isNotEmpty, reason: pair);
            if (move == null) {
              final (edges, holds) = _shell([...f.shoe, ...f.lid]);
              if (edges > 0 || holds <= 0) rows.add('$pair: $edges edges');
            }
            final mm = f.outside * 1000;
            if (mm > (_report ? 0 : _most(pair, rest: move == null))) {
              rows.add(
                '$pair, ${move ?? 'standing'} $at: '
                '${mm.toStringAsFixed(1)} mm',
              );
            }
          }
        }
      }
    }
    // ignore: avoid_print
    if (_report) print(rows.join('\n'));
    if (!_report) expect(rows, isEmpty, reason: rows.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
