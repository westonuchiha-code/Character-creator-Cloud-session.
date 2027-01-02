/// Builds a slime: round, smoothly shaded pieces (round.dart; the light
/// baked in, detail painted). Its body is one skinned
/// piece (see-through unless it is solid) that squashes and spreads with
/// its rims, sides and crown; its eyes, mouth, bumps and spikes are
/// skinned to the same places, so they ride the jelly; its tendrils are
/// skinned tubes; what floats inside rides the inside joint; toppings sit
/// on the crown.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook, TexRect;
import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../elements.dart';
import '../mesher.dart';
import '../model.dart';
import '../rock.dart';
import '../rock_body.dart' show paintStoneBody;
import 'eye.dart';
import 'maw.dart';
import 'moves.dart';
import 'paint.dart';
import 'relics.dart';
import 'rig.dart';
import 'round.dart';
import 'spec.dart';
import 'stone.dart';
import 'veins.dart';

/// A ball (an ellipsoid of radii [rx], [ry], [rz] turned by [turn]) at
/// [c]: u round it (0.5 its front, +Z), v its top to its foot.
void _ball(
  Mesher m,
  Vector3 c,
  double rx,
  double ry,
  double rz,
  TexRect t, {
  Quaternion? turn,
  int rings = 4,
  int k = 8,
  bool half = false,
  Vector3? sort,
}) {
  final q = turn ?? Quaternion.identity();
  Vector3 at(int i, int j) {
    final lat = half
        ? math.pi / 2 - (math.pi / 2) * i / rings
        : math.pi / 2 - math.pi * i / rings;
    final lon = -math.pi + 2 * math.pi * j / k;
    final v = Vector3(
      math.cos(lat) * math.sin(lon) * rx,
      math.sin(lat) * ry,
      math.cos(lat) * math.cos(lon) * rz,
    );
    return c + q.rotated(v);
  }

  (double, double) uv(int i, int j) =>
      t.at((j / k).clamp(0.02, 0.98), (i / rings).clamp(0.02, 0.98));
  for (var i = 0; i < rings; i++) {
    for (var j = 0; j < k; j++) {
      final pts = [at(i, j), at(i, j + 1), at(i + 1, j + 1), at(i + 1, j)];
      final uvs = [uv(i, j), uv(i, j + 1), uv(i + 1, j + 1), uv(i + 1, j)];
      if (i == 0) {
        m.face(
          [pts[0], pts[2], pts[3]],
          [uvs[0], uvs[2], uvs[3]],
          inside: c,
          sort: sort,
        );
      } else if (!half && i == rings - 1) {
        m.face(
          [pts[0], pts[1], pts[2]],
          [uvs[0], uvs[1], uvs[2]],
          inside: c,
          sort: sort,
        );
      } else {
        m.face(pts, uvs, inside: c, sort: sort);
      }
    }
  }
  if (half) {
    // (Its flat foot.)
    final foot = [for (var j = 0; j < k; j++) at(rings, j)];
    m.face(
      foot,
      [for (var j = 0; j < k; j++) t.at(0.5, 0.95)],
      inside: c + q.rotated(Vector3(0, ry, 0)),
      sort: sort,
    );
  }
}

/// A tube along [pts] with [radii], each point's corners following
/// [weights] (a skinned mesher), closed to a point at its end. [seat]: where
/// a corner of its foot lands on the body.
void _skinTube(
  Mesher m,
  List<Vector3> pts,
  List<double> radii,
  List<Map<String, double>> weights,
  TexRect t, {
  int k = 6,
  Vector3 Function(Vector3 p, Vector3 out)? seat,
}) {
  final n = pts.length;
  // (Each ring's frame carried along from the last, so the tube never
  // twists or pinches where it bends.)
  Vector3 dir(int i) =>
      (i == 0
              ? pts[1] - pts[0]
              : i == n - 1
              ? pts[i] - pts[i - 1]
              : pts[i + 1] - pts[i - 1])
          .normalized();
  final d0 = dir(0);
  var a = Vector3(0, 1, 0) - d0 * d0.y;
  if (a.length < 1e-4) a = Vector3(1, 0, 0) - d0 * d0.x;
  a.normalize();
  final frames = <(Vector3, Vector3)>[];
  for (var i = 0; i < n; i++) {
    final d = dir(i);
    a = (a - d * a.dot(d));
    if (a.length < 1e-6) a = d.cross(Vector3(1, 0, 0));
    a.normalize();
    frames.add((a.clone(), d.cross(a)));
  }
  List<Vector3> ring(int i) {
    final (a, b) = frames[i];
    return [
      for (var q = 0; q < k; q++)
        pts[i] +
            a * (math.cos(2 * math.pi * q / k) * radii[i]) +
            b * (math.sin(2 * math.pi * q / k) * radii[i]),
    ];
  }

  final rings = [for (var i = 0; i < n - 1; i++) ring(i)];
  if (seat != null) rings[0] = [for (final p in rings[0]) seat(p, dir(0))];
  for (var i = 0; i + 1 < n; i++) {
    final u0 = i / (n - 1), u1 = (i + 1) / (n - 1);
    final last = i + 2 == n;
    final inside = (pts[i] + pts[i + 1]) / 2;
    for (var q = 0; q < k; q++) {
      final q1 = (q + 1) % k;
      if (last) {
        m.face(
          [rings[i][q], rings[i][q1], pts[i + 1]],
          [t.at(u0, q / k), t.at(u0, (q + 1) / k), t.at(1, (q + 0.5) / k)],
          inside: inside - (pts[i + 1] - pts[i]) * 0.4,
          weights: [weights[i], weights[i], weights[i + 1]],
        );
      } else {
        m.face(
          [rings[i][q], rings[i][q1], rings[i + 1][q1], rings[i + 1][q]],
          [
            t.at(u0, q / k),
            t.at(u0, (q + 1) / k),
            t.at(u1, (q + 1) / k),
            t.at(u1, q / k),
          ],
          inside: inside,
          weights: [weights[i], weights[i], weights[i + 1], weights[i + 1]],
        );
      }
    }
  }
}

/// Its foot into [m]: a pool spread round it, or drops beside it.
void _foot(Mesher m, SlimeSpec s, SlimeCut cut) {
  final u = s.u, h = s.height, r0 = s.radius;
  if (s.base == 'pool') {
    const pk = 48;
    final y = 0.0015 * u;
    for (var i = 0; i < pk; i++) {
      double a(int q) => -math.pi + 2 * math.pi * q / pk;
      Vector3 at(int q, double f) {
        final aa = a(q);
        final rr =
            s.radiusAt(0, aa) *
            (f < 1
                ? f
                : 1.28 +
                      0.16 * math.sin(aa * 3 + 1) +
                      0.05 * (1 + math.sin(aa * 5 + 2.3)));
        return Vector3(rr * math.sin(aa), y, rr * math.cos(aa)) + s.centre(0);
      }

      final q1 = i + 1;
      final wi = s.weightsAt(0, a(i)), wq = s.weightsAt(0, a(q1 % pk));
      m.face(
        [at(i, 0.8), at(q1, 0.8), at(q1, 2), at(i, 2)],
        [
          SlimeTex.pool.at(i / pk, 0.1),
          SlimeTex.pool.at(q1 / pk, 0.1),
          SlimeTex.pool.at(q1 / pk, 0.9),
          SlimeTex.pool.at(i / pk, 0.9),
        ],
        inside: Vector3(0, -h, 0),
        weights: [wi, wq, wq, wi],
      );
    }
  } else if (s.base == 'wetPool') {
    // (Up from under its foot, which it never cuts through, thick all round
    // it and thinner out to its rim.)
    final n = cut.around >= 30 ? 44 : (cut.around >= 20 ? 32 : 24);
    final thick = 0.02 * math.min(u, 2 * r0), y = 0.0015 * u;
    (Vector3, Map<String, double>) at(int q, double f, double up) {
      final aa = -math.pi + 2 * math.pi * (q % n) / n;
      final rim =
          1.24 +
          0.13 * math.sin(aa * 3 + 1) +
          0.06 * math.sin(aa * 5 + 2.3) +
          0.03 * math.sin(aa * 7 + 0.7);
      // (Its rim runs round a corner of the foot, not out to one of its own.)
      var soft = 0.0;
      for (var q = -4; q <= 4; q++) {
        soft += s.radiusAt(0, aa + 0.11 * q) / 9;
      }
      final foot = s.radiusAt(0, aa);
      final out = math.max(soft * rim, foot * 1.07);
      final rr = f < 0 ? foot * (1 + 0.2 * f) : foot + (out - foot) * f;
      return (
        Vector3(rr * math.sin(aa), y + thick * up, rr * math.cos(aa)) +
            s.centre(0),
        s.weightsAt(0, aa),
      );
    }

    const rings = [(-0.1, 0.0, 0.0), (0.3, 1.0, 0.36), (0.8, 0.6, 0.78)];
    for (var j = 0; j < 3; j++) {
      final (f0, h0, v0) = rings[j];
      final (f1, h1, v1) = j < 2 ? rings[j + 1] : (1.0, 0.0, 1.0);
      for (var i = 0; i < n; i++) {
        final c = [
          at(i, f0, h0),
          at(i + 1, f0, h0),
          at(i + 1, f1, h1),
          at(i, f1, h1),
        ];
        m.face(
          [for (final (p, _) in c) p],
          [
            SlimeTex.pool.at(i / n, v0),
            SlimeTex.pool.at((i + 1) / n, v0),
            SlimeTex.pool.at((i + 1) / n, v1),
            SlimeTex.pool.at(i / n, v1),
          ],
          inside: Vector3(0, -h, 0),
          weights: [for (final (_, w) in c) w],
        );
      }
    }
  } else if (s.base == 'droplets') {
    for (var i = 0; i < 7; i++) {
      final a = -math.pi + (i + 0.3 * slimeHash(i, 2, 51)) * 2 * math.pi / 7;
      final rr = s.radiusAt(0, a) * (1.15 + 0.3 * slimeHash(i, 3, 51));
      final size = r0 * (0.07 + 0.06 * slimeHash(i, 4, 51));
      final c =
          s.centre(0) + Vector3(rr * math.sin(a), 0.0015 * u, rr * math.cos(a));
      m.defaultWeights = s.weightsAt(0, a);
      _ball(
        m,
        c,
        size,
        size * 0.55,
        size,
        SlimeTex.pool,
        half: true,
        rings: 3,
        k: cut.small,
      );
    }
    m.defaultWeights = null;
  }
}

