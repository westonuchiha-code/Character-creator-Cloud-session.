/// Bodies on the floor: a move that lies, falls, kneels or gets up is
/// posed on one figure, and on another (a big jacket, short legs, thick
/// hair) the same angles leave it hanging over the floor or sunk in it.
/// Here every key of such a clip is put on the floor by the figure's own
/// skin, whatever its size:
///
///  * lying, the trunk and the head come down onto the floor, and each arm
///    and leg turns at the shoulder or the hip until it lies there too;
///  * the head tips forward so far that thick hair or a hat under it is
///    not buried (a little of it gives, as it does on a real floor);
///  * standing, falling, kneeling: the lowest of the body touches.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'moves_manners.dart' show fallOnHands;
import 'rig.dart';
import 'skin_bones.dart';

/// The moves put on the floor here, by their ids (one pose they share, so
/// `ko`, `koLying` and `revive` still join).
const floorRestMoves = {
  'ko', 'koLying', 'dead', 'revive', 'sleep', 'lie', 'getUp', 'sadKneel', //
};

/// The moves of moves_planted.dart put on the floor here: at each second,
/// how far the body lies flat (0 to 1) and how high it is thrown off the
/// floor (metres, Juno's size).
final plantedRest = <String, (double, double) Function(double t)>{};

/// When a move sits on the floor, its trunk upright but down on it all the
/// same: (time, 0 to 1) keys.
const _sat = <String, List<(double, double)>>{
  'revive': [(0.4, 0), (0.7, 1), (1.05, 1), (1.4, 0)],
};

/// The farthest an arm or a leg turns to lie on the floor, and the head
/// to clear its hair (degrees).
const _limbMost = 25.0, _headMost = 24.0;

/// How deep hair or a hat may go into the floor (metres, Juno's size).
const _hairGives = 0.03;

/// The limbs that lie down: the joint they turn at, and all that goes
/// with it.
const _limbs = <String, List<String>>{
  'upperArmL': ['upperArmL', 'lowerArmL', 'handL'],
  'upperArmR': ['upperArmR', 'lowerArmR', 'handR'],
  'upperLegL': ['upperLegL', 'lowerLegL', 'footL'],
  'upperLegR': ['upperLegR', 'lowerLegR', 'footR'],
};

/// The figure's skin sorted by what it hangs on.
class _Skins {
  _Skins(this.root) {
    for (final child in root.children) {
      final skin = child.skin, mesh = child.mesh;
      if (skin == null || mesh == null) continue;
      final part = child.name.replaceFirst('skin:', '');
      final hair = part == 'hair' || part == 'hat';
      // (On the stage each hand is a skin of its own, the shape it is in the
      // one shown; an export's body has them in it.)
      final hand = part.startsWith('hand') && child.visible;
      if (!hair &&
          !hand &&
          !const {'body', 'hem', 'head', 'skull'}.contains(part)) {
        continue;
      }
      final per = skin.jointIndices.length ~/ mesh.vertexCount;
      for (var v = 0; v < mesh.vertexCount; v++) {
        var best = 0;
        for (var k = 1; k < per; k++) {
          if (skin.weights[v * per + k] > skin.weights[v * per + best]) {
            best = k;
          }
        }
        final j = boneAt(skin, v * per + best).name;
        final on = hair ? 'hair' : _owner(j);
        if (on != null) (points[on] ??= []).add((child, v));
      }
    }
  }

  final Node root;

  /// 'trunk', 'hair' or a limb's joint: its points (skin, vertex).
  final points = <String, List<(Node, int)>>{};

  /// What the joint [j] belongs to; none for loose cloth (it lies down by
  /// itself).
  static String? _owner(String j) {
    for (final e in _limbs.entries) {
      if (e.value.contains(j)) return e.key;
    }
    return const {'hips', 'spine', 'chest', 'neck', 'head'}.contains(j)
        ? 'trunk'
        : null;
  }

  /// The points as the figure stands now, and its joints' places.
  (Map<String, List<Vector3>>, Map<Node, Matrix4>) now() {
    final worlds = <Node, Matrix4>{};
    for (final child in root.children) {
      child.visit(Matrix4.identity(), (n, w) => worlds[n] = w.clone());
    }
    final done = <Node>{};
    return (
      {
        for (final e in points.entries)
          e.key: [
            for (final (node, v) in e.value)
              () {
                final mesh = node.mesh!, w = worlds[node]!;
                if (done.add(node)) node.skin!.update(mesh, w, worlds);
                final p = mesh.positions;
                return w.transformed3(
                  Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]),
                );
              }(),
          ],
      },
      worlds,
    );
  }
}

