/// A scorpion or a crab made out of stones: every claw, leg, tail and shell
/// piece a chunk of rock, cut from the build's own measurements and carried
/// by its own joint.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../mesher.dart';
import '../model.dart';
import '../rock_body.dart';
import '../spider/spec.dart' show Lofted;
import 'moves.dart';
import 'paint.dart';
import 'rig.dart';
import 'spec.dart';

/// Its picture's page, in texels (its own in one corner).
const _texels = 256.0;

/// All of [s] in stone, its stones cut plainer until it takes [most]
/// triangles or fewer.
List<MonsterPiece> stoneBody(
  ScorpionCrabSpec s,
  ScorpionCrabRig rig, {
  int most = 3190,
}) => stoneParts(s, rig, most: most).$1;

/// The same, and every stone of it with the joint that carries it (where it
/// is with no joint turned, in the world).
(List<MonsterPiece>, List<(String, Stone)>) stoneParts(
  ScorpionCrabSpec s,
  ScorpionCrabRig rig, {
  int most = 3190,
}) {
  for (var plain = 0; ; plain++) {
    int count((List<MonsterPiece>, List<(String, Stone)>) made) =>
        made.$1.fold(0, (n, p) => n + p.mesh.triangleCount);
    // (Fitting them to each other takes time, and never leaves fewer.)
    if (plain < 8 && count(_stones(s, rig, plain, fit: false)) > most) continue;
    final made = _stones(s, rig, plain);
    final n = count(made);
    if (n <= most || plain == 8) return made;
  }
}

/// How far [q] turns, and which way.
double _bend(Quaternion q) {
  final v = Vector3(q.x, q.y, q.z) * (q.w < 0 ? -2.0 : 2.0);
  return v.length * (v.x + v.y * 0.7 + v.z * 0.4 < 0 ? -1 : 1);
}

/// Where the point of the sting of [t] is, with a tail of many pieces (the
/// body's space).
Vector3 stoneSting(TailSpec t) {
  final d = t.points[6] - t.points[5];
  final back = Vector3(0, math.cos(t.tipTheta), -math.sin(t.tipTheta));
  return t.points[6] + d * 0.45 - back * (d.length * 0.22);
}

