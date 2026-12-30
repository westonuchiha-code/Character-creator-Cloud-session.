// Two old monitors carried in both arms, one on the other (the moves are in
// moves_everyday_stack.dart): where each of them is at every moment of a
// clip, on the figure the clip is built for.
//
// Held, the pair stands on the hands before the chest, as far out as this
// figure's own chest, belly, face and hair need (measured on its skin). The
// lower one has its screen against the chest, as a heavy set is carried;
// the upper one looks ahead. Each move sways them (`StackSway`): the pair
// tips on the hands, and the upper one rocks on its own edges and slides on
// the lower one, so nothing goes into anything.
//
// Let go (`StackPlay.release`), each flies off by itself, turns over and
// comes to rest on the floor. A game may follow that, or let go of its own
// two monitors at that moment and leave them to its physics.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'skin_bones.dart' show boneAt;

/// A monitor as carried, base figure metres: wide, tall, and how deep its
/// cabinet and the tube's housing behind it are. The Room Creator's home
/// computer monitor (`sgMonitor`) in the shape it was drawn, 0.3 x 0.27 x
/// 0.28, [stackBigger] times; stack_prop.dart's `stackScale` brings the
/// room's own model to this, whatever size it is there.
const stackBigger = 1.2;
const stackWide = 0.3 * stackBigger, stackTall = 0.27 * stackBigger;

/// The monitor's own depths (+z its screen): the screen's front, the
/// cabinet's back, the housing's back; and half how wide the housing is
/// where it leaves the cabinet and at its back, and between which heights.
const stackFront = 0.13 * stackBigger,
    stackCabinet = 0.01 * stackBigger,
    stackBack = -0.15 * stackBigger;
const _tubeWide = 0.13 * stackBigger, _tubeEnd = 0.09 * stackBigger;
const _tubeLow = 0.02 * stackBigger, _tubeHigh = 0.25 * stackBigger;

/// The pair as one block: how deep it is, front to back.
const stackDeep = stackFront - stackBack;

/// The clips' nodes for the two (EXPORTS.md "Carrying a stack").
const stackNodes = ['stack_low', 'stack_high'];

/// Where the pair is at a moment against where it stands at rest on the
/// hands: moved ([x] to his left, [y] up, [z] out; base figure metres),
/// tipped ([roll] over to his right, [pitch] over ahead, [yaw] to his left;
/// degrees), and the upper one on top of the lower ([topRoll], [topPitch],
/// [topYaw], and slid [topX] to his left).
class StackSway {
  const StackSway({
    this.x = 0,
    this.y = 0,
    this.z = 0,
    this.roll = 0,
    this.pitch = 0,
    this.yaw = 0,
    this.topRoll = 0,
    this.topPitch = 0,
    this.topYaw = 6,
    this.topX = 0,
  });
  final double x, y, z, roll, pitch, yaw, topRoll, topPitch, topYaw, topX;
}

/// A monitor on its way to the floor: how it leaves the arms ([up]: metres
/// a second), where its middle comes to rest ([to]: base figure metres from
/// the root, x and z), how it lies then ([lies]: degrees about x, y, z) and
/// when it is down ([lands]) and still ([still]; seconds after it is let
/// go).
class StackThrow {
  const StackThrow({
    required this.up,
    required this.to,
    required this.lies,
    required this.lands,
    required this.still,
    this.over = 0,
  });
  final double up, lands, still;
  final (double, double) to;
  final (double, double, double) lies;

  /// Whole turns more on the way.
  final double over;
}

/// What a move does with the pair.
class StackPlay {
  const StackPlay(this.sway, {this.release, this.low, this.high});
  final StackSway Function(double t) sway;

  /// When it leaves the arms (seconds; null: never), and how each goes.
  final double? release;
  final StackThrow? low, high;
}

/// A monitor's place: the middle of its base, and its turn (+z its screen).
typedef StackPlace = ({Vector3 at, Quaternion turn});

/// Both at one moment.
typedef StackPair = ({StackPlace low, StackPlace high});

const _deg = math.pi / 180;
final _up = Vector3(0, 1, 0);

Quaternion _about(double x, double y, double z, double degrees) =>
    Quaternion.axisAngle(Vector3(x, y, z), degrees * _deg);

/// [v] turned by [q] as a node turned by it is drawn. (The library's own
/// `Quaternion.rotated` turns it the other way round.)
Vector3 stackTurned(Quaternion q, Vector3 v) => q.conjugated().rotated(v);

/// His way ahead over the floor, as his hips are turned.
Vector3 stackAhead(Map<String, Matrix4> w) {
  final h = w['hips']!;
  final z = h.transformed3(Vector3(0, 0, 1)) - h.getTranslation()
    ..y = 0;
  return z.length < 1e-3 ? Vector3(0, 0, 1) : z.normalized();
}