/// A body of flesh, or one with a maw in it ([maw]), into [m]: rings at [ts]
/// (or the maw's own) from its foot to its top, cut along its folds, its chin
/// following its jaw, a hole where the mouth is.
void _fleshBody(
  Mesher m,
  SlimeSpec s,
  MawCut? maw,
  List<double> angles,
  int k,
  List<double> rings,
) {
  final ts = maw?.ts ?? rings, h = s.height;
  (double, double) place(int j, int i) =>
      maw == null ? (ts[j], angles[i]) : maw.at(j, i);
  final at = [
    for (var j = 0; j < ts.length; j++)
      [for (var i = 0; i <= k; i++) place(j, i)],
  ];
  final pts = [
    for (final row in at) [for (final (t, a) in row) s.point(t, a)],
  ];
  final ws = [
    for (final row in at) [for (final (t, a) in row) s.skinWeights(t, a)],
  ];
  if (maw != null) {
    // (Just as the lips' edge has it, all round the hole.)
    for (var j = maw.t0; j <= maw.t1; j++) {
      for (var i = maw.a0; i <= maw.a1; i++) {
        final (x, y) = s.mawXY(at[j][i].$1, at[j][i].$2);
        ws[j][i] = s.mawWeights(x, y);
      }
    }
  }
  final r = SlimeTex.bodyOf(s);
  (double, double) uv(int j, int i) => r.at(
    at[j][i].$2 / (2 * math.pi) + 0.5,
    s.isFlesh ? s.skinV(at[j][i].$1) : 1 - at[j][i].$1,
  );
  (double, double) crown(int j, int i) {
    final (u, v) = s.crownUv(at[j][i].$1, at[j][i].$2);
    return SlimeTex.crown.at(u, v);
  }

  // (Under a face of it: each goes round the same way as the next, so none is
  // ever inside out, not even on a lip that stands up off a flat top.)
  Vector3 under(Vector3 a, Vector3 b, Vector3 c) =>
      (a + b + c) / 3 - (b - a).cross(c - a).normalized() * s.radius;
  // (How far in each corner is: a face is cut along a groove, not across it.)
  final deep = [
    for (final row in at)
      [for (final (t, a) in row) s.isFlesh ? s.bump(t, a) : 0.0],
  ];
  for (var j = 0; j + 1 < ts.length; j++) {
    for (var i = 0; i < k; i++) {
      if (maw != null && maw.hole(j, i)) continue;
      final top = s.hasCrown && ts[j] >= s.crownFrom - 1e-9;
      final c = [(j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i)];
      double d(int q) => deep[c[q].$1][c[q].$2];
      final turn = (d(0) - d(2)).abs() > (d(1) - d(3)).abs() + 1e-9;
      final order = turn ? const [1, 2, 3, 0] : const [0, 1, 2, 3];
      // (Two flat halves: its four corners are not in one plane.)
      for (final half in const [
        [0, 1, 2],
        [0, 2, 3],
      ]) {
        final q = [for (final x in half) c[order[x]]];
        m.face(
          [for (final (j, i) in q) pts[j][i]],
          [for (final (j, i) in q) top ? crown(j, i) : uv(j, i)],
          inside: under(
            pts[q[0].$1][q[0].$2],
            pts[q[1].$1][q[1].$2],
            pts[q[2].$1][q[2].$2],
          ),
          weights: [for (final (j, i) in q) ws[j][i]],
        );
      }
    }
  }
  final foot = s.centre(0), apex = s.point(1, 0), last = ts.length - 1;
  for (var i = 0; i < k; i++) {
    m.face(
      [pts[0][i], pts[0][i + 1], foot],
      [for (var q = 0; q < 3; q++) r.at(0.5, 0.99)],
      inside: foot + Vector3(0, h * 0.2, 0),
      weights: [
        ws[0][i],
        ws[0][i + 1],
        const {'body': 1.0},
      ],
    );
    m.face(
      [pts[last][i], pts[last][i + 1], apex],
      [
        if (s.hasCrown) ...[
          crown(last, i),
          crown(last, i + 1),
          SlimeTex.crown.at(0.5, 0.5),
        ] else ...[
          uv(last, i),
          uv(last, i + 1),
          r.at(
            (at[last][i].$2 + at[last][i + 1].$2) / (4 * math.pi) + 0.5,
            0.01,
          ),
        ],
      ],
      inside: s.centre(0.8) + Vector3(0, 0.6 * h, 0),
      weights: [
        ws[last][i],
        ws[last][i + 1],
        const {'crown': 1.0},
      ],
    );
  }
}

/// [d] as plain data (pure: run it with `runInBackground`).
MonsterModel buildSlimeModel(MonsterDesign d, FacetLook look) {
  final s = SlimeSpec(d);
  final rig = SlimeRig(s);
  if (s.stony) return _stoneModel(s, rig, look);
  final seats = _elementSeats(s, rig);
  final rocks = _rockSeats(s);
  final lights = seats.isEmpty ? null : elementFlames(s.design, seats);
  var lit = 0;
  for (final p in lights?.pieces ?? const <MonsterPiece>[]) {
    lit += p.mesh.indices.length ~/ 3;
  }
  for (final p in rockPieces(rocks, (j) => rig.bind[j]!, slimeBudget).pieces) {
    lit += p.mesh.triangleCount;
  }
  // (As fine as what it carries leaves room for.)
  var pieces = <MonsterPiece>[];
  for (final cut in [if (s.surface == 'brain') brainCut, ...slimeCuts]) {
    pieces = _pieces(s, rig, cut);
    var n = lit;
    for (final p in pieces) {
      n += p.mesh.indices.length ~/ 3;
    }
    if (n <= slimeBudget) break;
  }
  return _model(s, rig, look, pieces, seats, lights, rocks);
}

/// The stones of [s], cut as plain as its triangles need: what its model is
/// laid from and moved by.
StoneHeap stoneHeap(SlimeSpec s, SlimeRig rig) {
  final wanted = _rockSeats(s);
  final shine = _elementSeats(s, rig);
  // (What a living light has of triangles.)
  final lit = shine.isEmpty
      ? 0
      : elementFlames(
          s.design,
          shine,
        ).pieces.fold(0, (n, p) => n + p.mesh.triangleCount);
  late StoneHeap heap;
  for (var plain = 0; plain < 17; plain++) {
    // (Cut no plainer than so: fewer broken open then, three at the
    // least.)
    heap = StoneHeap(
      s,
      plain: plain,
      wanted: wanted,
      most: plain < 12 ? 9 : 19 - plain,
    );
    final used = heap.pieces(rig).fold(lit, (n, p) => n + p.mesh.triangleCount);
    // (What is set in it has its own room, as plain as that must be.)
    if (used <= slimeBudget - (wanted.isEmpty ? 0 : 700)) break;
    if (plain < 7 || wanted.isEmpty) continue;
    // (Where that is hard to come by: just what it takes.)
    final set = rockPieces(
      heap.seats,
      (j) => heap.chunks.firstWhere((c) => c.joint == j).at,
      slimeBudget - used,
    ).pieces.fold<int>(used, (n, p) => n + p.mesh.triangleCount);
    if (set <= slimeBudget + 40) break;
  }
  return heap;
}

/// One made out of stones.
MonsterModel _stoneModel(SlimeSpec s, SlimeRig rig, FacetLook look) {
  final u = s.u, fu = s.faceU;
  final heap = stoneHeap(s, rig);
  final pieces = heap.pieces(rig);
  var seats = heap.onStone(_elementSeats(s, rig));
  var lights = seats.isEmpty ? null : elementFlames(s.design, seats);
  if (lights != null) {
    // (None of a light down at its foot is in the ground.)
    final low = [
      for (final (i, p) in lights.pieces.indexed)
        seats[i].at.y + _lowest(p.mesh) * _most(seats[i]),
    ];
    if (low.any((y) => y < 0)) {
      seats = [
        for (final (i, e) in seats.indexed)
          low[i] < 0 ? e.raised(0.002 * u - low[i]) : e,
      ];
      lights = elementFlames(s.design, seats);
    }
  }
  final lit = lights?.pieces.fold(0, (n, p) => n + p.mesh.triangleCount) ?? 0;
  final own = pieces.length;
  var stones = const <RockSeat>[];
  var up = 0.0;
  if (heap.wanted.isNotEmpty) {
    final used = pieces.fold(lit, (n, p) => n + p.mesh.triangleCount);
    final made = rockPieces(
      heap.seats,
      (j) => heap.chunks.firstWhere((c) => c.joint == j).at,
      slimeBudget - used,
    );
    // (Their pictures stand in the quarter of its page that is free.)
    moveUvs(made.pieces, 0, 0.5);
    // (What reaches under the ground at rest brings all of it up by as much:
    // nothing it is made of is moved or cut for that.)
    for (final p in made.pieces) {
      final at = heap.chunks.firstWhere((c) => c.joint == p.joint).at;
      up = math.max(up, -at.y - _lowest(p.mesh));
    }
    if (up < 1e-6 * u) up = 0;
    pieces.addAll(made.pieces);
    stones = made.seats;
  }
  final scale = look.textureScale;
  final size = (slimePageTexels * scale).round();
  // (What its stones carry stays out of the ground with them.)
  for (final c in heap.chunks) {
    for (final p in pieces.skip(own)) {
      if (p.joint == c.joint) c.hung.addAll(_corners(p.mesh, c.at));
    }
    for (final (i, e) in seats.indexed) {
      if (e.joint != c.joint) continue;
      // (A flame stands up whichever way its stone lies: its foot only.)
      c.hung.addAll(
        const {'flash', 'light'}.contains(e.kind)
            ? _corners(lights!.pieces[i].mesh, e.at, _most(e))
            : [e.at],
      );
    }
  }
  final joints = heap.joints(rig);
  var clips = [for (final mv in slimeMoves) heap.bake(rig, mv)];
  if (lights != null) {
    joints.addAll(lights.joints);
    pieces.addAll(lights.pieces);
    clips = burnClips(clips, joints, seats);
  }
  final page = paintSlimePage(s, scale);
  final leftOut = heap.leftOut;
  final model = MonsterModel(
    design: s.design,
    look: look,
    joints: up == 0
        ? joints
        : [
            for (final j in joints)
              MonsterJoint(j.name, j.parent, j.bind + Vector3(0, up, 0)),
          ],
    pieces: pieces,
    page: paintStoneBody(
      page,
      size,
      scale,
      s.colors['jelly']!,
      rock: stones.isEmpty
          ? null
          : widenForRock(s.design, page, size, scale, own: s.colors['jelly']!),
    ),
    pageSize: size * 2,
    glowPage: seats.isEmpty ? null : paintElementPage(s.design, scale),
    glowPageSize: seats.isEmpty ? 0 : elementPageTexels * scale,
    effects: elementEffects(s.design, [
      ('core', 2.2 * math.max(s.radius, s.height)),
    ]),
    clips: clips,
    attach: [
      MonsterAttach('mouth', 'jaw', s.mouthNormal * (0.05 * fu)),
      MonsterAttach('core', 'inside', Vector3.zero()),
      MonsterAttach(
        'head_top',
        'crown',
        s.topAt - s.crownJoint + Vector3(0, 0.02 * u, 0),
      ),
      MonsterAttach('back', 'sideB', Vector3.zero()),
      if (s.lashes)
        MonsterAttach(
          'lash',
          SlimeRig.tendrilJoints(0).last,
          s.tendrilList[0].points[3] - s.tendrilList[0].points[2],
        )
      else
        MonsterAttach('lash', 'sideF', Vector3.zero()),
    ],
    facts: {},
  );
  final (lo, hi) = elementBodyBounds(model);
  model.facts.addAll({
    'rig': 'slime',
    'shape': s.shape,
    'madeOf': 'stone',
    'stones': heap.outer.length,
    'tendrils': s.tendrils,
    if (s.maw) 'maw': true,
    'height': hi.y,
    'bodyHeight': s.height,
    'width': hi.x - lo.x,
    'sizeClass': slimeSizeClass(s.height),
    'element': elementFacts(s.design, seats, rocks: stones),
    // (What bare rock cannot have, or has no room for: why.)
    if (leftOut.isNotEmpty) 'leftOut': leftOut,
  });
  return model;
}

