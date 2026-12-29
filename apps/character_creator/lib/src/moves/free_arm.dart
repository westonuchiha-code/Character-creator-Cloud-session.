// The arm a move with one placed hand leaves free (hand_place.dart puts
// the other): given room from the body and its clothes, as spacing.dart
// gives both arms of a move with no placed hand. The placed hand's own
// keys are never touched. An arm already clear keeps its keys, and where
// room is made it is eased in, so the hand never jumps from one side of a
// thigh to the other between two keys.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'hand_place.dart';
import 'moves.dart' show restPose;
import 'moves_everyday.dart' show everydayHands;
import 'rig.dart';
import 'spacing.dart';

/// The arm ('L' or 'R') move [id] leaves free, or null (no hand placed,
/// or both).
String? freeArm(String id) {
  if (everydayHands[id] case final aims?) {
    if ((aims.left == null) == (aims.right == null)) return null;
    return aims.left == null ? 'L' : 'R';
  }
  final hands = placedHands(id);
  if (hands.length != 1) return null;
  return hands.contains('handL') ? 'R' : 'L';
}

/// How far (metres) the [free] arm of [c] is in the body or its clothes as
/// posed now, beyond how it stands at rest ([armOverlap] with the placed
/// arm held out of the way). The figure must have been measured by
/// [spaceArms] (any clip with room made in it does).
double freeArmOverlap(Character c, String free) {
  final placed = c.joints['upperArm${free == 'L' ? 'R' : 'L'}'];
  final was = placed?.rotation.clone();
  placed?.rotation = Quaternion.axisAngle(
    Vector3(0, 0, 1),
    free == 'L' ? -2.0 : 2.0,
  );
  final (over, where) = armOverlap(c.root);
  if (was != null) placed!.rotation = was;
  return where.startsWith(free) ? over : 0;
}

/// For each figure (its root node), how far (metres) the free arm of each
/// move built for it is still in the body or its clothes at the worst
/// moment, room made or not.
final freeArmLeft = Expando<Map<String, double>>();

/// Less than this (metres) is clear.
const _clear = 0.004;

/// The most (metres) making room may add to how far the hand goes in a
/// thirtieth of a second.
const _mostStep = 0.015;

/// Makes room for the [free] arm in [clip]. [dense] gives both arms' keys
/// close together and returns how many (moves.dart).
void spaceFreeArm(
  Character c,
  AnimationClip clip,
  String free,
  int Function() dense,
) {
  final hand = c.joints['hand$free'];
  if (hand == null) return;
  final own = List.of(clip.channels);
  final held = [
    for (final part in ['upperArm', 'lowerArm'])
      ?c.joints['$part${free == 'L' ? 'R' : 'L'}'],
  ];
  final turns = {for (final n in c.joints.values) n: n.rotation.clone()};
  final hips = c.joints['hips'], at = hips?.position.clone();
  final n30 = math.max(1, (clip.duration * 30).ceil());
  // How deep the arm goes anywhere in the clip, and where the hand is.
  (List<double>, List<Vector3>) play() {
    final deep = <double>[];
    final way = <Vector3>[];
    for (var i = 0; i <= n30; i++) {
      restPose(c);
      clip.apply(math.min(clip.duration * i / n30, clip.duration - 1e-5));
      deep.add(freeArmOverlap(c, free));
      c.root.visit(Matrix4.identity(), (n, w) {
        if (n == hand) way.add(w.getTranslation());
      });
    }
    return (deep, way);
  }

  bool isHeld(Channel ch) =>
      ch.path == AnimPath.rotation && held.contains(ch.target);
  final n = dense();
  clip.channels
    ..removeWhere(isHeld)
    ..addAll(own.where(isHeld));
  final arm = [
    for (final ch in clip.channels)
      if (ch.path == AnimPath.rotation &&
          (ch.target == c.joints['upperArm$free'] ||
              ch.target == c.joints['lowerArm$free']))
        ch,
  ];
  final posed = [for (final ch in arm) Float32List.fromList(ch.values)];
  final moved = spaceArms(
    c.root,
    {
      for (final e in c.joints.entries)
        if (!held.contains(e.value)) e.key: e.value,
    },
    clip,
    n,
    () => restPose(c),
  );
  final spaced = [for (final ch in arm) Float32List.fromList(ch.values)];
  void put(List<Float32List> values) {
    for (final (i, ch) in arm.indexed) {
      ch.values.setAll(0, values[i]);
    }
  }

  put(posed);
  final (deepBefore, wayBefore) = play();
  final before = deepBefore.reduce(math.max);
  List<Float32List>? best;
  var least = before - 0.001;
  if (moved && before > _clear) {
    for (final wide in const [0, 6, 12, 24, 40]) {
      final eased = [
        for (final (i, _) in arm.indexed)
          _eased(posed[i], spaced[i], wide, clip.loop),
      ];
      put(eased);
      final (deeps, way) = play();
      final deep = deeps.reduce(math.max);
      // (nowhere deeper than it was either)
      var step = 0.0, worse = math.max(0.0, deeps[0] - deepBefore[0]);
      for (var i = 1; i < way.length; i++) {
        worse = math.max(worse, deeps[i] - deepBefore[i]);
        step = math.max(
          step,
          (way[i] - way[i - 1]).length -
              (wayBefore[i] - wayBefore[i - 1]).length,
        );
      }
      if (step <= _mostStep && worse <= _clear && deep < least) {
        (best, least) = (eased, deep);
      }
    }
  }
  (freeArmLeft[c.root] ??= {})[clip.name] = best == null ? before : least;
  if (best != null) {
    put(best);
  } else {
    // (the keys may be the very ones made room in: put back as posed)
    put(posed);
    clip.channels
      ..clear()
      ..addAll(own);
  }
  for (final e in turns.entries) {
    e.key.rotation = e.value;
  }
  if (at != null) hips!.position = at;
}