/// A thing [half] its width (and [deep] its depths, back and front)
/// rocked by [roll] and [pitch] on the edges of its own base: the way its
/// base's middle goes.
Vector3 _rocked(Quaternion q, double roll, double pitch) {
  // (Over to his right it stands on its right edge; over ahead, on the
  // front one: whatever edge is down stays where it was.)
  final edge = Vector3(
    roll > 0 ? -stackWide / 2 : (roll < 0 ? stackWide / 2 : 0),
    0,
    pitch > 0 ? stackDeep / 2 : (pitch < 0 ? -stackDeep / 2 : 0),
  );
  return edge - stackTurned(q, edge);
}

/// The held pair for the figure posed as [w] (its joints' places), [k] its
/// size, its near side [out] metres ahead of the chest joint.
StackPair stackHeld(Map<String, Matrix4> w, double k, double out, StackSway s) {
  final ahead = stackAhead(w), left = _up.cross(ahead);
  final chest = w['chest']!.getTranslation();
  final facing = Quaternion.axisAngle(_up, math.atan2(ahead.x, ahead.z));
  final base =
      chest +
      ahead * (out + (stackDeep / 2 + s.z) * k) +
      left * (s.x * k) +
      Vector3(0, (s.y - stackDrop) * k, 0);
  final turn =
      facing *
      _about(0, 1, 0, s.yaw) *
      _about(1, 0, 0, s.pitch) *
      _about(0, 0, 1, s.roll);
  // The pair's own frame: x to his left, y up, z ahead, its base's middle
  // at 0.
  Vector3 at(Vector3 p) => base + stackTurned(turn, p * k);
  final rock = _about(1, 0, 0, s.topPitch) * _about(0, 0, 1, s.topRoll);
  final spin = _about(0, 1, 0, s.topYaw);
  const lowZ = -stackDeep / 2 + stackFront, highZ = -stackDeep / 2 - stackBack;
  final up =
      Vector3(s.topX, stackTall, 0) + _rocked(rock, s.topRoll, s.topPitch);
  return (
    low: (at: at(Vector3(0, 0, lowZ)), turn: turn * _about(0, 1, 0, 180)),
    high: (
      at: at(up + stackTurned(rock * spin, Vector3(0, 0, highZ))),
      turn: turn * rock * spin,
    ),
  );
}

/// How far under the chest joint the pair's base is held (base figure).
const stackDrop = 0.17;

/// How far ahead of the chest joint the pair's near side must be for the
/// figure posed as [w] with its skin at [points] (of the trunk and the
/// head: clothes, hair and all).
double stackNeeds(
  Map<String, Matrix4> w,
  double k,
  StackSway s,
  Iterable<Vector3> points,
) {
  final p = stackHeld(w, k, 0, s);
  final ahead = stackAhead(w);
  var most = 0.0;
  for (final (m, flip) in [(p.low, true), (p.high, false)]) {
    final back = m.turn.inverted();
    final along = stackTurned(back, ahead);
    if (along.z.abs() < 0.5) continue;
    for (final v in points) {
      final q = stackTurned(back, v - m.at) / k;
      if (q.y < 0 || q.y > stackTall || q.x.abs() > stackWide / 2) continue;
      final double need;
      if (flip) {
        // (its own +z looks back at him: past its screen is less than its
        // front)
        need = stackFront - q.z;
      } else {
        // (its housing, drawn in to its back, or beside that its cabinet)
        final tube = q.x.abs() < _tubeWide && q.y > _tubeLow && q.y < _tubeHigh;
        final u = ((_tubeWide - q.x.abs()) / (_tubeWide - _tubeEnd)).clamp(
          0.0,
          1.0,
        );
        need =
            q.z -
            (tube
                ? stackCabinet + (stackBack - stackCabinet) * u
                : stackCabinet);
      }
      if (need > most) most = need;
    }
  }
  return most * k;
}

/// The corners of a monitor (its cabinet's and its housing's back).
final _corners = [
  for (final x in const [-stackWide / 2, stackWide / 2])
    for (final y in const [0.0, stackTall])
      for (final z in const [stackCabinet, stackFront]) Vector3(x, y, z),
  for (final x in const [-_tubeEnd, _tubeEnd])
    for (final y in const [0.07 * stackBigger, 0.22 * stackBigger])
      Vector3(x, y, stackBack),
];
final _middle = Vector3(0, stackTall / 2, (stackCabinet + stackFront) / 2);

/// How high the middle of a monitor turned [q] is when it touches the floor.
double _stands(Quaternion q) {
  var low = double.infinity;
  for (final c in _corners) {
    low = math.min(low, stackTurned(q, c - _middle).y);
  }
  return -low;
}