/// How big it ever is, lit.
double _most(ElementSeat e) => e.kind == 'light' ? elementLightMost : 1;

/// The corners of [m], which stands at [at], [big] as big.
Iterable<Vector3> _corners(Mesh m, Vector3 at, [double big = 1]) sync* {
  for (var i = 0; i + 2 < m.positions.length; i += 3) {
    yield at +
        Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]) * big;
  }
}

double _lowest(Mesh m) =>
    _corners(m, Vector3.zero()).fold(0.0, (y, p) => math.min(y, p.y));

/// What size a game would call one [h] high.
String slimeSizeClass(double h) => h < 0.25
    ? 'tiny'
    : h < 0.6
    ? 'small'
    : h < 1.3
    ? 'medium'
    : 'large';

/// Its body and everything on and in it, cut as fine as [cut].
List<MonsterPiece> _pieces(SlimeSpec s, SlimeRig rig, SlimeCut cut) {
  final u = s.u, h = s.height, fu = s.faceU;
  final pieces = <MonsterPiece>[];
  final clear = s.finish != 'solid';
  void piece(String name, String joint, Mesher m, {bool see = false}) {
    if (m.triangles == 0) return;
    // (A blade and a coin keep their edges, inside it.)
    final (mesh, skin) = roundOff(
      m,
      crease: name == 'inside' ? 0.75 : (name.startsWith('relic') ? 0.95 : 1.3),
    );
    // (A face on clear jelly goes on after all of its front, not part way
    // through it: what is drawn of the jelly before and after would show as
    // patches round it.)
    final face = clear && (name == 'eyes' || (name == 'mouth' && !s.maw))
        ? (s.normal(s.faceT, 0) * 1.3 + Vector3(0, 0.8, 0)) * s.radius
        : null;
    pieces.add(
      MonsterPiece(
        name,
        joint,
        face == null
            ? mesh
            : Mesh(
                positions: mesh.positions,
                normals: mesh.normals,
                uvs: mesh.uvs,
                indices: mesh.indices,
                colors: mesh.colors,
                sortOffsets: Float32List.fromList([
                  for (var i = 0; i < mesh.triangleCount; i++) ...[
                    face.x,
                    face.y,
                    face.z,
                  ],
                ]),
              ),
        skin: skin,
        clear: see,
      ),
    );
  }

  Mesher skinned() => Mesher(Vector3.zero(), joint: 'body');
  final up = Vector3(0, 1, 0), fwd = Vector3(0, 0, 1);
  final k = cut.around;
  // (Closer together round a corner.)
  final angles = placesAlong(
    s.plan,
    -math.pi,
    math.pi,
    k + 1,
    // (One with a coat or a cap needs its sides cut as fine.)
    corners:
        s.top == 'snowcap' ||
            const {'lumpy', 'mossy', 'honeycomb'}.contains(s.surface)
        ? 0.2
        : 0.5,
  );
  // (A maw's hole has the rings and the cells round it its own way.)
  final maw = !s.maw
      ? null
      : MawCut(
          s,
          (from, to, n) => placesAlong(s.outline, from, to, n),
          (from, to, n) => placesAlong(s.plan, from, to, n, corners: 0.4),
          k,
          cut.rings,
        );
  final k1 = maw == null ? k : maw.angles.length - 1;
  double ang(int i) => angles[i];
  double across(int i) => ang(i) / (2 * math.pi) + 0.5;
  Map<String, double> w(Vector3 p) => s.weightsOf(p);

  // The body: rings from its foot to its top.
  if (maw != null || s.isFlesh) {
    final m = skinned();
    _fleshBody(m, s, maw, angles, k1, [
      0.0,
      0.01,
      ...placesAlong(s.outline, 0.035, 0.997, cut.rings),
      if (k >= 18) ...s.crownRings,
    ]);
    _foot(m, s, cut);
    piece('body', 'body', m, see: clear);
  } else {
    final m = skinned();
    final ts = [0.0, 0.01, ...placesAlong(s.outline, 0.035, 0.997, cut.rings)];
    final pts = [
      for (final t in ts)
        [
          for (var i = 0; i < k; i++)
            switch (s.behindMouth(t, ang(i))) {
              0 => s.point(t, ang(i)),
              final d => s.point(t, ang(i)) - s.normal(t, ang(i)) * d,
            },
        ],
    ];
    final ws = [
      for (final t in ts)
        [for (var i = 0; i < k; i++) s.skinWeights(t, ang(i))],
    ];
    final r = SlimeTex.bodyOf(s);
    // (Under a top that dishes in.)
    Vector3 axis(double t) =>
        s.centre(t) +
        Vector3(0, (s.isBlock ? math.min(t, 0.6) : t.clamp(0.0, 1.0)) * h, 0);
    for (var j = 0; j + 1 < ts.length; j++) {
      for (var i = 0; i < k; i++) {
        final i1 = (i + 1) % k;
        m.face(
          [pts[j][i], pts[j][i1], pts[j + 1][i1], pts[j + 1][i]],
          [
            r.at(across(i), 1 - ts[j]),
            r.at(across(i + 1), 1 - ts[j]),
            r.at(across(i + 1), 1 - ts[j + 1]),
            r.at(across(i), 1 - ts[j + 1]),
          ],
          inside: axis((ts[j] + ts[j + 1]) / 2),
          weights: [ws[j][i], ws[j][i1], ws[j + 1][i1], ws[j + 1][i]],
        );
      }
    }
    final foot = s.centre(0), apex = s.point(1, 0);
    final last = ts.length - 1;
    for (var i = 0; i < k; i++) {
      final i1 = (i + 1) % k;
      m.face(
        [pts[0][i], pts[0][i1], foot],
        [
          // (A jelly cube's is one colour: no rays in from its corners.)
          r.at(s.isBlock ? 0.5 : across(i), 0.99),
          r.at(s.isBlock ? 0.5 : across(i + 1), 0.99),
          r.at(s.isBlock ? 0.5 : (across(i) + across(i + 1)) / 2, 0.99),
        ],
        inside: foot + Vector3(0, h * 0.2, 0),
        weights: [
          ws[0][i],
          ws[0][i1],
          const {'body': 1.0},
        ],
      );
      m.face(
        [pts[last][i], pts[last][i1], apex],
        [
          r.at(across(i), 1 - ts[last]),
          r.at(across(i + 1), 1 - ts[last]),
          r.at((across(i) + across(i + 1)) / 2, 0.01),
        ],
        inside: s.centre(0.8) + Vector3(0, 0.6 * h, 0),
        weights: [
          ws[last][i],
          ws[last][i1],
          const {'crown': 1.0},
        ],
      );
    }
    _foot(m, s, cut);
    piece('body', 'body', m, see: clear);
  }

  // Bumps on its surface: blisters, moss, spikes (none on the face).
  bool onFace(double t, double a) => s.onFace(t, a);
  if (s.surface == 'bubbly' || s.surface == 'mossy' || s.surface == 'spiny') {
    final m = skinned();
    final n = switch (s.surface) {
      'bubbly' => 14,
      'mossy' => 26,
      _ => 16,
    };
    var made = 0;
    for (var q = 0; made < n && q < 200; q++) {
      final tMin = s.surface == 'bubbly' ? 0.25 : 0.4;
      final t = tMin + (0.95 - tMin) * slimeHash(q, 1, 60);
      final a = (slimeHash(q, 2, 60) - 0.5) * 2 * math.pi;
      if (onFace(t, a)) continue;
      final p = s.point(t, a), nrm = s.normal(t, a);
      m.defaultWeights = s.weightsAt(t, a);
      switch (s.surface) {
        case 'bubbly':
          final r = fu * (0.05 + 0.05 * slimeHash(q, 3, 60));
          roundDome(
            m,
            p,
            nrm,
            r,
            SlimeTex.blister,
            sink: 0.45,
            round: s.radius,
            k: cut.small,
          );
        case 'mossy':
          final len = fu * (0.05 + 0.05 * slimeHash(q, 3, 60));
          thornAt(
            m,
            p,
            nrm + up * 0.4,
            fwd,
            len,
            len * 0.3,
            SlimeTex.moss,
            k: 4,
            seat: (q, o) => s.seat(q, o, len),
          );
        default:
          final len = fu * (0.14 + 0.12 * slimeHash(q, 3, 60));
          thornAt(
            m,
            p - nrm * (len * 0.1),
            nrm,
            up,
            len,
            len * 0.22,
            SlimeTex.spike,
            k: cut.thorn,
            seat: (q, o) => s.seat(q, o, len),
          );
      }
      made++;
    }
    m.defaultWeights = null;
    piece('bumps', 'body', m);
  }
  if (s.surface == 'seeded') {
    // Seeds in staggered rows, each lying in its dimple (paint.dart), pointed
    // end up.
    final m = skinned();
    for (final (i, (t, a)) in s.seeds.indexed) {
      if (onFace(t, a) || (k < 20 && i.isOdd)) continue;
      final n = s.normal(t, a);
      final p = s.point(t, a) + n * (0.012 * s.radius);
      final right = up.cross(n).normalized(), top = n.cross(right);
      // (Smaller low on a flat one, clear of the ground.)
      final z = math.min(0.034 * s.radius, (p.y - 0.025 * s.u) / 1.3);
      if (z < 0.012 * s.radius) continue;
      final c = [
        p + top * (z * 1.7),
        p + right * (z * 0.8) - top * (z * 0.35),
        p - top * (z * 1.15),
        p - right * (z * 0.8) - top * (z * 0.35),
      ];
      final peak = p + n * (z * 0.62) - top * (z * 0.2);
      m.defaultWeights = s.weightsAt(t, a);
      const uv = [(0.5, 0.05), (0.95, 0.6), (0.5, 0.95), (0.05, 0.6)];
      for (var i = 0; i < 4; i++) {
        final i1 = (i + 1) % 4;
        m.face(
          [c[i], c[i1], peak],
          [
            SlimeTex.seed.at(uv[i].$1, uv[i].$2),
            SlimeTex.seed.at(uv[i1].$1, uv[i1].$2),
            SlimeTex.seed.at(0.5, 0.55),
          ],
          inside: p - n * z,
        );
      }
    }
    m.defaultWeights = null;
    piece('seeds', 'body', m);
  }

  if (s.veins != 'none') {
    final m = skinned();
    buildVeins(
      m,
      s,
      pieces.firstWhere((p) => p.name == 'body'),
      see: clear,
      each: k >= 36 ? 1 : (k >= 24 ? 2 : (k >= 18 ? 3 : 4)),
    );
    piece('veins', 'body', m);
  }

  // Eyes.
  {
    final m = skinned();
    final many = s.eyeKind == 'many';
    rig.eyeSeats.clear();
    for (final (i, e) in s.eyes.indexed) {
      m.defaultWeights = w(e.at);
      final tex = many
          ? (e.second ? SlimeTex.eyeSmall2 : SlimeTex.eyeSmall)
          : (e.second ? SlimeTex.eye2 : SlimeTex.eye);
      if (s.isFlesh) {
        // (Its folds would cut it to spikes: a seat of its own, and a lid.)
        final lid = many ? 1.14 : 1.24;
        final onTop = s.hasCrown && e.at.y / h >= s.crownFrom;
        (double, double) place(Vector3 p) {
          final c = s.centre((p.y / h).clamp(0.0, 1.0));
          return ((p.y / h).clamp(0.0, 1.0), math.atan2(p.x - c.x, p.z - c.z));
        }

        final seat = seatedEye(
          m,
          EyeBed(
            pieces.firstWhere((p) => p.name == 'body'),
            e.at,
            e.normal,
            e.radius * (many ? 8.1 : 2.7),
          ),
          rig.bind,
          ballJoints(s.eyes.length)[i],
          e.radius,
          tex,
          SlimeTex.lip,
          (p) {
            final (t, a) = place(p);
            if (onTop) {
              final (u, v) = s.crownUv(t, a);
              return SlimeTex.crown.at(u, v);
            }
            return SlimeTex.bodyOf(s).at(a / (2 * math.pi) + 0.5, s.skinV(t));
          },
          k: many ? math.min(8, cut.eye) : math.max(8, cut.eye),
          lid: lid,
          plain: many,
        );
        rig.eyeSeats.add(seat);
        continue;
      }
      roundDome(
        m,
        e.at,
        e.normal,
        e.radius,
        tex,
        sink: 0.3,
        // (A jelly cube's front is all but flat.)
        round: math.min(s.radius, h) * (s.isBlock ? 5 : 1),
        k: many ? math.min(10, cut.eye) : cut.eye,
      );
    }
    m.defaultWeights = null;
    piece('eyes', 'body', m);
  }
  if (s.eyeKind == 'stalks') {
    final er = 0.12 * fu * s.eyeScale;
    final len = 0.5 * fu * s.eyeScale;
    for (final (j, side) in [('eyeL', 1.0), ('eyeR', -1.0)]) {
      final base = rig.bind[j]!;
      final m = Mesher(base);
      final dir = Vector3(0.28 * side, 1, 0.2).normalized();
      final tip = base + dir * len;
      tubeAlong(
        m,
        [base - dir * (er * 0.5), base + dir * (len * 0.5), tip],
        [er * 0.42, er * 0.32, er * 0.3],
        fwd,
        cut.arm,
        SlimeTex.stalk,
        pointed: false,
      );
      _ball(
        m,
        tip + dir * (er * 0.6),
        er,
        er,
        er,
        SlimeTex.stalk,
        rings: 6,
        k: cut.eye,
      );
      roundDome(
        m,
        tip + dir * (er * 0.6) + fwd * (er * 0.7),
        fwd,
        er * 0.85,
        side > 0 ? SlimeTex.eye : SlimeTex.eye2,
        sink: 0.1,
        k: cut.eye,
      );
      piece('stalk$j', j, m);
    }
  }

  // The mouth: drawn on its front, following the jelly; an open one's
  // lower half rides the jaw, a dark hollow behind it.
  if (maw != null) {
    final m = skinned();
    buildMaw(
      m,
      s,
      maw,
      cut.eye >= 12 ? 7 : (cut.eye >= 8 ? 6 : (k >= 24 ? 5 : 4)),
    );
    piece('mouth', 'body', m);
  } else if (s.mouth != 'none') {
    final m = skinned();
    final mw = s.mouthWidth;
    final off = 0.006 * u + 0.012 * fu;
    Vector3 on(double x, double y, [double out = 1]) {
      final t = s.mouthT + y / h;
      final r = math.max(s.radiusAt(t, 0), 1e-6);
      final a = x / r;
      return s.point(t, a) + s.normal(t, a) * (off * out);
    }

    final sort = s.mouthNormal * (0.02 * fu);
    switch (s.mouth) {
      case 'smile' || 'cat' || 'frown':
        final line = switch (s.mouth) {
          'cat' => const [
            (-0.5, 0.06),
            (-0.32, -0.1),
            (-0.14, -0.1),
            (0.0, 0.03),
            (0.14, -0.1),
            (0.32, -0.1),
            (0.5, 0.06),
          ],
          'frown' => const [
            (-0.5, -0.16),
            (-0.32, 0.02),
            (-0.14, 0.1),
            (0.0, 0.12),
            (0.14, 0.1),
            (0.32, 0.02),
            (0.5, -0.16),
          ],
          _ => const [
            (-0.5, 0.12),
            (-0.32, -0.04),
            (-0.14, -0.11),
            (0.0, -0.13),
            (0.14, -0.11),
            (0.32, -0.04),
            (0.5, 0.12),
          ],
        };
        final th = 0.05 * mw + 0.004 * u;
        // (Drawn round through its points.)
        final drawn = curveThrough([
          for (final (x, y) in line) Vector3(x, y, 0),
        ], 3);
        for (var i = 0; i + 1 < drawn.length; i++) {
          final x0 = drawn[i].x, y0 = drawn[i].y;
          final x1 = drawn[i + 1].x, y1 = drawn[i + 1].y;
          final a = [
            on(x0 * mw, y0 * mw + th / 2),
            on(x1 * mw, y1 * mw + th / 2),
            on(x1 * mw, y1 * mw - th / 2),
            on(x0 * mw, y0 * mw - th / 2),
          ];
          m.face(
            a,
            [for (var q = 0; q < 4; q++) SlimeTex.lip.at(0.5, 0.5)],
            inside: s.mouthAt - s.mouthNormal * fu,
            sort: sort,
            weights: [for (final p in a) w(p)],
          );
        }
      default:
        final hh = mw * s.mouthHalfShare;
        const n = 10;
        final jaw = const {'jaw': 1.0};
        (double, double) uv(double x, double y) =>
            SlimeTex.mouth.at(0.5 + x * 0.48, 0.5 - y * 0.48);
        // (The hollow behind: dark, sunk into the jelly; its lower half
        // drops with the jaw.)
        final back = <Vector3>[], backW = <Map<String, double>>[];
        for (var q = 0; q < 2 * n; q++) {
          final th = 2 * math.pi * q / (2 * n);
          final x = math.cos(th) * 0.5, y = math.sin(th);
          final p = on(x * mw * 0.9, y * hh * 0.9, -1.6);
          back.add(p);
          backW.add(y < -0.01 ? jaw : w(p));
        }
        m.face(
          back,
          [for (final _ in back) SlimeTex.mouth.at(0.5, 0.1)],
          inside: s.mouthAt - s.mouthNormal * fu * 2,
          weights: backW,
        );
        // (What opens between its halves: dark from lip to lip, over its skin.)
        for (var q = 0; q < n; q++) {
          double x(int q) => math.cos(math.pi * q / n) * 0.5;
          // (Proud of the skin at its corners, which that draws in over.)
          Vector3 lie(int q, double y) =>
              on(x(q) * mw, y * hh, q > 2 && q < n - 2 ? 0.95 : 1.3);
          // (Behind the edges of both, to a point at its corners.)
          double edge(int q) => q == 0 || q == n ? 0.005 : 0.06;
          final four = [
            lie(q, edge(q)),
            lie(q + 1, edge(q + 1)),
            lie(q + 1, -edge(q + 1)),
            lie(q, -edge(q)),
          ];
          m.face(
            four,
            [for (final _ in four) SlimeTex.mouth.at(0.5, 0.1)],
            inside: s.mouthAt - s.mouthNormal * fu,
            sort: sort * 0.9,
            weights: [w(four[0]), w(four[1]), jaw, jaw],
          );
        }
        for (final lower in [false, true]) {
          // (In strips from its corners' line to its lip, lying on the
          // curve of its front.)
          (Vector3, (double, double)) at(int q, double f) {
            final th = math.pi * q / n * (lower ? -1 : 1);
            final x = math.cos(th) * 0.5, y = math.sin(th) * f;
            return (on(x * mw, y * hh), uv(x * 2, y));
          }

          for (var q = 0; q < n; q++) {
            for (final (f0, f1) in const [(0.0, 0.55), (0.55, 1.0)]) {
              final four = [at(q, f0), at(q + 1, f0), at(q + 1, f1), at(q, f1)];
              // (Its corners come to a point.)
              final c = [
                for (final (i, p) in four.indexed)
                  if (!((q == 0 && i == 3) || (q == n - 1 && i == 2))) p,
              ];
              m.face(
                [for (final (p, _) in c) p],
                [for (final (_, t) in c) t],
                inside: s.mouthAt - s.mouthNormal * fu,
                sort: sort,
                weights: [for (final (p, _) in c) lower ? jaw : w(p)],
              );
            }
          }
          if (s.mouth == 'fanged') {
            final count = lower ? 4 : 5;
            for (var q = 0; q < count; q++) {
              final f = (q + 0.5) / count;
              final th = math.pi * (0.12 + 0.76 * f) * (lower ? -1 : 1);
              final x = math.cos(th) * 0.5 * 0.92, y = math.sin(th) * 0.92;
              final at = on(x * mw, y * hh, 1.2);
              final dirY = lower ? 1.0 : -1.0;
              final tip = on(x * mw * 0.9, (y + dirY * 0.75) * hh, 1.5);
              final len =
                  (tip - at).length *
                  (0.9 + 0.35 * slimeHash(q, lower ? 1 : 2, 70));
              m.defaultWeights = lower ? jaw : w(at);
              thornAt(
                m,
                at,
                tip - at,
                s.mouthNormal,
                len,
                mw * 0.045,
                SlimeTex.teeth,
                // (One that carries the most of all: fewer sides.)
                k: k < 22 ? 3 : 5,
              );
              m.defaultWeights = null;
            }
          }
        }
    }
    piece('mouth', 'body', m);
  }

  // Tendrils: skinned tubes along their joints.
  if (s.tendrils != 'none') {
    final m = skinned();
    for (var i = 0; i < 6; i++) {
      final t = s.tendrilList[i];
      if (t.radii.first <= 0) continue;
      final names = SlimeRig.tendrilJoints(i);
      final p = t.points, r = t.radii;
      // A smooth curve through its joints, three rings a bone; each
      // ring follows its bone, shared with the one before near a joint.
      Vector3 at(int q) => p[q.clamp(0, 3)];
      Vector3 curve(int seg, double f) {
        final p0 = seg == 0 ? at(0) * 2 - at(1) : at(seg - 1);
        final p1 = at(seg), p2 = at(seg + 1);
        final p3 = seg == 2 ? at(3) * 2 - at(2) : at(seg + 2);
        final f2 = f * f, f3 = f2 * f;
        return (p1 * 2 +
                (p2 - p0) * f +
                (p0 * 2 - p1 * 5 + p2 * 4 - p3) * f2 +
                (p1 * 3 - p0 - p2 * 3 + p3) * f3) *
            0.5;
      }

      final pts = <Vector3>[], rad = <double>[];
      final ws = <Map<String, double>>[];
      for (var seg = 0; seg < 3; seg++) {
        for (var q = 0; q < 3; q++) {
          final f = q / 3;
          pts.add(curve(seg, f));
          rad.add(r[seg] + (r[seg + 1] - r[seg]) * f);
          ws.add(
            seg > 0 && f < 0.5
                ? {names[seg]: 0.5 + f, names[seg - 1]: 0.5 - f}
                : {names[seg]: 1.0},
          );
        }
      }
      pts.add(p[3]);
      rad.add(r[3]);
      ws.add({names[2]: 1.0});
      // (Arms end round, tentacles in a point.)
      final d = (p[3] - curve(2, 0.9)).normalized();
      final blunt = s.tendrils == 'nubs' || s.tendrils == 'arms';
      if (blunt) {
        pts
          ..add(p[3] + d * (r[3] * 0.5))
          ..add(p[3] + d * r[3]);
        rad
          ..add(r[3] * 0.8)
          ..add(0);
      } else {
        // (Tapering to it, with no shoulder.)
        final on = (p[3] - p[2]).length * 0.35;
        for (final (f, g) in const [(0.4, 0.68), (0.78, 0.34), (1.0, 0.0)]) {
          pts.add(p[3] + d * (on * f));
          rad.add(r[3] * g);
        }
      }
      while (ws.length < pts.length) {
        ws.add({names[2]: 1.0});
      }
      // (Its root is round too, where it shows through the jelly.)
      final in0 = (pts[1] - pts[0]).normalized() * r[0];
      final root = pts[0];
      pts.insertAll(0, [root - in0 * 0.7, root - in0 * 0.45]);
      rad.insertAll(0, [r[0] * 0.02, r[0] * 0.72]);
      ws.insertAll(0, [ws[0], ws[0]]);
      _skinTube(m, pts, rad, ws, SlimeTex.stalk, k: cut.arm);
    }
    piece('tendrils', 'body', m, see: clear);
  }

  // What floats inside.
  {
    final at = rig.bind['inside']!;
    final solidM = Mesher(at), seeM = Mesher(at);
    for (final th in s.things) {
      final c = th.at, z = th.size, q = th.turn;
      switch (th.kind) {
        case 'bubble':
          _ball(seeM, c, z, z, z, SlimeTex.bubble, rings: 5, k: cut.small);
        case 'nucleus':
          _ball(
            solidM,
            c,
            z,
            z * 0.85,
            z,
            SlimeTex.nucleus,
            turn: q,
            rings: 7,
            k: 14,
          );
        case 'skull':
          _ball(
            solidM,
            c,
            z * 0.8,
            z * 0.82,
            z,
            SlimeTex.skull,
            turn: q,
            rings: 8,
            k: 16,
          );
        case 'bone':
          final a = c + q.rotated(Vector3(z * 0.5, 0, 0));
          final b = c - q.rotated(Vector3(z * 0.5, 0, 0));
          tubeAlong(
            solidM,
            [a, b],
            [z * 0.07, z * 0.07],
            up,
            5,
            SlimeTex.bone,
            pointed: false,
          );
          for (final e in [a, b]) {
            for (final sd in [-1.0, 1.0]) {
              knuckleAt(
                solidM,
                e + q.rotated(Vector3(0, 0, sd * z * 0.05)),
                b - a,
                z * 0.08,
                SlimeTex.bone,
              );
            }
          }
        case 'coin':
          final ck = cut.small;
          final top = q.rotated(Vector3(0, z * 0.08, 0));
          final rim = [
            for (var j = 0; j < ck; j++)
              c +
                  q.rotated(
                    Vector3(
                      math.cos(2 * math.pi * j / ck) * z * 0.5,
                      0,
                      math.sin(2 * math.pi * j / ck) * z * 0.5,
                    ),
                  ),
          ];
          final uv = [
            for (var j = 0; j < ck; j++)
              SlimeTex.coin.at(
                0.5 + 0.48 * math.cos(2 * math.pi * j / ck),
                0.5 + 0.48 * math.sin(2 * math.pi * j / ck),
              ),
          ];
          solidM.face([for (final p in rim) p + top], uv, inside: c);
          solidM.face([for (final p in rim) p - top], uv, inside: c);
          for (var j = 0; j < ck; j++) {
            final j1 = (j + 1) % ck;
            solidM.face(
              [rim[j] + top, rim[j1] + top, rim[j1] - top, rim[j] - top],
              [for (var e = 0; e < 4; e++) SlimeTex.gold.at(0.5, 0.5)],
              inside: c,
            );
          }
        case 'sword':
          Vector3 l(double x, double y, double zz) =>
              c + q.rotated(Vector3(x * z, y * z, zz * z));
          // The blade along +X: a flat diamond, pointed.
          const bw = 0.065, bt = 0.016;
          final x0 = -0.12, x1 = 0.42, tip = 0.5;
          final sect = [(0.0, bt), (bw, 0.0), (0.0, -bt), (-bw, 0.0)];
          for (var j = 0; j < 4; j++) {
            final (a0, b0) = sect[j];
            final (a1, b1) = sect[(j + 1) % 4];
            final ra = l(x0, b0, a0), rb = l(x0, b1, a1);
            final ta = l(x1, b0, a0), tb = l(x1, b1, a1);
            solidM.face(
              [ra, rb, tb, ta],
              [
                SlimeTex.steel.at(0.05, j.isEven ? 0.5 : 0.05),
                SlimeTex.steel.at(0.05, j.isEven ? 0.05 : 0.5),
                SlimeTex.steel.at(0.8, j.isEven ? 0.05 : 0.5),
                SlimeTex.steel.at(0.8, j.isEven ? 0.5 : 0.05),
              ],
              inside: l((x0 + x1) / 2, 0, 0),
            );
            solidM.face(
              [ta, tb, l(tip, 0, 0)],
              [
                SlimeTex.steel.at(0.8, 0.5),
                SlimeTex.steel.at(0.8, 0.05),
                SlimeTex.steel.at(0.98, 0.3),
              ],
              inside: l(x1 - 0.02, 0, 0),
            );
          }
          // The guard: a bar across; the grip; the pommel.
          final gx = x0, gw = 0.13, gh = 0.02, gd = 0.025;
          final box = [
            for (final (dx, dy, dz) in [
              (-gd, -gh, -gw),
              (gd, -gh, -gw),
              (gd, gh, -gw),
              (-gd, gh, -gw),
              (-gd, -gh, gw),
              (gd, -gh, gw),
              (gd, gh, gw),
              (-gd, gh, gw),
            ])
              l(gx + dx, dy, dz),
          ];
          for (final f in const [
            [0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], //
            [3, 2, 6, 7], [0, 3, 7, 4], [1, 2, 6, 5],
          ]) {
            solidM.face(
              [for (final i in f) box[i]],
              [for (final _ in f) SlimeTex.gold.at(0.5, 0.5)],
              inside: l(gx, 0, 0),
            );
          }
          tubeAlong(
            solidM,
            [l(gx - gd, 0, 0), l(-0.42, 0, 0)],
            [0.022 * z, 0.022 * z],
            q.rotated(up),
            5,
            SlimeTex.grip,
            pointed: false,
          );
          knuckleAt(
            solidM,
            l(-0.45, 0, 0),
            q.rotated(Vector3(1, 0, 0)),
            0.04 * z,
            SlimeTex.gold,
          );
      }
    }
    piece('inside', 'inside', solidM);
    piece('insideClear', 'inside', seeM, see: true);
  }

  // What it has swallowed: each thing on its own joint, bubbles gathered on
  // it, more rising off.
  final relics = s.relics;
  // (Fewer of them where all it carries leaves no room for more.)
  for (final (i, th) in relics.take(cut.things).indexed) {
    final j = SlimeSpec.relicJoints[i], at = rig.bind[j]!;
    final r = Relic.of(th.kind), patch = relicPatches[th.kind]!;
    final m = Mesher(at);
    for (final t in r.kept(th.stage, withJaw: th.jaw)) {
      final c = [
        for (var k = 0; k < 3; k++)
          at + th.turn.rotated(r.corners[t * 3 + k] * th.size),
      ];
      final uv = [
        for (var k = 0; k < 3; k++)
          patch.at(r.uvs[t * 3 + k].$1, r.uvs[t * 3 + k].$2),
      ];
      final n = (c[1] - c[0]).cross(c[2] - c[0]);
      if (n.length < 1e-14) continue;
      final mid = (c[0] + c[1] + c[2]) / 3;
      m.face(c, uv, inside: mid - n);
      // (Hollow: its inside shows where it is eaten open, or is open.)
      // (Not in one so full there is no seeing into it.)
      if (r.shell &&
          k >= 18 &&
          !(r.jaw[t]) &&
          (th.stage != relicWhole || th.kind != 'oldSkull')) {
        m.face(c, uv, inside: mid + n);
      }
    }
    piece('relic${i + 1}', j, m);
    final b = Mesher(at);
    final hull = r.hull(th.jaw);
    for (var q = 0; q < (relics.length > 3 ? 2 : 3); q++) {
      final p = hull[(slimeHash(q, i, 83) * (hull.length - 1)).round()];
      final z = s.fizzSize * (0.55 + 0.6 * slimeHash(q, i, 84));
      _ball(
        b,
        at + th.turn.rotated(p * (th.size * 0.94)),
        z,
        z,
        z,
        SlimeTex.bubble,
        rings: 3,
        k: math.min(7, cut.small),
      );
    }
    piece('relicBubbles${i + 1}', j, b, see: clear);
  }
  if (relics.isNotEmpty) {
    for (final (i, j) in SlimeSpec.fizzJoints.indexed) {
      final m = Mesher(rig.bind[j]!);
      for (var q = 0; q < 3; q++) {
        final a = q * 2.2 + i, z = s.fizzSize * (1.25 - 0.32 * q);
        _ball(
          m,
          rig.bind[j]! +
              Vector3(math.sin(a) * 1.6, (q - 1) * 2.4, math.cos(a) * 1.6) *
                  s.fizzSize,
          z,
          z,
          z,
          SlimeTex.bubble,
          rings: 3,
          k: math.min(8, cut.small),
        );
      }
      piece('fizz${i + 1}', j, m, see: clear);
    }
  }

  // A topping on its crown.
  final topAt = s.topAt;
  switch (s.top) {
    case 'sprout':
      final m = Mesher(rig.bind['crown']!);
      final len = 0.2 * fu;
      final stemTop = topAt + Vector3(0, len, 0.01 * fu);
      tubeAlong(
        m,
        [topAt - Vector3(0, 0.03 * fu, 0), stemTop],
        [0.02 * fu, 0.016 * fu],
        fwd,
        5,
        SlimeTex.stem,
        pointed: false,
      );
      for (final side in [1.0, -1.0]) {
        final l = 0.26 * fu, wd = 0.1 * fu;
        final dir = Vector3(side, 0.45, 0.1).normalized();
        final across = Vector3(0, 0, 1).cross(dir).normalized();
        // (A round leaf, its tip drooping a little.)
        const n = 7;
        Vector3 at(int q, double x) {
          final t = q / n;
          return stemTop +
              dir * (l * t) -
              Vector3(0, 0.05 * fu * t * t, 0) +
              across * (x * wd * math.pow(math.sin(math.pi * t), 0.8));
        }

        for (final under in [false, true]) {
          for (var q = 0; q < n; q++) {
            for (final x in [-1.0, 0.0]) {
              final c = [
                (q, x),
                if (q > 0) (q, x + 1),
                (q + 1, x + 1),
                if (q + 1 < n) (q + 1, x),
              ];
              m.face(
                [for (final (r, y) in c) at(r, y)],
                [
                  for (final (r, y) in c)
                    SlimeTex.leaf.at(
                      0.02 + 0.96 * r / n,
                      0.5 + 0.4 * y * math.sin(math.pi * r / n),
                    ),
                ],
                inside: at(q, 0) + Vector3(0, (under ? 0.1 : -0.1) * fu, 0),
              );
            }
          }
        }
      }
      piece('sprout', 'crown', m);
    case 'leafcrown':
      // Leaves lying out over its top from a short stalk, their tips turned up.
      final m = Mesher(rig.bind['crown']!);
      final from = topAt + Vector3(0, 0.012 * fu, 0);
      const leaves = 7, n = 4;
      for (var i = 0; i < leaves; i++) {
        final a = 2 * math.pi * (i + 0.24 * slimeHash(i, 1, 71)) / leaves;
        final out = Vector3(math.sin(a), 0, math.cos(a));
        final side = Vector3(out.z, 0, -out.x);
        final l = s.radius * (0.62 + 0.16 * slimeHash(i, 2, 71));
        final wd = l * 0.25, tip = 0.05 + 0.13 * slimeHash(i, 3, 71);
        // (Over the top where it lies on it; free of it past the edge.)
        Vector3 at(int q, double x) {
          final t = q / n;
          final wide = q == n
              ? 0.0
              : 0.35 + 0.65 * math.sin(math.pi * math.min(1, t * 1.15));
          final p = from + out * (l * t) + side * (x * wd * wide);
          final on = s.contains(Vector3(p.x, s.height * 0.6, p.z))
              ? s.topOver(Vector3(p.x, s.height * 0.6, p.z))
              : 0.0;
          p.y =
              math.max(from.y, on + 0.014 * fu) +
              l * (0.10 * math.sin(math.pi * t) + tip * t * t) -
              x.abs() * wd * 0.22;
          return p;
        }

        for (final under in [false, true]) {
          for (var q = 0; q < n; q++) {
            for (final x in const [-1.0, 0.0]) {
              final c = [
                (q, x),
                (q, x + 1),
                (q + 1, x + 1),
                if (q + 1 < n) (q + 1, x),
              ];
              m.face(
                [for (final (r, y) in c) at(r, y)],
                [
                  for (final (r, y) in c)
                    SlimeTex.leaf.at(0.02 + 0.96 * r / n, 0.5 + 0.45 * y),
                ],
                inside:
                    at(q, 0) + Vector3(0, (under ? 0.2 : -0.2) * s.radius, 0),
              );
            }
          }
        }
      }
      tubeAlong(
        m,
        [
          from - Vector3(0, 0.02 * fu, 0),
          from + Vector3(0, 0.09 * fu, 0),
          from + Vector3(0.03 * fu, 0.17 * fu, -0.02 * fu),
        ],
        [0.032 * fu, 0.022 * fu, 0.026 * fu],
        fwd,
        6,
        SlimeTex.stem,
        pointed: false,
      );
      piece('leafcrown', 'crown', m);
    case 'cherry':
      final m = Mesher(rig.bind['crown']!);
      final r = 0.13 * fu;
      final c = topAt + Vector3(0, r * 0.75, 0);
      _ball(m, c, r, r * 0.92, r, SlimeTex.cherry, rings: 8, k: 14);
      tubeAlong(
        m,
        [
          c + Vector3(0, r * 0.8, 0),
          c + Vector3(0.02 * fu, r * 1.6, -0.03 * fu),
          c + Vector3(0.07 * fu, r * 2.3, -0.08 * fu),
        ],
        [0.012 * fu, 0.011 * fu, 0.01 * fu],
        fwd,
        4,
        SlimeTex.stem,
        pointed: false,
      );
      piece('cherry', 'crown', m);
    case 'snowcap':
      final m = skinned();
      final ck = k;
      final off = 0.012 * fu + 0.004 * u;
      double edge(double a) =>
          0.7 +
          0.06 * math.sin(a * 5 + 0.4) +
          0.025 * (1 + math.sin(a * 8 + 1.7));
      final rows = [0.0, 0.3, 0.55, 0.75, 0.9, 1.0];
      List<Vector3> ring(int ri) => [
        for (var i = 0; i < ck; i++)
          () {
            final a = ang(i), e = edge(a);
            final t = e + (0.98 - e) * rows[ri];
            return s.point(t, a) + s.normal(t, a) * off;
          }(),
      ];
      final rs = [for (var ri = 0; ri < rows.length; ri++) ring(ri)];
      final apex = s.topAt + Vector3(0, off, 0);
      for (var ri = 0; ri + 1 < rows.length; ri++) {
        for (var i = 0; i < ck; i++) {
          final i1 = (i + 1) % ck;
          final pts = [rs[ri][i], rs[ri][i1], rs[ri + 1][i1], rs[ri + 1][i]];
          m.face(
            pts,
            [
              SlimeTex.snow.at(across(i), 1 - rows[ri]),
              SlimeTex.snow.at(across(i + 1), 1 - rows[ri]),
              SlimeTex.snow.at(across(i + 1), 1 - rows[ri + 1]),
              SlimeTex.snow.at(across(i), 1 - rows[ri + 1]),
            ],
            inside: s.coreJoint,
            weights: [for (final p in pts) w(p)],
          );
        }
      }
      final lr = rs.last;
      for (var i = 0; i < ck; i++) {
        final i1 = (i + 1) % ck;
        m.face(
          [lr[i], lr[i1], apex],
          [
            SlimeTex.snow.at(across(i), 0.05),
            SlimeTex.snow.at(across(i + 1), 0.05),
            SlimeTex.snow.at(0.5, 0.01),
          ],
          inside: s.coreJoint,
          weights: [
            w(lr[i]),
            w(lr[i1]),
            const {'crown': 1.0},
          ],
        );
      }
      piece('snowcap', 'body', m);
    case 'feelers':
      final m = Mesher(rig.bind['crown']!);
      final len = 0.42 * fu;
      for (final side in [1.0, -1.0]) {
        final base = s.point(0.94, side * 0.5) - Vector3(0, 0.02 * fu, 0);
        final dir = Vector3(0.35 * side, 1, 0.35).normalized();
        final mid = base + dir * (len * 0.55);
        final tip =
            mid + Vector3(0.2 * side, 1, 0.75).normalized() * (len * 0.45);
        tubeAlong(
          m,
          curveThrough([base, mid, tip], 4),
          stepsBetween([0.025 * fu, 0.02 * fu, 0.016 * fu], 4),
          fwd,
          7,
          SlimeTex.horn,
          pointed: false,
        );
        _ball(
          m,
          tip,
          0.05 * fu,
          0.05 * fu,
          0.05 * fu,
          SlimeTex.cherry,
          k: 10,
          rings: 6,
        );
      }
      piece('feelers', 'crown', m);
    case 'horns':
      final m = skinned();
      final len = 0.38 * fu;
      for (final side in [1.0, -1.0]) {
        final a = side * 0.65;
        final base = s.point(0.84, a) - s.normal(0.84, a) * (0.03 * fu);
        final o = Vector3(math.sin(a), 0, 0).normalized();
        final p1 = base + (o * 0.6 + up).normalized() * (len * 0.4);
        final p2 = p1 + (o * 0.3 + up - fwd * 0.6).normalized() * (len * 0.35);
        final p3 = p2 + (up * 0.2 - fwd).normalized() * (len * 0.3);
        // (Its foot lies on the jelly and goes with it, the rest with the
        // crown.)
        final along = curveThrough([base, p1, p2, p3], 3);
        _skinTube(
          m,
          along,
          stepsBetween([0.07 * fu, 0.055 * fu, 0.035 * fu, 0.01 * fu], 3),
          [
            for (var i = 0; i < along.length; i++)
              i == 0 ? s.weightsAt(0.84, a) : const {'crown': 1.0},
          ],
          SlimeTex.horn,
          k: k < 18 ? 4 : (k < 22 ? 5 : 9),
          seat: (q, o) => s.seat(q, o, 0.2 * fu),
        );
      }
      piece('horns', 'body', m);
    case 'spikes':
      final m = skinned();
      final rows = [
        (0.99, 0.0),
        (0.9, math.pi),
        (0.78, math.pi),
        (0.64, math.pi),
        (0.5, math.pi),
      ];
      for (final (i, (t, a)) in rows.indexed) {
        final len = fu * (0.3 - 0.04 * i);
        final p = s.point(t, a), n = s.normal(t, a);
        m.defaultWeights = s.weightsAt(t, a);
        thornAt(
          m,
          p - n * (len * 0.12),
          n + up * 0.3,
          -fwd,
          len,
          len * 0.25,
          SlimeTex.spike,
          k: cut.thorn + 1,
          seat: (q, o) => s.seat(q, o, len),
        );
      }
      m.defaultWeights = null;
      piece('spikes', 'body', m);
  }

  return pieces;
}