double _low(Iterable<Vector3> points) =>
    points.fold(double.infinity, (a, p) => math.min(a, p.y));

/// Puts [clip] (built for [c]) on the floor: see above. A figure without
/// skin keeps its keys. [toRest] puts every joint at rest.
void restOnFloor(Character c, AnimationClip clip, void Function() toRest) {
  final hips = c.joints['hips'], neck = c.joints['neck'];
  final head = c.joints['head'];
  if (hips == null || neck == null || head == null) return;
  final skins = _Skins(c.root);
  if (!skins.points.containsKey('trunk')) return;
  final was = {
    for (final e in c.joints.entries) e.key: e.value.rotation.clone(),
  };
  final at = hips.position.clone();
  final size = c.hipsY / c.liftRef;

  final n = math.max(1, (clip.duration * 30).round());
  final times = Float32List.fromList([
    for (var i = 0; i <= n; i++) clip.duration * i / n,
  ]);
  final turned = [neck, head, for (final l in _limbs.keys) ?c.joints[l]];
  final rot = {for (final j in turned) j: Float32List((n + 1) * 4)};
  final move = Float32List((n + 1) * 3);
  for (var i = 0; i <= n; i++) {
    if (clip.loop && i == n) {
      for (final v in rot.values) {
        v.setAll(i * 4, v.sublist(0, 4));
      }
      move.setAll(i * 3, move.sublist(0, 3));
      break;
    }
    toRest();
    clip.apply(i == n ? clip.duration - 1e-6 : times[i]);
    if (plantedRest[clip.name] case final rest?) {
      final (lies, air) = rest(times[i]);
      // (hands that are planted after come down to it, they do not hold it up)
      _settle(
        c,
        skins,
        size,
        0,
        lies: lies,
        arms: !fallOnHands.containsKey(clip.name),
      );
      hips.position = hips.position + Vector3(0, air * size, 0);
    } else {
      _settle(c, skins, size, _track(_sat[clip.name], times[i]));
    }
    for (final e in rot.entries) {
      final q = e.key.rotation;
      e.value.setAll(i * 4, [q.x, q.y, q.z, q.w]);
    }
    move.setAll(i * 3, [hips.position.x, hips.position.y, hips.position.z]);
  }
  clip.channels
    ..removeWhere(
      (ch) =>
          ch.path == AnimPath.rotation && rot.containsKey(ch.target) ||
          ch.path == AnimPath.translation && ch.target == hips,
    )
    ..addAll([
      for (final e in rot.entries)
        Channel(e.key, AnimPath.rotation, times, e.value),
      Channel(hips, AnimPath.translation, times, move),
    ]);
  for (final e in was.entries) {
    c.joints[e.key]!.rotation = e.value;
  }
  hips.position = at;
}

