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

/// How often [way] from [p] goes through [tris] is odd: in a closed shape,
/// [p] is inside it.
bool _odd(List<ShoeTri> tris, Vector3 p, Vector3 way) {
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

/// Whether two triangles go through each other.
bool _cross(ShoeTri p, ShoeTri q) {
  bool cuts(ShoeTri t, Vector3 from, Vector3 to) {
    final (a, b, c) = t;
    final way = to - from, e1 = b - a, e2 = c - a, h = way.cross(e2);
    final det = e1.dot(h);
    if (det.abs() < 1e-16) return false;
    final s = from - a, u = s.dot(h) / det;
    if (u < 0 || u > 1) return false;
    final r = s.cross(e1), v = way.dot(r) / det;
    if (v < 0 || u + v > 1) return false;
    final k = e2.dot(r) / det;
    return k > 0 && k < 1;
  }

  bool any(ShoeTri t, ShoeTri o) =>
      cuts(t, o.$1, o.$2) || cuts(t, o.$2, o.$3) || cuts(t, o.$3, o.$1);
  return any(p, q) || any(q, p);
}

/// Points over triangle [t], 8 mm apart at most.
Iterable<Vector3> _over(ShoeTri t) sync* {
  final (a, b, c) = t;
  final long = [
    (b - a).length,
    (c - b).length,
    (a - c).length,
  ].reduce(math.max);
  final n = math.max(1, (long / 0.008).ceil());
  for (var i = 0; i <= n; i++) {
    for (var j = 0; i + j <= n; j++) {
      yield a + (b - a) * (i / n) + (c - a) * (j / n);
    }
  }
}

/// One foot of a posed character: its shoe, the plate over its opening
/// and the points of the leg (and the sock) going into it.
class ShoeFoot {
  final shoe = <ShoeTri>[], lid = <ShoeTri>[], leg = <ShoeTri>[];

  /// What is worn on the shin and ends over the shoe (the plate of
  /// greaves; see [shoeFeet]).
  final over = <ShoeTri>[];

  /// The deepest (metres) what ends over the shoe sinks through its wall.
  /// (In the open mouth it is not through anything.)
  double get sunk {
    final all = [...shoe, ...lid], way = Vector3(0.137, 0.985, 0.071);
    var worst = 0.0;
    for (final t in over) {
      if (!shoe.any((w) => _cross(t, w))) continue;
      for (final p in _over(t)) {
        if (!_odd(all, p, way)) continue;
        worst = math.max(
          worst,
          all.fold(double.infinity, (m, t) => math.min(m, _toTri(p, t))),
        );
      }
    }
    return worst;
  }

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
    // (In the closed shoe, any way out will do, but not along its facets;
    // or in its open mouth, over the plate and under the rim: then the
    // shaft's wall is further out.)
    final way = (up + ex * 0.137 + ey * 0.071).normalized();
    bool inside(Vector3 p) {
      if (_odd(all, p, way)) return true;
      final d = p - mid;
      final out = (d - up * d.dot(up)).normalized();
      return _odd(shoe, p, (out + up * 0.0013).normalized());
    }

    var worst = 0.0;
    for (final t in leg) {
      for (final p in _over(t)) {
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
    return worst;
  }
}

/// The feet of the figure under [root] as it is posed: its skins' body
/// page cut into shoes, legs and socks by their pictures. ([socksUnder]:
/// the socks' triangles that do not reach under this height, standing, are
/// [ShoeFoot.over] the shoe instead.)
List<ShoeFoot> shoeFeet(
  Node root,
  FacetSpec s, {
  double socksUnder = double.infinity,
}) {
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
      var flat = true, low = double.infinity;
      for (var k = 0; k < 3; k++) {
        final i = idx[t + k];
        low = math.min(low, bind[i * 3 + 1]);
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
      } else if (y < s.kneeY && _within(Tex.sock, u, v)) {
        (low < socksUnder ? foot.leg : foot.over).add(tri);
      } else if (y < s.kneeY && _within(Tex.leg, u, v)) {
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

/// What is still nothing in [move] (null: standing).
double shoeClearOf(String? move) =>
    move == null ? shoeClearMm : shoeBentClearMm;

/// [d]'s legs and shoes in each of [shoeMarkerPoses], measured by [mm] (the
/// most of both feet). Empty: shoes with no collar round the leg (bare
/// feet, low heels).
List<double> _posed(CharacterDesign d, double Function(ShoeFoot foot) mm) {
  // (Bare legs: trousers go over a shoe and are no measure of it.)
  final model = FacetModel.build(
    d.copyWith(bottom: 'skirt_pleated_mini').toSpec(),
  );
  final rig = facetRig(model, skinned: true);
  final out = <double>[];
  for (final (move, at) in shoeMarkerPoses) {
    restPose(rig);
    if (move != null) {
      buildClip(moveById(move)!, rig).apply(shoePoseTime(move, at));
    }
    updateSkins(rig.root);
    final feet = shoeFeet(rig.root, model.spec, socksUnder: model.spec.shoeH);
    if (feet.any((f) => f.lid.isEmpty)) return const [];
    out.add(feet.fold(0.0, (m, f) => math.max(m, mm(f))));
  }
  return out;
}

/// How far (mm, the most of both feet) the bare legs of [d] stand out of
/// its shoes, at each of [shoeMarkerPoses]. Empty: shoes with no collar
/// round the leg (bare feet, low heels).
List<double> legOutOfShoe(CharacterDesign d) =>
    _posed(d.copyWith(socks: 'plain'), (f) => f.outside * 1000);

/// Whether [s] wears something of its own on the shins (a sock's tube,
/// greaves) that shows.
bool _shinWear(FacetSpec s) {
  final b = FacetBuilder(Tex.page.toDouble());
  FacetParts.sockOf(s)?.build?.call(b, s, 1);
  return b.triangleCount > 0;
}

/// How far (mm) the socks or greaves of [d] go through its shoes, at each
/// of [shoeMarkerPoses]: what goes into the shoe, by standing out of it
/// clearly further than the bare leg does ([legs]: its [legOutOfShoe]); what
/// ends over it (greaves' plate), by sinking in. Empty: none that show.
List<double> wearOutOfShoe(CharacterDesign d, List<double> legs) {
  final spec = d.toSpec();
  if (legs.isEmpty || !_shinWear(spec)) return const [];
  final plate = FacetParts.sockOf(spec)!.overBottoms;
  final all = _posed(d, (f) => f.outside * 1000);
  final sunk = plate ? _posed(d, (f) => f.sunk * 1000) : null;
  return [
    for (final (i, out) in all.indexed)
      math.max(
        out > legs[i] + shoeClearOf(shoeMarkerPoses[i].$1) ? out : 0,
        sunk?[i] ?? 0,
      ),
  ];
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
  final legs = legOutOfShoe(d);
  if (legs.isEmpty) return const {};
  // (The most of each move's poses, and when.)
  Map<String?, (double, double)> worstOf(List<double> out) {
    final worst = <String?, (double, double)>{};
    for (final (i, mm) in out.indexed) {
      final (move, at) = shoeMarkerPoses[i];
      if (mm <= shoeClearOf(move)) continue;
      if (mm > (worst[move]?.$1 ?? 0)) worst[move] = (mm, at);
    }
    return worst;
  }

  final shins = worstOf(legs), wear = worstOf(wearOutOfShoe(d, legs));
  if (shins.isEmpty && wear.isEmpty) return const {};
  final covered = _covered(d);
  final label = FacetParts.shoes(d.shoes)!.label;
  final worn = FacetParts.find(PartSlot.socks, d.socks)?.label ?? 'socks';
  Map<String, Object?> conflict(
    String? move,
    (double, double) w, {
    required bool wear,
  }) {
    final mm = math.max(1, w.$1.round());
    return {
      'code': wear ? 'legwearThroughShoe' : 'shinOutOfShoe',
      'level': w.$1 > shoeYellowMm && !covered ? 'red' : 'yellow',
      'part': wear ? 'socks' : 'shins',
      'into': 'shoes',
      'mm': mm,
      if (move != null)
        'time': (shoePoseTime(move, w.$2) * 1000).round() / 1000,
      'says':
          '${wear ? 'the $worn: $mm mm through' : 'the shins stand $mm mm '
                    'out of'} the shoes ($label)'
          '${move == null ? '' : ' with the ankles bent'}'
          '${covered ? ', hidden under the hems' : ''}',
    };
  }

  Map<String, Object?> marked(String? move) {
    final all = [
      if (shins[move] case final w?) conflict(move, w, wear: false),
      if (wear[move] case final w?) conflict(move, w, wear: true),
    ];
    return {
      'marker': all.isEmpty
          ? 'green'
          : all.any((c) => c['level'] == 'red')
          ? 'red'
          : 'yellow',
      'conflicts': all,
    };
  }

  return {
    'shoeMarkers': {
      'version': 'shoe-markers/1',
      'blocks': false,
      'about':
          'Whether the shoes take the shins and the socks or greaves on '
          'them, standing (marker, conflicts) and with the ankles bent '
          '(moves): green, they do; yellow, the shin stands out of the shoe '
          'a little, or the hems hide it; red, it clearly shows. A checked '
          'move not in moves is green (out by bentClearMm at most). Nothing '
          'is refused.',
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
      // (In the order they are checked.)
      'moves': {
        for (final move in {for (final (move, _) in shoeMarkerPoses) ?move})
          if (shins.containsKey(move) || wear.containsKey(move))
            move: marked(move),
      },
    },
  };
}