/// The turns [to] with what they add to [from] eased over [wide] keys
/// either side.
Float32List _eased(Float32List from, Float32List to, int wide, bool loop) {
  final n = from.length ~/ 4;
  Quaternion q(Float32List v, int i) =>
      Quaternion(v[i * 4], v[i * 4 + 1], v[i * 4 + 2], v[i * 4 + 3]);
  final add = [
    for (var i = 0; i < n; i++)
      q(from, i).inverted() * q(to, i)
        ..normalize(),
  ];
  final out = Float32List(n * 4);
  final round = loop && n > 2 ? n - 1 : 0;
  for (var i = 0; i < n; i++) {
    var x = 0.0, y = 0.0, z = 0.0, w = 0.0;
    for (var d = -wide; d <= wide; d++) {
      final j = round > 0 ? (i + d) % round : (i + d).clamp(0, n - 1);
      final a = add[j];
      final k = (wide + 1.0 - d.abs()) * (a.w < 0 ? -1 : 1);
      x += a.x * k;
      y += a.y * k;
      z += a.z * k;
      w += a.w * k;
    }
    final r = q(from, i) * (Quaternion(x, y, z, w)..normalize());
    out.setAll(i * 4, [r.x, r.y, r.z, r.w]);
  }
  return out;
}

/// Makes room for the arms of an everyday move in the moments their hands
/// hang ([everydayPlaced]), as every other move's hanging arms have it:
/// finger tips too, out of the thigh beside them. Where a hand is placed
/// its keys stay; between the two it goes over with the hand. [clip] has
/// [count] keys close together (moves.dart).
void spaceHangingArms(Character c, AnimationClip clip, int count) {
  final placed = everydayPlaced[clip];
  if (placed == null) return;
  if (!placed.by.values.any((v) => v.any((b) => b < 1))) return;
  final own = {
    for (final ch in clip.channels) ch: Float32List.fromList(ch.values),
  };
  if (!spaceArms(c.root, c.joints, clip, count, () => restPose(c))) return;
  double byAt(List<double> by, double t) {
    final at = placed.times;
    var i = 0;
    while (i + 2 < at.length && at[i + 1] < t) {
      i++;
    }
    final u = ((t - at[i]) / (at[i + 1] - at[i])).clamp(0.0, 1.0);
    return by[i] + (by[i + 1] - by[i]) * u;
  }

  for (final MapEntry(key: ch, value: was) in own.entries) {
    if (ch.path != AnimPath.rotation) continue;
    final side = ch.target.name.endsWith('L') ? 'L' : 'R';
    // (an arm with no hand to place is seen to by [spaceFreeArm])
    final by = placed.by[side];
    for (var i = 0; i < ch.times.length; i++) {
      final keep = by == null ? 1.0 : byAt(by, ch.times[i]);
      // (all of it while it hangs, none once it is well on its way)
      final x = (1 - keep / 0.35).clamp(0.0, 1.0);
      final w = x * x * (3 - 2 * x);
      final v = ch.values, k = i * 4;
      var dot = 0.0, long = 0.0;
      for (var q = 0; q < 4; q++) {
        dot += was[k + q] * v[k + q];
      }
      final sign = dot < 0 ? -1.0 : 1.0;
      for (var q = 0; q < 4; q++) {
        v[k + q] = was[k + q] * (1 - w) + v[k + q] * sign * w;
        long += v[k + q] * v[k + q];
      }
      long = math.sqrt(long);
      for (var q = 0; q < 4; q++) {
        v[k + q] /= long;
      }
    }
  }
}