/// A jump: pushing off and landing, the feet point down, and the figure's
/// own shoes say how much higher the body is over its toes. Raises
/// [clip]'s body wherever its skin would be under the floor, by as much
/// as it is; crouching to [push] and from [down] on (seconds) it stands
/// on the floor, neither in it nor over it. What the push raised it by it
/// keeps until it leaves the floor at [off], easing out by [apex] (the
/// top of the jump), so the body goes up in one.
void jumpOverFloor(
  Character c,
  AnimationClip clip,
  void Function() toRest, {
  required double push,
  required double off,
  required double apex,
  required double down,
}) {
  final hips = c.joints['hips'];
  if (hips == null) return;
  final skins = _Skins(c.root);
  if (!skins.points.containsKey('trunk')) return;
  final was = {
    for (final e in c.joints.entries) e.key: e.value.rotation.clone(),
  };
  final at = hips.position.clone();
  // (twice an export's frames, so each of its frames is one of these)
  final n = math.max(1, (clip.duration * 60).round());
  final times = Float32List.fromList([
    for (var i = 0; i <= n; i++) clip.duration * i / n,
  ]);
  final move = Float32List((n + 1) * 3);
  final raise = Float32List(n + 1);
  for (var i = 0; i <= n; i++) {
    toRest();
    clip.apply(i == n ? clip.duration - 1e-6 : times[i]);
    final p = hips.position;
    move.setAll(i * 3, [p.x, p.y, p.z]);
    final under = -_lowest(skins.now().$1), t = times[i];
    // (how far it is standing: fading over a tenth of a second)
    final stands = t < apex ? (push - t) / 0.1 : (t - down) / 0.1;
    raise[i] = under > 0 ? under : under * stands.clamp(0.0, 1.0);
  }
  // (the push's most, and when)
  var top = 0;
  for (var i = 0; i <= n && times[i] < apex; i++) {
    if (raise[i] > raise[top]) top = i;
  }
  for (var i = 0; i <= n; i++) {
    var up = raise[i];
    // (while it still stands it stays on the floor)
    if (i > top && times[i] > push - 0.1 && times[i] < apex) {
      final u = 1 - math.max(0, times[i] - off) / (apex - off);
      up = math.max(up, raise[top] * u * u * (3 - 2 * u));
    }
    move[i * 3 + 1] += up;
  }
  clip.channels
    ..removeWhere((ch) => ch.path == AnimPath.translation && ch.target == hips)
    ..add(Channel(hips, AnimPath.translation, times, move));
  for (final e in was.entries) {
    c.joints[e.key]!.rotation = e.value;
  }
  hips.position = at;
}

/// The lowest of the figure (not the hair; the [arms] or not).
double _lowest(Map<String, List<Vector3>> points, {bool arms = true}) => [
  for (final e in points.entries)
    if (e.key != 'hair' && (arms || !e.key.startsWith('upperArm')))
      _low(e.value),
].reduce(math.min);

double _track(List<(double, double)>? keys, double t) {
  if (keys == null || t <= keys.first.$1 || t >= keys.last.$1) return 0;
  final i = keys.indexWhere((k) => t <= k.$1);
  final (t0, v0) = keys[i - 1];
  final (t1, v1) = keys[i];
  final u = (t - t0) / (t1 - t0);
  return v0 + (v1 - v0) * u * u * (3 - 2 * u);
}

/// The pose [c] is in now, put on the floor ([sat]: as far as it sits on
/// it, 0 to 1; [lies]: how far it lies, said rather than seen).
void _settle(
  Character c,
  _Skins skins,
  double size,
  double sat, {
  double? lies,
  bool arms = true,
}) {
  final hips = c.joints['hips']!;
  var (points, worlds) = skins.now();
  // How far it lies: the hips tipped over from upright (a back bent down
  // over the knees is not lying).
  final up = worlds[hips]!.getRotation().transformed(Vector3(0, 1, 0));
  final tipped = math.acos(up.y.clamp(-1.0, 1.0)) * 180 / math.pi;
  final u = ((tipped - 50) / 30).clamp(0.0, 1.0);
  final lying = lies ?? math.max(sat, u * u * (3 - 2 * u));
  if (lying > 0) {
    _liftHead(c, points, worlds, size, lying);
    (points, worlds) = skins.now();
    final floor = _low(points['trunk']!);
    // (on its side, one leg or arm lies on the other, not on the floor)
    final flat = ((_front(c, worlds).y.abs() - 0.3) / 0.5).clamp(0.0, 1.0);
    for (final limb in _limbs.keys) {
      final node = c.joints[limb], mine = points[limb];
      if (node == null || mine == null) continue;
      _layDown(node, mine, worlds, floor, up: lying, down: lying * flat);
    }
    (points, worlds) = skins.now();
  }
  // Whatever is lowest (not the hair) touches the floor.
  hips.position = hips.position - Vector3(0, _lowest(points, arms: arms), 0);
}

/// The way the chest faces.
Vector3 _front(Character c, Map<Node, Matrix4> worlds) =>
    worlds[c.joints['chest'] ?? c.joints['hips']!]!.getRotation().transformed(
      Vector3(0, 0, 1),
    );