(List<MonsterPiece>, List<(String, Stone)>) _stones(
  ScorpionCrabSpec s,
  ScorpionCrabRig rig,
  int plain, {
  bool fit = true,
}) {
  final u = s.u, body = rig.bodyRest;
  final cut = Rubble(41, plain: plain);
  final all = <(String, Stone)>[];
  final shade = <double Function(Vector3)?>[];

  /// The knobs that stones of a joint run into: their middle, how thick.
  final knobs = <(String, Vector3, double)>[];
  final eyes = <(String, Vector3, Vector3, double)>[];
  void lay(String joint, Stone stone) {
    all.add((joint, stone));
    shade.add(null);
  }

  /// A stone for a bone from [a] to [b]: dark where it runs into the next.
  void bone(String joint, Vector3 a, Vector3 b, Stone stone) {
    final d = b - a, l2 = d.length2;
    all.add((joint, stone));
    shade.add((p) {
      final t = ((p - a).dot(d) / l2 - 0.5).abs() * 2;
      return 1 - 0.45 * ((t - 0.62) / 0.5).clamp(0.0, 1.0);
    });
  }

  /// [l] broken into stones about its ([sv], [a]) [sites], [deep] uneven.
  List<Stone> broken(
    String joint,
    Lofted l,
    List<(double, double)> sites,
    double deep, {
    List<Cut> more = const [],
    List<double> along = const [-0.85, -0.45, 0.0, 0.45, 0.85],
  }) {
    final pts = [
      for (var i = -5; i <= 5; i++)
        for (var k = 0; k < 12; k++) l.point(i / 5.4, k * math.pi / 6) + body,
    ];
    final ways = [
      for (final sv in along)
        for (var k = 0; k < 6; k++)
          l.normal(sv, (k + (sv.abs() > 0.4 ? 0.5 : 0.0)) * math.pi / 3),
      Vector3(0, 0, 1),
      Vector3(0, 0, -1),
      Vector3(0, -1, 0),
    ];
    final mid = l.centre + body;
    final made = cut.broken(
      hullOf(pts, ways),
      [for (final (sv, a) in sites) mid + (l.point(sv, a) + body - mid) * 0.62],
      mid,
      l.length + l.width + l.height,
      deep,
      more: more,
    );
    for (final q in made) {
      lay(joint, q);
    }
    return made;
  }

  // ------------------------------------------------------ shell and back
  final sh = s.shell;
  final shell = broken('body', sh, const [
    (0.72, 0.75),
    (0.66, -0.8),
    (0.12, 0.1),
    (0.02, 1.45),
    (0.1, -1.4),
    (-0.6, 0.85),
    (-0.66, -0.6),
    (0.0, math.pi),
  ], 0.16 * sh.height);
  if (s.backJoint != null) {
    final plates = s.backPlates;
    final one = plates.length == 1;
    for (final (i, b) in plates.indexed) {
      // (Broken through between each and the next: they lie end to end.
      // The first goes in under the shell, and swings there.)
      double seam(int k) =>
          (plates[k].centre.z + plates[k + 1].centre.z) / 2 + body.z;
      final lap = 0.02 * b.height;
      final slim = one ? 1.0 : const [0.7, 0.8, 0.9][math.min(i, 2)];
      broken(
        'back',
        Lofted(
          centre: b.centre,
          length: b.length * (one ? 1.2 : 1.3),
          width: b.width * slim,
          height: b.height * slim,
          wp: b.wp,
          hp: b.hp,
          e: b.e,
          bottom: b.bottom,
          pitch: b.pitch,
        ),
        one
            ? const [
                (0.5, 0.8),
                (0.5, -0.8),
                (-0.4, 0.2),
                (-0.3, 1.5),
                (-0.3, -1.5),
              ]
            : i == 0
            ? const [(0.0, 0.0)]
            : i.isEven
            ? const [(0.0, 0.95), (0.0, -0.75)]
            : const [(0.1, 0.0), (-0.1, 1.6), (0.0, -1.6)],
        0.14 * b.height,
        along: one ? const [-0.8, -0.3, 0.3, 0.8] : const [-0.55, 0.55],
        more: [
          if (i > 0) Cut(Vector3(0, 0, 1), seam(i - 1) + lap, inner: true),
          if (i + 1 < plates.length)
            Cut(Vector3(0, 0, -1), -seam(i) + lap, inner: true),
        ],
      );
    }
    final path = [for (final p in s.spiralPath) p + body];
    for (var i = 0; i + 1 < path.length; i++) {
      final r = s.spiralRadii[i];
      final next = s.spiralRadii[i + 1];
      if (i + 2 == path.length) {
        lay('back', cut.fang(path[i], path[i + 1], r * 0.95));
      } else {
        bone(
          'back',
          path[i],
          path[i + 1],
          cut.link(path[i], r, r * 1.08, path[i + 1], next),
        );
      }
    }
  }

  // -------------------------------------------------------- eyes, mouth
  // (Out on the face of whatever stone they are in, turned a little to the
  // front, and raised until no stone stands up past
  // their rims.)
  for (final e in s.eyes) {
    final n = (e.normal.normalized() + Vector3(0, 0, 0.7)).normalized();
    final at = e.at + body, r = e.radius;
    var out = 0.0;
    for (final q in shell) {
      out = math.max(out, q.leaves(at, n) ?? 0);
    }
    var a = n.cross(Vector3(0, 1, 0));
    if (a.length < 0.1) a = Vector3(1, 0, 0);
    a.normalize();
    final b = n.cross(a);
    bool clear() => [
      for (var k = 0; k < 8; k++)
        at +
            n * (out + r * 0.3) +
            (a * math.cos(k * math.pi / 4) + b * math.sin(k * math.pi / 4)) *
                (r * 0.8),
    ].every((p) => shell.every((q) => q.out(p) > 0));
    for (var k = 0; k < 8 && !clear(); k++) {
      out += r * 0.08;
    }
    eyes.add(('body', at + n * out, n, e.radius));
  }
  for (final side in const [1.0, -1.0]) {
    final at = sh.point(0.9, side * 2.75) + body;
    lay(
      'body',
      cut.shard(
        at,
        at + Vector3(-side * 0.012 * u, -0.03 * u, 0.085 * u),
        0.028 * u,
        sides: 4,
      ),
    );
  }
  for (final e in s.stalks) {
    final at = e.base + body, end = e.end + body, j = 'eye${e.suffix}';
    lay(j, cut.link(at, e.radius * 0.95, e.radius, end, e.radius * 1.3));
    lay(j, cut.knob(end, e.radius * 1.3));
    eyes.add((j, end + e.dir * (e.radius * 1.35), e.dir, e.radius * 1.3));
  }

  // --------------------------------------------------------------- tail
  if (s.tail case final t?) {
    final pts = [for (final p in t.points) p + body], names = rig.tailJoints;
    if (pts.length > 6) {
      double knob(int i) => t.radii[i] * (i == 5 ? 1.15 : 1.05);
      for (var i = 0; i < 5; i++) {
        final a = pts[i], b = pts[i + 1], r = t.radii[i];
        final th = t.thetas[i], along = (b - a).normalized();
        final top =
            Vector3(0, math.cos(th), -math.sin(th)) *
            (t.kind == 'straight' ? -1.0 : 1.0);
        final stone = cut.link(a, r * 1.05, r * 1.26, b, knob(i + 1), up: top);
        bone(names[i], a, b, stone);
        knobs.add((i == 0 ? s.tailParent : names[i - 1], a, r * 1.05));
        if (plain > 1) continue;
        // (A plate broken up off its back, over the joint behind it.)
        lay(
          names[i],
          cut.seated([stone], r * 0.6, (k) {
            final at = a + (b - a) * 0.5 + top * (r * 0.72);
            return cut.shard(
              at,
              at + top * (r * 0.95) + along * (r * 0.7),
              k,
              back: 0.3,
              sides: 4,
              wide: 1.25,
              up: top,
            );
          }, (c, k) => (c - a).dot(top) < r * 0.9),
        );
      }
      final a = pts[5], b = pts[6], r = t.radii[5], long = (b - a).length;
      final d = (b - a) / long;
      final back = Vector3(0, math.cos(t.tipTheta), -math.sin(t.tipTheta));
      final heel = a + d * (long * 0.34) + back * (long * 0.1);
      final j = names.last;
      knobs
        ..add((names[4], a, knob(5)))
        ..add((j, heel, r * 0.95));
      bone(
        j,
        a,
        heel,
        cut.holding([
          (a, knob(5)),
          (a + (heel - a) * 0.6, r * 1.36),
          (heel, r),
        ], cut.ways(11, 0.2)),
      );
      lay(j, cut.fang(heel, stoneSting(t) + body, r * 0.95));
    } else {
      for (var i = 0; i + 1 < pts.length; i++) {
        final r = math.max(t.radii[i], 0.012 * u);
        if (i + 2 < pts.length) {
          final next = math.max(t.radii[i + 1], 0.012 * u);
          knobs.add((names[i], pts[i + 1], next));
          lay(names[i], cut.link(pts[i], r, r * 1.15, pts[i + 1], next));
        } else {
          lay(names[i], cut.fang(pts[i], pts[i + 1], r));
        }
      }
    }
  }

  // -------------------------------------------------------------- claws
  for (final c in s.claws) {
    final p = c.points(c.rest), x = c.suffix;
    final w = [
      for (final v in [p.shoulder, p.elbow, p.wrist, p.knuckle]) v + body,
    ];
    final ar = c.armRadius, pr = c.palmRadius, fr = c.fingerRadius;

    /// A stone (two, if it is long and thin) from the knob [ra] at [a] into
    /// the knob [rb] of the next at [b].
    void limb(
      String joint,
      Vector3 a,
      double ra,
      double r,
      Vector3 b,
      double rb,
    ) {
      knobs.add((joint, b, rb));
      if ((b - a).length > 4.6 * r) {
        final mid = a + (b - a) * 0.5;
        knobs.add((joint, mid, r));
        bone(joint, a, mid, cut.link(a, ra, r * 1.12, mid, r));
        bone(joint, mid, b, cut.link(mid, r, r * 1.16, b, rb));
      } else {
        bone(joint, a, b, cut.link(a, ra, r * 1.16, b, rb));
      }
    }

    final elbow = ar * 1.2, wrist = math.max(ar * 1.15, pr * 0.5);
    limb('arm$x', w[0], ar * 1.15, ar * 1.12, w[1], elbow);
    limb('fore$x', w[1], elbow, ar * 1.2, w[2], wrist);
    // The hand: two stones split from one, a third at the wrist.
    final hand = 'hand$x', long = w[3] - w[2];
    final split = (p.open + p.hinge * 0.25 + p.along * 0.1).normalized();
    final crack = split.dot(w[2] + long * 0.57 + p.open * (pr * 0.03));
    final palm = <Stone>[];
    for (final (way, k) in const [(-0.36, 1.0), (0.4, 0.94)]) {
      final side = way.sign;
      // (They start clear of the wrist, that it turns free of them.)
      final from = wrist * 0.65 / long.length;
      final f = (from + 0.5 + 0.52 * k) / 2;
      palm.add(
        cut.chunk(
          w[2] + long * f + p.open * (pr * way),
          p.open * (pr * 0.74 * k),
          p.hinge * (pr * 0.92 * k),
          p.along * (long.length * (f - from) + pr * 0.1),
          cuts: 11,
          rough: 0.2,
          more: [Cut(split * -side, -side * crack + pr * 0.015, inner: true)],
        ),
      );
      lay(hand, palm.last);
    }
    // (Its far end no corner of which comes out of the two.)
    final into = w[2] + long * 0.42;
    bone(
      hand,
      w[2],
      into,
      cut.seated(
        palm,
        pr * 0.62,
        (r) => cut.link(w[2], wrist, wrist * 1.12, into, r, at: 0.3),
        (c, _) => (c - w[2]).dot(p.along) > long.length * 0.3,
      ),
    );
    void finger(String joint, List<Vector3> q, Vector3 bite) {
      // (Bowed out, so there is a bite between the two.)
      final knee = q[1] - bite * (fr * 0.5), long = (q[2] - q[0]).length;
      final r = math.min(fr * 1.15, long * 0.26);
      knobs.add((joint, knee, r));
      bone(
        joint,
        q[0],
        knee,
        cut.link(q[0], r * 1.05, r * 1.14, knee, r, up: p.hinge),
      );
      lay(joint, cut.fang(knee, q[2], r, up: p.hinge));
    }

    finger(hand, [for (final v in p.fixed) v + body], p.open);
    // (Its tip beside the other's, not in it.)
    finger('finger$x', [
      for (final (i, v) in p.moving.indexed)
        v + body + p.open * (fr * const [0.0, 0.4, 0.9][i]),
    ], -p.open);
  }

  // ------------------------------------------------------ legs, feelers
  for (final l in s.legs) {
    final p = [
      for (final q in rig.legPoints(l, rig.restAngles[l.suffix]!)) q + body,
    ];
    final r = l.radius, x = l.suffix;
    final knee = r * 1.06, ankle = r * 0.9;
    knobs
      ..add(('body', p[0], r * 0.85))
      ..add(('thigh$x', p[1], knee))
      ..add(('shin$x', p[2], ankle));
    bone(
      'thigh$x',
      p[0],
      p[1],
      cut.link(p[0], r * 0.85, r * 1.15, p[1], knee, at: 0.58),
    );
    // (Its top end is the knee, that the two turn on.)
    bone(
      'shin$x',
      p[1],
      p[2],
      cut.link(p[1], knee, r * 1.06, p[2], ankle, at: 0.5),
    );
    lay('foot$x', cut.fang(p[2], p[3], ankle));
  }
  for (final (f, name) in [
    for (final f in s.feelers)
      (f, s.feelerKind == 'whips' ? 'whip${f.suffix}' : 'antenna${f.suffix}'),
    for (final f in s.whipTips) (f, 'whipTip${f.suffix}'),
  ]) {
    lay(name, cut.fang(f.base + body, f.end + body, f.radius * 1.2, sides: 3));
  }

  // Worn flat where one would stand in the ground.
  for (final (i, (j, q)) in all.indexed) {
    if (q.corners.every((c) => c.y >= 0)) continue;
    final flat = cutStone(q.corners.first, 20 * u, [
      for (final (_, c) in q.faces) c,
      Cut(Vector3(0, -1, 0), 0),
    ]);
    if (flat != null) all[i] = (j, flat);
  }

  // No corner out through a neighbour, however far any move bends it.
  final moments = [
    if (fit)
      for (final mv in scorpionCrabMoves)
        for (var t = 0.0; t < mv.duration; t += 0.1)
          rig.local(mv.pose(rig, t)).$2,
    // (And its tail laid out under it, on its back.)
    for (final curl in const [-0.5, -1.0, -1.6, -2.2])
      rig.local(ScPose(tailCurl: curl)).$2,
  ];
  final joints = {for (final (j, _) in all) j};
  for (final joint in fit ? joints : const <String>{}) {
    final of = <String, List<Stone>>{};
    for (final (j, q) in all) {
      (of[j] ??= []).add(q);
    }
    final kids = [
      for (final j in joints)
        if (rig.parent[j] == joint) j,
    ];
    final up = joints.contains(rig.parent[joint]) ? rig.parent[joint] : null;
    // (The moments each joint is bent least and most, and some between.)
    final bends = <Map<String, Quaternion>>{};
    for (final j in [if (up != null) joint, ...kids]) {
      final by = [...moments]
        ..sort((a, b) => _bend(a[j]!).compareTo(_bend(b[j]!)));
      final n = joint == 'body' ? 3 : 7;
      for (var k = 0; k < n; k++) {
        bends.add(by[(by.length - 1) * k ~/ (n - 1)]);
      }
    }
    final at = [
      for (final (i, a) in all.indexed)
        if (a.$1 == joint) i,
    ];
    Matrix4 turn(String j, Map<String, Quaternion> m) =>
        Matrix4.compose(rig.bind[j]!, m[j]!, Vector3.all(1)) *
        Matrix4.translation(-rig.bind[j]!);
    final made = trimmed(
      [for (final i in at) all[i].$2],
      around: [
        for (final m in bends)
          [
            for (final j in kids) (turn(j, m), of[j]!),
            if (up != null) (Matrix4.inverted(turn(joint, m)), of[up]!),
          ],
      ],
      both: joint == 'body' || joint == 'back',
    );
    for (final (k, q) in made.indexed) {
      all[at[k]] = (joint, q);
    }
  }

  // All of it on its joints, but what can never be seen: a face inside
  // another stone of its joint, or inside the knob that turns on its end.
  final meshes = <String, Mesher>{};
  Mesher on(String joint) =>
      meshes[joint] ??= Mesher(rig.bind[joint]!, texels: _texels);
  for (final (i, (joint, stone)) in all.indexed) {
    cut.lay(
      on(joint),
      stone,
      unit: u,
      worn: shade[i],
      touching: (p) {
        var far = double.infinity;
        for (final o in all) {
          if (o.$1 == joint && !identical(o.$2, stone)) {
            far = math.min(far, o.$2.out(p));
          }
        }
        return 1 - (far / (0.022 * u)).clamp(0.0, 1.0);
      },
      hidden: (f) =>
          knobs.any(
            (k) =>
                k.$1 == joint &&
                f.every((c) => (c - k.$2).length < k.$3 * 0.97),
          ) ||
          all.any(
            (o) =>
                o.$1 == joint &&
                !identical(o.$2, stone) &&
                f.every((c) => o.$2.out(c) < -0.0008 * u),
          ),
    );
  }
  for (final (j, at, n, r) in eyes) {
    eyeDome(on(j), at, n, r, ScTex.eye);
  }
  return (
    [
      for (final e in meshes.entries)
        MonsterPiece(e.key == 'body' ? 'shell' : e.key, e.key, e.value.build()),
    ],
    all,
  );
}
