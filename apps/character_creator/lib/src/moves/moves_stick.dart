// Moves with a walking stick (character_kit's weapons_stick.dart) in the
// right fist:
//   stickWalk   the older walk leaning on it: the stick goes forward with
//               the left foot and stands on the floor while that foot does
//   stickLean   standing, a hand on the stick, some weight on it
//
// The keys here are the body, the older moves' own (moves_elder.dart).
// The right arm is set afterwards on the figure the clip is built for and
// the stick in its hand ([leanOnStick]): where the stick's foot stands on
// the floor comes first, the fist goes where the handle then is, and the
// arm follows, so the foot neither slides nor floats on any body.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show stickOfMesh, swordSeat;
import 'package:engine3d/engine3d.dart';

import 'moves.dart';
import 'moves_elder.dart';
import 'skin_bones.dart';

const stickMoveIds = ['stickLean', 'stickWalk'];

/// The part of the walk's cycle (from the left foot's landing) the stick
/// stands on the floor.
const stickDown = 0.55;

Move _named(String from, String id, String label) {
  final m = elderMoves.firstWhere((m) => m.id == from);
  return Move(
    id,
    label,
    m.duration,
    m.keys,
    loop: m.loop,
    grounded: m.grounded,
    floorSlack: m.floorSlack,
    levelFeet: m.levelFeet,
  );
}

final stickMoves = <Move>[
  _named('elderIdle', 'stickLean', 'Lean on a stick (loop)'),
  _named('elderWalk', 'stickWalk', 'Walk with a stick (slow, loop)'),
];

/// The stick in the hand joint [hand], in the hand's frame: the middle of
/// the fist, how the stick is turned in it, and its foot from there in the
/// stick's own axes. (No stick held: one as long as is usual.)
(Vector3, Quaternion, Vector3) _held(Node hand, double size) {
  for (final n in hand.children) {
    final mesh = n.mesh;
    if (mesh == null || n.skin != null) continue;
    final s = stickOfMesh(mesh);
    if (s != null) {
      return (n.position, n.rotation, s.tip.clone()..multiply(n.scale));
    }
  }
  return (
    Vector3(0.025 * size, -0.09 * size, 0.003),
    Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat),
    Vector3(0, -0.82, 0.068) * size,
  );
}

Map<String, Matrix4> _worlds(Node root) {
  final out = <String, Matrix4>{};
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, w) {
      if (n.name.isNotEmpty) out[n.name] = w.clone();
    });
  }
  return out;
}

Quaternion _turn(Matrix4 m) =>
    Quaternion.fromRotation(m.getRotation())..normalize();
Vector3 _rot(Quaternion q, Vector3 v) => q.asRotationMatrix().transformed(v);

/// How far out to the right (x) the figure at rest reaches between two
/// heights, its right arm left out.
double Function(double y0, double y1) _outside(
  Node root,
  Map<String, Node> joints,
) {
  final arm = {joints['upperArmR'], joints['lowerArmR'], joints['handR']};
  final at = <(double, double)>[];
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, _) {
      final mesh = n.mesh, skin = n.skin;
      if (mesh == null || skin == null) return;
      final per = skin.jointIndices.length ~/ mesh.vertexCount;
      for (var v = 0; v < mesh.vertexCount; v++) {
        var own = 0.0;
        for (var k = 0; k < per; k++) {
          if (arm.contains(boneAt(skin, v * per + k))) {
            own += skin.weights[v * per + k];
          }
        }
        if (own > 0.02) continue;
        at.add((skin.bindPositions[v * 3], skin.bindPositions[v * 3 + 1]));
      }
    });
  }
  return (y0, y1) {
    var x = 0.0;
    for (final p in at) {
      if (p.$2 >= y0 && p.$2 <= y1) x = math.min(x, p.$1);
    }
    return x;
  };
}

/// The shortest turn that takes the way [a] to the way [b].
Quaternion _onto(Vector3 a, Vector3 b) {
  final u = a.normalized(), v = b.normalized();
  final axis = u.cross(v);
  final s = axis.length, c = u.dot(v);
  if (s < 1e-9) return Quaternion.identity();
  return Quaternion.axisAngle(axis / s, math.atan2(s, c));
}