/// On the back, thick hair or a hat under the head: the head tips forward
/// (half at the neck) until no more of it than [_hairGives] would be under
/// the floor the trunk lies on.
void _liftHead(
  Character c,
  Map<String, List<Vector3>> points,
  Map<Node, Matrix4> worlds,
  double size,
  double by,
) {
  final hair = points['hair'];
  if (hair == null) return;
  final neck = c.joints['neck']!, head = c.joints['head']!;
  final onBack = ((_front(c, worlds).y - 0.3) / 0.5).clamp(0.0, 1.0);
  if (onBack <= 0) return;
  final want = _low(points['trunk']!) - _hairGives * size;
  final pivot = worlds[neck]!.getTranslation();
  final axis = worlds[neck]!.getRotation().transformed(Vector3(1, 0, 0))
    ..normalize();
  final deg = _least(hair, pivot, axis, want, _headMost) * by * onBack;
  if (deg <= 0) return;
  final half = Quaternion.axisAngle(Vector3(1, 0, 0), deg / 2 * math.pi / 180);
  neck.rotation = (neck.rotation * half)..normalize();
  head.rotation = (half * head.rotation)..normalize();
}

/// The limb at [node] (its skin [mine]) turned about its own joint, up or
/// down, until it lies on [floor] ([up], [down]: how much of that, 0 to 1).
void _layDown(
  Node node,
  List<Vector3> mine,
  Map<Node, Matrix4> worlds,
  double floor, {
  required double up,
  required double down,
}) {
  final world = worlds[node]!;
  final pivot = world.getTranslation();
  final mid = mine.reduce((a, b) => a + b) / mine.length.toDouble() - pivot;
  final out = Vector3(mid.x, 0, mid.z);
  if (out.length < 0.02) return;
  out.normalize();
  // (what is right at the joint goes nowhere by turning it)
  final far = mine.fold(0.0, (a, p) => math.max(a, (p - pivot).dot(out)));
  final free = [
    for (final p in mine)
      if ((p - pivot).dot(out) > 0.35 * far) p,
  ];
  if (free.isEmpty) return;
  // (turning about this lifts what is out from the joint)
  final axis = out.cross(Vector3(0, 1, 0))..normalize();
  final deg = _low(free) < floor
      ? _least(free, pivot, axis, floor, _limbMost) * up
      : -_most(free, pivot, axis, floor, _limbMost) * down;
  if (deg.abs() < 1e-3) return;
  final turn = _about(axis, deg);
  final above = (_rotation(world) * node.rotation.conjugated())..normalize();
  node.rotation = (above.conjugated() * turn * above * node.rotation)
    ..normalize();
}

/// The least turn (degrees, up to [most]) about [axis] through [pivot]
/// that brings all of [points] over [floor].
double _least(
  List<Vector3> points,
  Vector3 pivot,
  Vector3 axis,
  double floor,
  double most,
) {
  bool clear(double deg) => _lowTurned(points, pivot, axis, deg) >= floor;
  if (clear(0)) return 0;
  if (!clear(most)) return most;
  var lo = 0.0, hi = most;
  for (var k = 0; k < 14; k++) {
    final m = (lo + hi) / 2;
    clear(m) ? hi = m : lo = m;
  }
  return hi;
}

/// The farthest turn the other way (degrees, up to [most]) that still
/// keeps [points] over [floor].
double _most(
  List<Vector3> points,
  Vector3 pivot,
  Vector3 axis,
  double floor,
  double most,
) {
  bool clear(double deg) => _lowTurned(points, pivot, axis, -deg) >= floor;
  if (clear(most)) return most;
  var lo = 0.0, hi = most;
  for (var k = 0; k < 14; k++) {
    final m = (lo + hi) / 2;
    clear(m) ? lo = m : hi = m;
  }
  return lo;
}

double _lowTurned(
  List<Vector3> points,
  Vector3 pivot,
  Vector3 axis,
  double deg,
) {
  // (the height only, of each point turned about the axis)
  final a = deg * math.pi / 180, c = math.cos(a), s = math.sin(a);
  var low = double.infinity;
  for (final p in points) {
    final x = p.x - pivot.x, y = p.y - pivot.y, z = p.z - pivot.z;
    final along = (axis.x * x + axis.y * y + axis.z * z) * (1 - c);
    low = math.min(
      low,
      pivot.y + y * c + (axis.z * x - axis.x * z) * s + axis.y * along,
    );
  }
  return low;
}

Quaternion _about(Vector3 axis, double deg) =>
    Quaternion.axisAngle(axis, deg * math.pi / 180);

Quaternion _rotation(Matrix4 world) =>
    Quaternion.fromRotation(world.getRotation())..normalize();