Quaternion _mix(Quaternion a, Quaternion b, double u) {
  var d = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w;
  final s = d < 0 ? -1.0 : 1.0;
  d = (d * s).clamp(-1.0, 1.0);
  final o = math.acos(d);
  final (p, q) = o < 1e-4
      ? (1 - u, u)
      : (math.sin((1 - u) * o) / math.sin(o), math.sin(u * o) / math.sin(o));
  return Quaternion(
    a.x * p + b.x * q * s,
    a.y * p + b.y * q * s,
    a.z * p + b.z * q * s,
    a.w * p + b.w * q * s,
  )..normalize();
}

/// A monitor [t] seconds after it was let go at [from].
StackPlace stackFalls(StackPlace from, StackThrow f, double k, double t) {
  if (t <= 0) return from;
  final start = from.at + stackTurned(from.turn, _middle * k);
  final end =
      _about(0, 1, 0, f.lies.$2) *
      _about(1, 0, 0, f.lies.$1) *
      _about(0, 0, 1, f.lies.$3);
  final flown = (t / f.lands).clamp(0.0, 1.0);
  final slid = (t / f.still).clamp(0.0, 1.0);
  // It turns over in the air, is nearly down flat as it lands, and rocks
  // flat as it slides to a stop.
  final u = flown < 1
      ? 0.86 * flown
      : 0.86 + 0.14 * _ease((t - f.lands) / (f.still - f.lands));
  var turn = _mix(from.turn, end, u);
  if (f.over != 0 && flown < 1) {
    turn = _about(1, 0, 0, 360 * f.over * _ease(flown)) * turn;
  }
  // (quick at first, slowing on the floor)
  final way = 1 - math.pow(1 - slid, 1.7);
  final to = Vector3(f.to.$1 * k, 0, f.to.$2 * k);
  final floor = _stands(turn) * k;
  // Thrown up at [up] m/s and down so that it lands at [lands]; then one
  // small hop.
  final low = _stands(_mix(from.turn, end, 0.86)) * k;
  final rise = f.up * k;
  final g = 2 * (start.y - low + rise * f.lands) / (f.lands * f.lands);
  var y = start.y + rise * t - g * t * t / 2;
  if (flown >= 1) {
    final hop = (f.still - f.lands) * 0.55, h = t - f.lands;
    y = floor + (h < hop ? 0.05 * k * math.sin(math.pi * h / hop) : 0);
  }
  final mid = Vector3(
    start.x + (to.x - start.x) * way,
    math.max(y, floor),
    start.z + (to.z - start.z) * way,
  );
  return (at: mid - stackTurned(turn, _middle * k), turn: turn);
}

double _ease(double u) {
  final v = u.clamp(0.0, 1.0);
  return v * v * (3 - 2 * v);
}

/// Where both monitors are all through a clip (the figure's own space),
/// and how the figure's arms get round them.
class StackTrack {
  StackTrack(this.play, this.k, this.out, this.short);
  final StackPlay play;
  final double k;

  /// How far ahead of the chest joint the pair's near side is held, metres.
  final double out;

  /// How much nearer than this figure's body leaves room for, because its
  /// arms reach no further (metres; 0: it stands clear).
  final double short;

  /// The pair as it was when it was let go ([settleStack]).
  StackPair? let;

  /// The pair at [t], the figure's joints standing at [w] then.
  StackPair at(double t, Map<String, Matrix4> w) {
    final free = play.release, from = let;
    if (free == null || t <= free || from == null) {
      return stackHeld(w, k, out, play.sway(t));
    }
    return (
      low: stackFalls(from.low, play.low!, k, t - free),
      high: stackFalls(from.high, play.high!, k, t - free),
    );
  }
}

/// Where every named node under [root] stands now.
Map<String, Matrix4> stackWorlds(Node root) {
  final out = <String, Matrix4>{};
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, m) => out[n.name] = m.clone());
  }
  return out;
}

/// Notes where the pair of [clip] (as it is now, on the figure under
/// [root]) is let go, for the way it flies from there.
void settleStack(Node root, AnimationClip clip) {
  final track = stackTracks[clip];
  final free = track?.play.release;
  if (track == null || free == null) return;
  clip.apply(free);
  track.let = stackHeld(
    stackWorlds(root),
    track.k,
    track.out,
    track.play.sway(free),
  );
}

/// The stack's way through each clip built with one.
final stackTracks = Expando<StackTrack>();

/// Which joint each of [skin]'s points hangs on most.
List<String> stackOwners(Skin skin, int count) {
  final per = skin.jointIndices.length ~/ count;
  return [
    for (var v = 0; v < count; v++)
      () {
        var best = 0;
        for (var q = 1; q < per; q++) {
          if (skin.weights[v * per + q] > skin.weights[v * per + best]) {
            best = q;
          }
        }
        return boneAt(skin, v * per + best).name;
      }(),
  ];
}