/// The whole of [s]: its [body], its element's [lights] at [seats], its
/// skeleton, moves, paint and facts.
MonsterModel _model(
  SlimeSpec s,
  SlimeRig rig,
  FacetLook look,
  List<MonsterPiece> body,
  List<ElementSeat> seats,
  ({List<MonsterJoint> joints, List<MonsterPiece> pieces})? lights,
  List<RockSeat> rocks,
) {
  final u = s.u, h = s.height, fu = s.faceU;
  final pieces = [...body];

  // Moves, baked.
  final low = _lowPoints(pieces, rig);
  var clips = <MonsterClip>[for (final mv in slimeMoves) _bake(rig, mv, low)];

  // Stones, where none of them reaches the ground in any move: it lies on
  // its jelly, never on them.
  var stones = const <RockSeat>[];
  if (rocks.isNotEmpty) {
    shrinkUvs(pieces);
    final used = pieces.fold(0, (n, p) => n + p.mesh.triangleCount);
    final made = rockPieces(
      _rockSeats(s, clear: _offGround(rig, clips)),
      (j) => rig.bind[j]!,
      slimeBudget - used,
    );
    pieces.addAll(made.pieces);
    stones = made.seats;
  }

  // An element's lights, each on a joint of its own.
  final joints = [
    for (final j in rig.joints) MonsterJoint(j, rig.parent[j], rig.bind[j]!),
  ];
  if (lights != null) {
    joints.addAll(lights.joints);
    pieces.addAll(lights.pieces);
    clips = burnClips(clips, joints, seats);
  }

  // Attach points.
  final attach = [
    MonsterAttach('mouth', 'jaw', s.mouthNormal * (0.05 * fu)),
    MonsterAttach('core', 'inside', Vector3.zero()),
    MonsterAttach(
      'head_top',
      'crown',
      s.topAt - s.crownJoint + Vector3(0, 0.02 * u, 0),
    ),
    MonsterAttach('back', 'sideB', Vector3.zero()),
    // (What it lashes with: its first tendril's tip, or, with none long
    // enough, its own front.)
    if (s.lashes)
      MonsterAttach(
        'lash',
        SlimeRig.tendrilJoints(0).last,
        s.tendrilList[0].points[3] - s.tendrilList[0].points[2],
      )
    else
      MonsterAttach('lash', 'sideF', Vector3.zero()),
  ];

  final scale = look.textureScale;
  var page = paintSlimePage(s, scale);
  var size = (slimePageTexels * scale).round();
  var glowMap = paintElementSkin(
    s.design,
    page,
    size,
    scale,
    _elementPatches(s),
    struck: _nerves,
  );
  if (rocks.isNotEmpty) {
    page = widenForRock(
      s.design,
      page,
      size,
      scale,
      own: s.design.colors['jelly']!,
    );
    glowMap = widenGlow(glowMap, size);
    size *= 2;
  }
  final model = MonsterModel(
    design: s.design,
    look: look,
    joints: joints,
    pieces: pieces,
    page: page,
    pageSize: size,
    glowPage: seats.isEmpty ? null : paintElementPage(s.design, scale),
    glowPageSize: seats.isEmpty ? 0 : elementPageTexels * scale,
    glowMap: glowMap,
    cutOut: s.relics.any((t) => t.stage != relicWhole),
    effects: elementEffects(s.design, [('core', 2.2 * math.max(s.radius, h))]),
    clips: clips,
    attach: attach,
    facts: {},
  );
  final (lo, hi) = elementBodyBounds(model);
  model.facts.addAll({
    'rig': 'slime',
    'shape': s.shape,
    'finish': s.finish,
    'surface': s.surface,
    'inside': s.inside,
    if (s.relics.isNotEmpty)
      'swallowed': [
        for (final (i, t) in s.relics.indexed)
          if (pieces.any((p) => p.name == 'relic${i + 1}'))
            {
              'thing': t.kind,
              'joint': SlimeSpec.relicJoints[i],
              'digested': const ['whole', 'part', 'most'][t.stage],
            },
      ],
    'tendrils': s.tendrils,
    if (s.maw) 'maw': true,
    if (s.beats.isNotEmpty) 'veinJoints': beatJoints(s),
    'height': hi.y,
    'bodyHeight': h,
    'width': hi.x - lo.x,
    'sizeClass': slimeSizeClass(h),
    if (hasElement(s.design))
      'element': elementFacts(s.design, seats, rocks: stones),
  });
  return model;
}

