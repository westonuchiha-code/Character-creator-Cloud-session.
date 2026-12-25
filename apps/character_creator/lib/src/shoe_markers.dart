// Shoe markers: whether a character's shoes take its legs, written into
// its .glb (extras `shoeMarkers`; EXPORTS.md, Shoe markers) so a game can
// choose. Nothing is refused: a shoe whose collar or shaft the shin
// stands out of, standing or with the ankles bent, is marked.
//
// Measured on the shoe and the leg as they are built for that body and
// its sliders, never from a list, with the test's own ruler
// (legwear_shoe_fit_test reads it from here).
import 'dart:math' as math;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';

import 'glb_moves.dart' show facetRig;
import 'moves/moves.dart';

/// The poses: standing, and moments the ankle bends in.
const shoeMarkerPoses = <(String?, double)>[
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

/// When (seconds) pose [at] of [move] is measured for the markers: at the
/// nearest of the clip's own frames, so an exported clip has that pose
/// exactly.
double shoePoseTime(String move, double at) =>
    (moveById(move)!.duration * at * 30).round() / 30;

bool _within(TexRect r, double u, double v) =>
    u >= r.x && u <= r.x + r.w && v >= r.y && v <= r.y + r.h;

/// One triangle: its corners as posed.
typedef ShoeTri = (Vector3, Vector3, Vector3);

double _toTri(Vector3 p, ShoeTri t) {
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
class ShoeFoot {
  final shoe = <ShoeTri>[], lid = <ShoeTri>[], leg = <ShoeTri>[];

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
    bool odd(List<ShoeTri> tris, Vector3 p, Vector3 way) {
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
List<ShoeFoot> shoeFeet(Node root, FacetSpec s) {
  final feet = [ShoeFoot(), ShoeFoot()];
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

/// Standing, a leg out of its shoe by up to this much (mm) is nothing;
/// with the ankles bent, by up to [shoeBentClearMm]; up to
/// [shoeYellowMm], yellow; more, red (the fit markers' own cut-off).
const shoeClearMm = 0.5, shoeBentClearMm = 2.5, shoeYellowMm = 10.0;

/// How far (mm, the most of both feet) the bare legs of [d] stand out of
/// its shoes, at each of [shoeMarkerPoses]. Empty: shoes with no collar
/// round the leg (bare feet, low heels).
List<double> legOutOfShoe(CharacterDesign d) {
  // (Bare legs: trousers go over a shoe and are no measure of it.)
  final model = FacetModel.build(
    d.copyWith(bottom: 'skirt_pleated_mini', socks: 'plain').toSpec(),
  );
  final rig = facetRig(model, skinned: true);
  final out = <double>[];
  for (final (move, at) in shoeMarkerPoses) {
    restPose(rig);
    if (move != null) {
      buildClip(moveById(move)!, rig).apply(shoePoseTime(move, at));
    }
    updateSkins(rig.root);
    final feet = shoeFeet(rig.root, model.spec);
    if (feet.any((f) => f.lid.isEmpty)) return const [];
    out.add(feet.fold(0.0, (m, f) => math.max(m, f.outside)) * 1000);
  }
  return out;
}

/// Whether what [d] wears on its legs comes down over its shoes' collars
/// (a hem too wide to go into them lies on the shoe), so neither the
/// collar nor the shin shows.
bool _covered(CharacterDesign d) {
  final worn = d.toSpec();
  if (worn.bareShin) return false;
  final bare = d.copyWith(bottom: 'skirt_pleated_mini').toSpec().leg;
  double bareAt(double t) {
    for (var i = 0; i + 1 < bare.length; i++) {
      final a = bare[i], c = bare[i + 1];
      if (c.t - a.t < 1e-9 || t < a.t || t > c.t) continue;
      return a.rx + (c.rx - a.rx) * (t - a.t) / (c.t - a.t);
    }
    return bare.last.rx;
  }

  return worn.leg.any(
    (r) =>
        r.t >= shortHemFrom &&
        r.rx > narrowLeg * worn.footW / 2 &&
        // (cloth, not the leg itself)
        r.rx > 1.15 * bareAt(r.t),
  );
}

/// The file extras that say where the shins of [d] stand out of its shoes
/// (`shoeMarkers`; nothing where the shoes take them, standing and with
/// the ankles bent).
Map<String, Object?> shoeMarkers(CharacterDesign d) {
  final out = legOutOfShoe(d);
  if (out.isEmpty) return const {};
  // (The most of each move's poses, and when.)
  final worst = <String?, (double, double)>{};
  for (final (i, (move, at)) in shoeMarkerPoses.indexed) {
    if (out[i] <= (move == null ? shoeClearMm : shoeBentClearMm)) continue;
    if (out[i] > (worst[move]?.$1 ?? 0)) worst[move] = (out[i], at);
  }
  if (worst.isEmpty) return const {};
  final covered = _covered(d);
  final label = FacetParts.shoes(d.shoes)!.label;
  Map<String, Object?> conflict(String? move, (double, double) w) {
    final mm = math.max(1, w.$1.round());
    return {
      'code': 'shinOutOfShoe',
      'level': w.$1 > shoeYellowMm && !covered ? 'red' : 'yellow',
      'part': 'shins',
      'into': 'shoes',
      'mm': mm,
      if (move != null)
        'time': (shoePoseTime(move, w.$2) * 1000).round() / 1000,
      'says':
          'the shins stand $mm mm out of the shoes ($label)'
          '${move == null ? '' : ' with the ankles bent'}'
          '${covered ? ', hidden under the hems' : ''}',
    };
  }

  Map<String, Object?> marked(String? move) {
    final c = worst[move] == null ? null : conflict(move, worst[move]!);
    return {
      'marker': c?['level'] ?? 'green',
      'conflicts': [?c],
    };
  }

  return {
    'shoeMarkers': {
      'version': 'shoe-markers/1',
      'blocks': false,
      'about':
          'Whether the shoes take the shins, standing (marker, conflicts) '
          'and with the ankles bent (moves): green, they do; yellow, the '
          'shin stands out of the shoe a little, or the hems hide it; red, '
          'it clearly shows. A checked move not in moves is green (out '
          'by bentClearMm at most). Nothing is refused.',
      'cutoffs': {
        'clearMm': shoeClearMm,
        'bentClearMm': shoeBentClearMm,
        'yellowMm': shoeYellowMm,
      },
      'shoe': d.shoes,
      'covered': covered,
      ...marked(null),
      'checked': [
        ...{for (final (move, _) in shoeMarkerPoses) ?move},
      ],
      'moves': {for (final move in worst.keys) ?move: marked(move)},
    },
  };
}
