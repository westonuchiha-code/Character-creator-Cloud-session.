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
import 'paint.dart';
import 'rig.dart';
import 'spec.dart';

/// Its picture's page, in texels (its own in one corner).
const _texels = 256.0;

/// All of [s] in stone, its stones cut plainer on a build with many of them.
List<MonsterPiece> stoneBody(ScorpionCrabSpec s, ScorpionCrabRig rig) {
  for (var plain = 0; ; plain++) {
    final made = _stones(s, rig, plain);
    final n = made.fold(0, (n, p) => n + p.mesh.triangleCount);
    if (n <= 3190 || plain == 4) return made;
  }
}

/// Where the point of the sting of [t] is, with a tail of many pieces (the
/// body's space).
Vector3 stoneSting(TailSpec t) {
  final d = t.points[6] - t.points[5];
  final back = Vector3(0, math.cos(t.tipTheta), -math.sin(t.tipTheta));
  return t.points[6] + d * 0.45 - back * (d.length * 0.22);
}

List<MonsterPiece> _stones(ScorpionCrabSpec s, ScorpionCrabRig rig, int plain) {
  final u = s.u, body = rig.bodyRest;
  final cut = Rubble(41, plain: plain);
  final meshes = <String, Mesher>{};
  Mesher on(String joint) =>
      meshes[joint] ??= Mesher(rig.bind[joint]!, texels: _texels);
  void lay(String joint, Stone stone) => cut.lay(on(joint), stone, unit: u);

  /// A stone for a bone from [a] to [b]: dark where it runs into the next.
  void bone(String joint, Vector3 a, Vector3 b, Stone stone) {
    final d = b - a, l2 = d.length2;
    cut.lay(
      on(joint),
      stone,
      unit: u,
      worn: (p) {
        final t = ((p - a).dot(d) / l2 - 0.5).abs() * 2;
        return 1 - 0.45 * ((t - 0.62) / 0.5).clamp(0.0, 1.0);
      },
    );
  }

  /// [l] broken into stones about its ([sv], [a]) [sites], [deep] uneven.
  List<Stone> broken(
    String joint,
    Lofted l,
    List<(double, double)> sites,
    double deep,
  ) {
    final pts = [
      for (var i = -5; i <= 5; i++)
        for (var k = 0; k < 12; k++) l.point(i / 5.4, k * math.pi / 6) + body,
    ];
    final ways = [
      for (final sv in const [-0.85, -0.45, 0.0, 0.45, 0.85])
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
    for (final (i, b) in s.backPlates.indexed) {
      // (Each a little longer than its place: it runs in under the next.)
      final long = Lofted(
        centre: b.centre,
        length: b.length * 1.16,
        width: b.width,
        height: b.height,
        wp: b.wp,
        hp: b.hp,
        e: b.e,
        bottom: b.bottom,
        pitch: b.pitch,
      );
      broken(
        'back',
        long,
        s.backPlates.length == 1
            ? const [
                (0.5, 0.8),
                (0.5, -0.8),
                (-0.4, 0.2),
                (-0.3, 1.5),
                (-0.3, -1.5),
              ]
            : i.isEven
            ? const [(0.0, 0.95), (0.0, -0.75)]
            : const [(0.1, 0.0), (-0.1, 1.6), (0.0, -1.6)],
        0.2 * b.height,
      );
    }
    final path = [for (final p in s.spiralPath) p + body];
    for (var i = 0; i + 1 < path.length; i++) {
      final r = s.spiralRadii[i];
      lay('back', cut.bone(path[i], path[i + 1], r, past: 0.3, cuts: 10));
    }
  }

  // -------------------------------------------------------- eyes, mouth
  // (Out on the face of whatever stone they are in.)
  for (final e in s.eyes) {
    final n = e.normal.normalized(), at = e.at + body;
    var out = 0.0;
    for (final q in shell) {
      out = math.max(out, q.leaves(at, n) ?? 0);
    }
    eyeDome(on('body'), at + n * out, n, e.radius, ScTex.eye);
  }
  for (final side in const [1.0, -1.0]) {
    final at = sh.point(0.86, side * 2.3) + body;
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
    lay(j, cut.bone(at, end, e.radius * 0.95, cuts: 8));
    eyeDome(on(j), end, e.dir, e.radius * 1.5, ScTex.eye);
  }

  // --------------------------------------------------------------- tail
  if (s.tail case final t?) {
    final pts = [for (final p in t.points) p + body], names = rig.tailJoints;
    if (pts.length > 6) {
      for (var i = 0; i < 5; i++) {
        final a = pts[i], b = pts[i + 1], r = t.radii[i];
        final th = t.thetas[i], along = (b - a).normalized();
        final top =
            Vector3(0, math.cos(th), -math.sin(th)) *
            (t.kind == 'straight' ? -1.0 : 1.0);
        bone(
          names[i],
          a,
          b,
          cut.bone(a, b, r * 1.16, past: 0.3, up: top, cuts: 10),
        );
        if (plain > 1) continue;
        // (A plate broken up off its back, over the joint behind it.)
        final at = a + (b - a) * 0.62 + top * (r * 0.72);
        lay(
          names[i],
          cut.shard(
            at,
            at + top * (r * 0.95) + along * (r * 0.7),
            r * 0.62,
            sides: 4,
            wide: 1.25,
            up: top,
          ),
        );
      }
      final a = pts[5], b = pts[6], r = t.radii[5], long = (b - a).length;
      final d = (b - a) / long;
      final back = Vector3(0, math.cos(t.tipTheta), -math.sin(t.tipTheta));
      final heel = a + d * (long * 0.34) + back * (long * 0.1);
      lay(names.last, cut.bone(a, heel, r * 1.3, past: 0.5, cuts: 10));
      lay(
        names.last,
        cut.shard(heel, stoneSting(t) + body, r * 0.95, back: 0.7),
      );
    } else {
      for (var i = 0; i + 1 < pts.length; i++) {
        final r = math.max(t.radii[i], 0.012 * u);
        if (i + 2 < pts.length) {
          lay(names[i], cut.bone(pts[i], pts[i + 1], r * 1.1, cuts: 9));
        } else {
          lay(names[i], cut.shard(pts[i], pts[i + 1], r, sides: 5));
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
    void limb(String joint, Vector3 a, Vector3 b, double r) {
      // (Long and thin: two stones, the second lapping the first.)
      if ((b - a).length > 4.6 * r) {
        final mid = a + (b - a) * 0.5;
        bone(joint, a, mid, cut.bone(a, mid, r, past: 0.55, cuts: 10));
        bone(joint, mid, b, cut.bone(mid, b, r * 1.08, past: 0.55, cuts: 10));
      } else {
        bone(joint, a, b, cut.bone(a, b, r * 1.08, past: 0.6, cuts: 10));
      }
    }

    limb('arm$x', w[0], w[1], ar * 1.12);
    limb('fore$x', w[1], w[2], ar * 1.2);
    // The hand: two stones side by side, a third across the wrist.
    final hand = 'hand$x', long = w[3] - w[2];
    for (final (way, f, k) in const [(-0.36, 0.55, 1.0), (0.4, 0.6, 0.9)]) {
      final mid = w[2] + long * f + p.open * (pr * way);
      lay(
        hand,
        cut.chunk(
          mid,
          p.open * (pr * 0.66 * k),
          p.hinge * (pr * 0.82 * k),
          p.along * (long.length * 0.5 * k + pr * 0.2),
          cuts: 10,
        ),
      );
    }
    lay(
      hand,
      cut.bone(
        w[2],
        w[2] + long * 0.3,
        math.max(ar * 1.2, pr * 0.66),
        past: 0.45,
      ),
    );
    void finger(String joint, List<Vector3> q, Vector3 bite) {
      // (Bowed out, so there is a bite between the two.)
      final knee = q[1] - bite * (fr * 0.5), long = (q[2] - q[0]).length;
      final r = math.min(fr * 1.15, long * 0.26);
      bone(
        joint,
        q[0],
        knee,
        cut.bone(q[0], knee, r, past: 0.45, up: p.hinge, cuts: 9),
      );
      lay(joint, cut.shard(knee, q[2], r * 0.95, back: 0.7, up: p.hinge));
    }

    finger(hand, [for (final v in p.fixed) v + body], p.open);
    finger('finger$x', [for (final v in p.moving) v + body], -p.open);
  }

  // ------------------------------------------------------ legs, feelers
  for (final l in s.legs) {
    final p = [
      for (final q in rig.legPoints(l, rig.restAngles[l.suffix]!)) q + body,
    ];
    final r = l.radius, x = l.suffix;
    bone(
      'thigh$x',
      p[0],
      p[1],
      cut.bone(p[0], p[1], r * 1.08, past: 0.3, cuts: 8),
    );
    // (The knee, a stone of its own, that the two turn on.)
    lay(
      'shin$x',
      cut.chunk(
        p[1],
        Vector3(r * 1.12, 0, 0),
        Vector3(0, r * 1.12, 0),
        Vector3(0, 0, r * 1.12),
        cuts: 7,
      ),
    );
    bone(
      'shin$x',
      p[1],
      p[2],
      cut.bone(p[1], p[2], r * 0.98, past: 0.5, cuts: 8),
    );
    lay('foot$x', cut.shard(p[2], p[3], r * 0.92, back: 0.75));
  }
  for (final (f, name) in [
    for (final f in s.feelers)
      (f, s.feelerKind == 'whips' ? 'whip${f.suffix}' : 'antenna${f.suffix}'),
    for (final f in s.whipTips) (f, 'whipTip${f.suffix}'),
  ]) {
    lay(name, cut.shard(f.base + body, f.end + body, f.radius * 1.3, sides: 3));
  }
  return [
    for (final e in meshes.entries)
      MonsterPiece(
        e.key == 'body' ? 'shell' : 'stone_${e.key}',
        e.key,
        e.value.build(),
      ),
  ];
}