/// The cells of the element skin's pattern round half of a slime and down
/// it.
const _nerveAcross = 11.0, _nerveDown = 9.0;

/// Where its nerves start: a ring round its crown, each running down it.
/// (Ahead is round it, from its front to its back; up is up.)
const _nerves = <FernRoot>[
  (z: 0.6, y: 8.6, runs: [(-1.35, 8.0)]),
  (z: 2.9, y: 8.8, runs: [(-1.7, 8.4)]),
  (z: 5.2, y: 8.6, runs: [(-1.5, 8.2)]),
  (z: 7.6, y: 8.8, runs: [(-1.65, 8.4)]),
  (z: 10.0, y: 8.6, runs: [(-1.45, 8.0)]),
];

/// Where an element's skin goes on the page: the jelly, and its tendrils
/// and foot, which are cut from the same.
List<ElementPatch> _elementPatches(SlimeSpec s) => [
  ElementPatch(
    SlimeTex.bodyOf(s),
    22,
    9,
    round: true,
    // (Both ways round from the front, the same: they meet at the back.)
    place: elementOf(s.design.parts['elementSkin']) == 'rock'
        // (Stone: where it is in the block itself.)
        ? (u, v) {
            final at = s.point(1 - v, (u - 0.5) * 2 * math.pi);
            return at * (3.5 / s.radius) + Vector3(20, 0, 0);
          }
        : (u, v) => Vector3(
            0,
            (1 - v) * _nerveDown,
            (u - 0.5).abs() * 2 * _nerveAcross,
          ),
    // (Clear of its face.)
    much: (u, v) {
      if (elementOf(s.design.parts['elementSkin']) == 'rock') return 1;
      final a = (u - 0.5).abs() * 2 * math.pi;
      final face = math.exp(
        -math.pow(a / 0.62, 4) - math.pow((v - 0.5) / 0.32, 4),
      );
      return 1 - 0.8 * face;
    },
  ),
];