/// Sets the right arm of [clip] ([id], one of [stickMoveIds]) so the
/// stick in its fist stands on the floor.
void leanOnStick(
  String id,
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  double size,
  void Function() toRest,
) {
  final upper = joints['upperArmR'], lower = joints['lowerArmR'];
  final hand = joints['handR'];
  if (upper == null || lower == null || hand == null) return;
  // One set of keys for the whole arm, close enough that the stick's foot
  // stays put between them.
  final n = (clip.duration * 60).ceil();
  final times = Float32List.fromList([
    for (var i = 0; i <= n; i++) clip.duration * i / n,
  ]);
  Channel fresh(Node j) =>
      Channel(j, AnimPath.rotation, times, Float32List((n + 1) * 4));
  final cu = fresh(upper), cl = fresh(lower), ch = fresh(hand);
  toRest();
  final rest = _worlds(root);
  final shoulder0 = rest['upperArmR']!.getTranslation();
  final elbow0 = rest['lowerArmR']!.getTranslation();
  final wrist0 = rest['handR']!.getTranslation();
  final l1 = (elbow0 - shoulder0).length, l2 = (wrist0 - elbow0).length;
  final ru = _turn(rest['upperArmR']!), rl = _turn(rest['lowerArmR']!);
  final (grip, seat, foot) = _held(hand, size);
  final long = foot.length;
  // Clear of the body and what it wears: the fist of the hips there, the
  // stick's foot of the shoe.
  final wide = _outside(root, joints);
  final fistR = 0.05 * size;
  final side = math.min(
    shoulder0.x - 0.035 * size,
    wide(0, long * 0.45) - 0.02 * size,
  );
  final fistX = math.min(
    side + 0.01 * size,
    wide(long * 0.7, long * 1.1) - fistR,
  );

  // Where the stick's foot is, at the time [t].
  final d = clip.duration;
  final walks = id == 'stickWalk';
  Vector3 Function(double t) tip = (_) =>
      Vector3(side - 0.02 * size, 0, 0.17 * size);
  var middle = 0.12 * size;
  if (walks) {
    double ankle(double p) {
      clip.apply(p * d);
      return _worlds(root)['footL']!.getTranslation().z;
    }

    // (how fast the floor goes by under the left foot, a cycle)
    final by = (ankle(0.10) - ankle(0.32)) / 0.22;
    final from = 0.10 * size + by * stickDown / 2;
    middle = 0.10 * size;
    tip = (t) {
      final p = (t / d) % 1;
      if (p <= stickDown) return Vector3(side, 0, from - by * p);
      final u = (p - stickDown) / (1 - stickDown);
      final e = u * u * (3 - 2 * u);
      return Vector3(
        side - 0.015 * size * math.sin(math.pi * u),
        0.055 * size * math.pow(math.sin(math.pi * u), 1.2),
        from - by * stickDown * (1 - e),
      );
    };
  }

  for (var i = 0; i <= n; i++) {
    final t = times[i];
    clip.apply(math.min(t, d - 1e-6));
    final w = _worlds(root);
    final shoulder = w['upperArmR']!.getTranslation();
    final at = tip(t);
    // The fist over the stick's foot, going along with it a little.
    var gx = fistX;
    var gz = middle + (at.z - middle) * 0.45 - 0.02 * size;
    Vector3 fist() {
      final dx = gx - at.x, dz = gz - at.z;
      return Vector3(
        gx,
        at.y + math.sqrt(math.max(0, long * long - dx * dx - dz * dz)),
        gz,
      );
    }

    late Vector3 wrist;
    late Quaternion hq;
    void place() {
      final g = fist();
      hq = _onto(foot, at - g) * seat.conjugated()
        ..normalize();
      wrist = g - _rot(hq, grip);
    }

    place();
    // (out of the arm's reach: the fist comes in under the shoulder, only
    // just as far as it must, so it never jumps from key to key)
    final reach = (l1 + l2) * 0.97;
    if ((wrist - shoulder).length > reach) {
      final x0 = gx, z0 = gz;
      var lo = 0.0, hi = 1.0;
      for (var pass = 0; pass < 18; pass++) {
        final u = (lo + hi) / 2;
        gx = x0 + (shoulder.x - x0) * u;
        gz = z0 + (shoulder.z - z0) * u;
        place();
        (wrist - shoulder).length > reach ? lo = u : hi = u;
      }
    }
    var to = wrist - shoulder;
    final far = math.min(to.length, (l1 + l2) * 0.985);
    to = to.normalized();
    final x = (far * far + l1 * l1 - l2 * l2) / (2 * far);
    final high = math.sqrt(math.max(0, l1 * l1 - x * x));
    // (the elbow back and a little out)
    final pole = Vector3(-0.45, -0.1, -1);
    final out = (pole - to * pole.dot(to)).normalized();
    final elbow = to * x + out * high;
    final fore = to * far - elbow;
    // Each bone turned on from how it hangs at rest, the shortest way.
    final qu = _onto(elbow0 - shoulder0, elbow) * ru;
    final hang = _rot(qu * ru.conjugated(), wrist0 - elbow0);
    final ql = _onto(hang, fore) * (qu * ru.conjugated()) * rl;
    final parent = _turn(w['upperArmR']!) * upper.rotation.conjugated();
    void put(Channel c, Quaternion q) {
      q.normalize();
      // (the short way round from the key before)
      final v = c.values;
      if (i > 0 &&
          q.x * v[i * 4 - 4] +
                  q.y * v[i * 4 - 3] +
                  q.z * v[i * 4 - 2] +
                  q.w * v[i * 4 - 1] <
              0) {
        q.setValues(-q.x, -q.y, -q.z, -q.w);
      }
      c.values.setAll(i * 4, [q.x, q.y, q.z, q.w]);
    }

    put(cu, parent.conjugated() * qu);
    put(cl, qu.conjugated() * ql);
    put(ch, ql.conjugated() * hq);
  }
  clip.channels
    ..removeWhere(
      (c) =>
          c.path == AnimPath.rotation &&
          (c.target == upper || c.target == lower || c.target == hand),
    )
    ..addAll([cu, cl, ch]);
  toRest();
}