/// Where the lights of [s]'s element are: rows of them down its sides and
/// back like a comb jelly's, and one at the end of each long tendril.
List<ElementSeat> _elementSeats(SlimeSpec s, SlimeRig rig) {
  if (!elementSeatGroups(s.design).contains('light')) return const [];
  final out = <ElementSeat>[];
  final r = s.lightSize;
  for (final (i, row) in SlimeSpec.lightRows.indexed) {
    for (final side in const [1.0, -1.0]) {
      for (final (n, t) in SlimeSpec.lightUps.indexed) {
        final a = side * row;
        // (Never over an eye.)
        final at = s.point(t, a);
        if (s.eyes.any((e) => (e.at - at).length < e.radius * 1.1 + r * 1.5)) {
          continue;
        }
        out.add(
          ElementSeat(
            'row',
            'body',
            at,
            s.normal(t, a),
            // (Small enough low down to stay off the ground as it splats.)
            math.min(
              r * (1.15 - 0.16 * (n - 1.5).abs()),
              (s.isBlock ? 0.17 : 0.3) * t * s.height,
            ),
            wide: 1.35,
            kind: 'light',
            follow: s.weightsAt(t, a),
            phase: 0.13 * n + 0.09 * i,
          ),
        );
      }
    }
  }
  for (final (i, t) in s.tendrilList.indexed) {
    final tip = SlimeRig.tendrilJoints(i).last;
    final way = (t.points.last - t.points[t.points.length - 2]).normalized();
    out.add(
      ElementSeat(
        'tip',
        tip,
        // (On its very end: a pointed one runs on past its last joint.)
        t.points.last +
            way *
                (s.tendrils == 'nubs' || s.tendrils == 'arms'
                    ? t.radii.last
                    : (t.points.last - t.points[t.points.length - 2]).length *
                          0.3),
        way,
        r * 1.1,
        kind: 'light',
        phase: 0.65 + 0.05 * i,
      ),
    );
  }
  return out;
}

/// Where stones grow on [s], the biggest first: on its crown and its
/// shoulders, clear of its face and high enough to stay off the ground as
/// it melts.
///
/// One that is not [clear] sits further up, then smaller, or is left out.
List<RockSeat> _rockSeats(SlimeSpec s, {bool Function(RockSeat seat)? clear}) {
  final groups = elementSeatGroups(s.design);
  final kind = const [
    'geode',
    'crystal',
    'gold',
  ].where(groups.contains).firstOrNull;
  if (kind == null) return const [];
  final k = s.design.sizes['elementSize'] ?? 1.0;
  final big = math.sqrt(s.radius * s.height) * k;
  final out = <RockSeat>[];
  // (A block is broken open on its faces, the biggest where its mouth would
  // be.)
  final faced = kind == 'geode' && s.isBlock;
  for (final (t, a, f)
      in faced
          ? const [
              (0.5, 0.06, 1.3),
              (0.54, 1.5, 0.95),
              (0.97, -2.4, 0.9),
              (0.46, -1.7, 0.62),
              (0.6, 2.95, 0.8),
            ]
          : const [
              (0.97, 0.5, 1.0),
              (0.6, 1.5, 0.95),
              (0.62, -2.5, 0.8),
              (0.72, -1.35, 0.7),
              (0.55, 2.6, 0.6),
              (0.86, -0.6, 0.5),
            ]) {
    // (No wider than a body that narrows can carry.)
    final r = math.min(
      big *
          f *
          switch (kind) {
            'geode' => 0.38,
            'gold' => 0.33,
            _ => 0.24,
          },
      s.isBlock ? double.infinity : 0.62 * f * s.radiusAt(0.8, a),
    );
    RockSeat? seat(double t, double r) {
      final at = s.point(t, a), n = s.normal(t, a);
      if (s.eyes.any((e) => (e.at - at).length < e.radius + r)) return null;
      if (s.design.parts['mouth'] != 'none' && n.z > 0.7 && a.abs() < 0.5) {
        return null;
      }
      var x = Vector3(0, 1, 0).cross(n);
      if (x.length < 0.2) x = Vector3(1, 0, 0) - n * n.x;
      x.normalize();
      final y = n.cross(x);
      // (A round one falls away under it; a crystal stands a little way into
      // clear jelly, its foot seen through it.)
      final round = s.isBlock ? 0.0 : 0.5 / s.radius;
      final sink = kind == 'crystal' && s.finish != 'solid' ? 0.5 * r : 0.0;
      return RockSeat(
        kind,
        'body',
        r,
        (p, q, lift) =>
            at + x * p + y * q + n * (lift - sink - (p * p + q * q) * round),
        seed: out.length + 3,
        small: f < 0.65,
        long: kind == 'geode' && f == 1 ? 1.2 : 1,
        flat: faced ? 0.45 : 0.7,
        follow: s.weightsOf,
      );
    }

    final first = seat(t, r);
    if (first == null) continue;
    if (clear == null || clear(first)) {
      out.add(first);
      continue;
    }
    // (Not into one that is there.)
    bool free(RockSeat q) => out.every(
      (o) => (o.on(0, 0, 0) - q.on(0, 0, 0)).length > 0.85 * (o.size + q.size),
    );
    search:
    for (final less in const [1.0, 0.75, 0.55]) {
      for (var up = t; up <= 0.98; up += 0.07) {
        final q = seat(up, r * less);
        if (q == null || !free(q) || !clear(q)) continue;
        out.add(q);
        break search;
      }
    }
  }
  return out;
}

/// Whether a stone keeps off the ground as it stands and at every key of
/// [clips].
bool Function(RockSeat seat) _offGround(SlimeRig rig, List<MonsterClip> clips) {
  final s = rig.spec;
  final worlds = <(Map<String, Matrix4>, double)>[
    ({for (final j in rig.joints) j: Matrix4.translation(rig.bind[j]!)}, 0.0),
  ];
  for (final c in clips) {
    final lift = slimeMove(c.id)!.lift, n = c.times.length - 1;
    for (var i = 0; i <= n; i++) {
      final world = <String, Matrix4>{};
      for (final j in rig.joints) {
        final up = rig.parent[j], r = c.rotations[j]!;
        final at = up == null ? c.rootPlace : c.places[j];
        final local = Matrix4.compose(
          at == null
              ? rig.bind[j]! - rig.bind[up]!
              : Vector3(at[i * 3], at[i * 3 + 1], at[i * 3 + 2]),
          Quaternion(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]),
          Vector3.all(1),
        );
        world[j] = up == null ? local : world[up]! * local;
      }
      final share = c.loop && i == n ? 0.0 : c.times[i] / c.duration;
      worlds.add((world, 0.002 * s.u + (lift?.call(s, share) ?? 0)));
    }
  }
  return (seat) {
    final low = _lowPoints(
      rockPieces([seat], (j) => rig.bind[j]!, slimeBudget).pieces,
      rig,
    );
    return worlds.every((w) => slimeLowest(rig, w.$1, low) >= w.$2);
  };
}

/// Points that can touch the ground: every corner of every piece, as each
/// joint it follows holds it.
class _Low {
  _Low(this.joints, this.at, this.follows);
  final List<String> joints;

  /// For each joint a corner follows: where the corner is to it (x, y, z), and
  /// how much it follows it.
  final Float64List at;

  /// The joint (an index into [joints]) each of those is, and after a
  /// corner's last, [_end].
  final Int32List follows;
  static const _end = 1 << 16;
}

_Low _lowPoints(List<MonsterPiece> pieces, SlimeRig rig) {
  final names = rig.joints;
  final no = {for (final (i, j) in names.indexed) j: i};
  final at = <double>[], follows = <int>[];
  void add(Vector3 v, int joint, double weight, bool last) {
    at.addAll([v.x, v.y, v.z, weight]);
    follows.add(joint + (last ? _Low._end : 0));
  }

  for (final p in pieces) {
    // (Eyes that ride on the skin are kept off the ground by themselves.)
    if (p.name == 'eyes' && rig.eyeSeats.isNotEmpty) continue;
    final pos = p.mesh.positions;
    final seen = <(int, int, int)>{};
    final skin = p.skin;
    final bind = rig.bind[p.joint]!;
    for (var i = 0; i + 2 < pos.length; i += 3) {
      final key = (
        (pos[i] * 1e4).round(),
        (pos[i + 1] * 1e4).round(),
        (pos[i + 2] * 1e4).round(),
      );
      if (!seen.add(key)) continue;
      final v = Vector3(pos[i], pos[i + 1], pos[i + 2]);
      if (skin == null) {
        add(v, no[p.joint]!, 1, true);
        continue;
      }
      final k = i ~/ 3;
      final on = [
        for (var q = 0; q < 4; q++)
          if (skin.weight[k * 4 + q] > 0) q,
      ];
      for (final q in on) {
        final j = skin.joints[skin.index[k * 4 + q]];
        add(
          v + bind - rig.bind[j]!,
          no[j]!,
          skin.weight[k * 4 + q],
          q == on.last,
        );
      }
    }
  }
  return _Low(names, Float64List.fromList(at), Int32List.fromList(follows));
}

/// The lowest point of the slime in [world] (joint matrices).
double slimeLowest(SlimeRig rig, Map<String, Matrix4> world, Object low) {
  final l = low as _Low;
  // (Only how high: one row of each joint's matrix.)
  final rows = Float64List(l.joints.length * 4);
  for (final (i, j) in l.joints.indexed) {
    final m = world[j]!.storage;
    for (var q = 0; q < 4; q++) {
      rows[i * 4 + q] = m[q * 4 + 1];
    }
  }
  final at = l.at, follows = l.follows;
  var lo = double.infinity, y = 0.0;
  for (var i = 0; i < follows.length; i++) {
    final f = follows[i], r = (f & (_Low._end - 1)) * 4, k = i * 4;
    y +=
        at[k + 3] *
        (rows[r] * at[k] +
            rows[r + 1] * at[k + 1] +
            rows[r + 2] * at[k + 2] +
            rows[r + 3]);
    if (f >= _Low._end) {
      if (y < lo) lo = y;
      y = 0;
    }
  }
  return lo;
}

/// Where what it has swallowed is in [pose] (into [places] and [turns]): with
/// the jelly round it, a little late, and the bubbles on their way up, swelling
/// as they leave and gone at the top ([scaled]).
void _float(
  SlimeRig rig,
  double at,
  double duration,
  SlimePose Function(double t) told,
  SlimePose pose,
  Map<String, Vector3> places,
  Map<String, Quaternion> turns,
  int key,
  int last,
  Map<String, Float32List> scaled,
) {
  final s = rig.spec, relics = s.relics;
  if (relics.isEmpty) return;
  final world = rig.world(pose);
  final back = world['body']!.clone()..invert();
  final k = at / duration;
  double ease(double x) => x <= 0 ? 0 : (x >= 1 ? 1 : x * x * (3 - 2 * x));
  // (No lag where a move takes over from another.)
  final late = slimeLag(s) * ease(k / 0.12) * ease((1 - k) / 0.12);
  final before = told(math.max(0, at - late))..offset.setZero();
  final now = told(at)..offset.setZero();
  final wasAt = rig.world(before), isAt = rig.world(now);
  for (final (i, t) in relics.indexed) {
    final j = SlimeSpec.relicJoints[i];
    final sway =
        0.1 * math.sin(2 * math.pi * k + i) - 0.1 * math.sin(i.toDouble());
    final turn = turns[j] =
        Quaternion.axisAngle(Vector3(0, 1, 0), sway) *
        Quaternion.axisAngle(Vector3(1, 0, 0), 0.7 * before.pitch) *
        Quaternion.axisAngle(Vector3(0, 0, 1), -0.7 * before.roll);
    // (In, where the jelly round it is drawn in.)
    final rest = [for (final q in s.thingHull(t)) q - t.at];
    // (Turned as its joint turns it.)
    final turned = Matrix4.compose(Vector3.zero(), turn, Vector3.all(1));
    final mid = rig.jellyAt(world, t.at);
    var pull = 1.0;
    for (final q in rest) {
      final far = turned.transformed3(q)..y = 0;
      if (far.length < 0.25 * t.size) continue;
      final got = rig.jellyAt(world, t.at + q) - mid
        ..y = 0;
      pull = math.min(pull, got.length / far.length);
    }
    // (Half how tall it stands, as it lies now.)
    var half = 0.0;
    for (final q in rest) {
      half = math.max(
        half,
        turned.transformed3(Vector3(q.x * pull, q.y, q.z * pull)).y.abs(),
      );
    }
    final (p, room) = rig.floats(world, t.at, half, rig.relicColumns[i]);
    final slip = rig.jellyAt(wasAt, t.at) - rig.jellyAt(isAt, t.at)
      ..y = 0;
    final most = 0.05 * s.radius;
    if (slip.length > most) slip.scale(most / slip.length);
    places[j] = back.transformed3(p + slip);
    // (Pressed flat with the jelly where that is thinner than it is.)
    final press = math.min(1.0, 0.84 * room / (2 * half));
    final o = scaled.putIfAbsent(j, () => Float32List((last + 1) * 3));
    o[key * 3] = o[key * 3 + 2] = pull;
    o[key * 3 + 1] = press;
  }
  final rounds = math.max(1, (duration / 2.4).round());
  for (final (i, j) in SlimeSpec.fizzJoints.indexed) {
    final (from, to) = s.fizz(i);
    final f = (k * rounds + i / 3) % 1.0;
    final p = Vector3(
      from.x + 0.03 * s.radius * math.sin(f * 9 + i),
      from.y + (to - from.y) * f,
      from.z,
    );
    places[j] = back.transformed3(
      rig.floats(world, p, 3.2 * s.fizzSize, rig.columns([p])).$1,
    );
    final z = 0.001 + 0.999 * ease(f / 0.16) * ease((1 - f) / 0.07);
    final o = scaled.putIfAbsent(j, () => Float32List((last + 1) * 3));
    o[key * 3] = o[key * 3 + 1] = o[key * 3 + 2] = z;
  }
}

/// [pose], pressed no flatter and its mouth no wider than its foot still
/// stands on the ground: what is in its mouth, and its chin, hang no more than
/// a little below that.
SlimePose _kept(SlimeRig rig, SlimePose pose, _Low low) {
  final most = 0.019 * rig.spec.u;
  bool stands(SlimePose p) =>
      p.offset.y - slimeLowest(rig, rig.world(p), low) <= most;
  if (stands(pose)) return pose;
  SlimePose less(double k) =>
      pose.swung(squash: -k * math.max(0, pose.squash), jaw: -k * pose.jaw);
  var on = 0.0, off = 1.0;
  for (var i = 0; i < 10; i++) {
    final k = (on + off) / 2;
    stands(less(k)) ? off = k : on = k;
  }
  return less(off);
}

MonsterClip _bake(SlimeRig rig, SlimeMove mv, _Low low) {
  final s = rig.spec;
  final duration = mv.duration(s);
  final n = (duration * monsterClipFps).ceil();
  final told = slimeJelly(rig, mv);
  final times = Float32List(n + 1);
  final rot = <String, Float32List>{
    for (final j in rig.joints) j: Float32List((n + 1) * 4),
  };
  final place = Float32List((n + 1) * 3);
  final moved = <String, Float32List>{};
  final prev = <String, Quaternion>{};
  final scaled = <String, Float32List>{};
  for (var i = 0; i <= n; i++) {
    final t = math.min(duration, i / monsterClipFps);
    times[i] = t;
    // (A loop's last key is its first.)
    final at = mv.loop && i == n ? 0.0 : t;
    final pose = _kept(rig, told(at), low);
    // On the ground (its lowest point just on it), or hopping above it.
    final target = 0.002 * s.u + (mv.lift?.call(s, at / duration) ?? 0);
    for (var k = 0; k < 3; k++) {
      final lo = slimeLowest(rig, rig.world(pose), low);
      if ((lo - target).abs() < 1e-4 * s.u) break;
      pose.offset.y -= lo - target;
    }
    final (places, turns) = rig.local(pose);
    _float(rig, at, duration, told, pose, places, turns, i, n, scaled);
    for (final e in rig.sizes(pose).entries) {
      scaled.putIfAbsent(e.key, () => Float32List((n + 1) * 3)).setAll(i * 3, [
        e.value.x,
        e.value.y,
        e.value.z,
      ]);
    }
    if (rig.eyeSeats.isNotEmpty) {
      final world = rig.world(pose), root = world['body']!;
      final back = Matrix4.inverted(root);
      final unturn = Quaternion.fromRotation(back.getRotation());
      for (final e in rig.eyeSeats) {
        // (Nor lower than its foot while that is off the ground.)
        final (to, turn) = e.ride(
          world,
          0.003 * s.u + (mv.lift?.call(s, at / duration) ?? 0),
        );
        places[e.joint] = back.transformed3(to);
        turns[e.joint] = unturn * turn;
      }
    }
    if (s.beats.isNotEmpty) {
      beatVeins(
        rig,
        at,
        duration,
        mv.group == 'battle',
        rig.world(pose),
        places,
        i,
        n,
        scaled,
      );
    }
    final root = places['body']!;
    place[i * 3] = root.x;
    place[i * 3 + 1] = root.y;
    place[i * 3 + 2] = root.z;
    for (final e in places.entries) {
      if (e.key == 'body') continue;
      final o = moved.putIfAbsent(e.key, () => Float32List((n + 1) * 3));
      o[i * 3] = e.value.x;
      o[i * 3 + 1] = e.value.y;
      o[i * 3 + 2] = e.value.z;
    }
    for (final j in rig.joints) {
      final q = turns[j] ?? Quaternion.identity();
      final p = prev[j];
      if (p != null && p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w < 0) {
        q.setValues(-q.x, -q.y, -q.z, -q.w);
      }
      prev[j] = q;
      final o = rot[j]!;
      o[i * 4] = q.x;
      o[i * 4 + 1] = q.y;
      o[i * 4 + 2] = q.z;
      o[i * 4 + 3] = q.w;
    }
  }
  final (speed, offset) = slimeRoot(s, mv.id);
  return MonsterClip(
    id: mv.id,
    label: mv.label,
    duration: duration,
    loop: mv.loop,
    group: mv.group,
    times: times,
    rotations: rot,
    rootPlace: place,
    places: moved,
    scales: scaled,
    events: [
      for (final (k, what, where) in mv.events) (k * duration, what, where),
    ],
    rootSpeed: speed,
    rootOffset: offset,
  );
}
