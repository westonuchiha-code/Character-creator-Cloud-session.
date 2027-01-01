// An arm that is thrown somewhere for a frame or two, put right: the last
// thing done to a clip's arms, after they are posed, given room
// (spacing.dart, free_arm.dart) and placed (hand_place.dart). Three things
// throw one: a hand that passes close by its shoulder, where the elbow has
// no side of its own and flips over to the other; the room made for an arm
// starting from one frame to the next; and a hand sent past its shoulder
// so near that the elbow folds and opens again at once.
//
// Only the frames round such a jump are touched: every key outside them is
// left as it is. First the elbow alone is led from where it is before to
// where it is after, the hand keeping its place and its turn; only where
// that does not do it is the arm itself eased. Nothing is taken that puts
// the arm deeper in the body than it was, and what is fast on purpose (a
// throw's release, a dancer's pop) stays fast. A hand that has hold of
// something (hand_place.dart's [handHolds]: the second hand on a staff)
// stays on it: its elbow is led across, its grip never.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'hand_place.dart' show HandHold, handHolds;
import 'moves.dart' show restPose;
import 'rig.dart';
import 'spacing.dart';

/// Whether [joint] of move [id] is meant to go so fast: a pop and a half
/// turn on the spot in two frames, and the throw of an energy ball, the arm
/// from beside the body to straight ahead in a tenth of a second.
bool meantFast(String id, String joint) =>
    id.startsWith('breakPop') ||
    ((id == 'energyFire' || id == 'energyBlast') &&
        joint.startsWith('lowerArm'));

double _between(Quaternion a, Quaternion b) =>
    2 *
    math.acos(
      (a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w).abs().clamp(0.0, 1.0),
    ) *
    180 /
    math.pi;

/// The frames a joint turning through [q] (thirty a second) is thrown out
/// to and straight back from (over [spike] degrees), or gets to in a single
/// step (over [snap]) while it hardly moves on either side.
List<int> armJumps(List<Quaternion> q, {double spike = 25, double snap = 45}) {
  final out = <int>[];
  for (var i = 1; i + 1 < q.length; i++) {
    final a = _between(q[i - 1], q[i]), b = _between(q[i], q[i + 1]);
    final least = math.min(a, b);
    final before = i >= 2 ? _between(q[i - 2], q[i - 1]) : 0.0;
    if (least > spike && _between(q[i - 1], q[i + 1]) < least * 0.6 ||
        a > snap && math.max(before, b) < a * 0.25) {
      out.add(i);
    }
  }
  return out;
}

/// For each figure (its root node), the moves built for it in which an arm
/// still jumps, no way across found: which arm and when.
final armJumpLeft = Expando<Map<String, List<({String side, double at})>>>();

/// One arm at one moment.
class _At {
  _At(this.local, this.shoulder, this.elbow, this.wrist, this.world);

  /// The upper arm, the fore arm and the hand in their own joints, and in
  /// the world; [above]: what the shoulder hangs from.
  final List<Quaternion> local, world;
  final Vector3 shoulder, elbow, wrist;
  Quaternion get above => world[0] * local[0].conjugated();
}

Quaternion _mix(Quaternion a, Quaternion b, double t) {
  final s = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w < 0 ? -1 : 1;
  return Quaternion(
    a.x + (b.x * s - a.x) * t,
    a.y + (b.y * s - a.y) * t,
    a.z + (b.z * s - a.z) * t,
    a.w + (b.w * s - a.w) * t,
  )..normalize();
}

double _smooth(double x) => x * x * (3 - 2 * x);

/// The way an arm is bent: down its bone, and square to that the axis the
/// elbow bends on. Null where it is as good as straight.
Quaternion? _bent(Vector3 bone, Vector3 axis) {
  final y = -bone.normalized();
  final x = axis - y * axis.dot(y);
  if (x.length < 1e-5) return null;
  x.normalize();
  final z = x.cross(y);
  return Quaternion.fromRotation(
    (Matrix4.identity()
          ..setEntry(0, 0, x.x)
          ..setEntry(1, 0, x.y)
          ..setEntry(2, 0, x.z)
          ..setEntry(0, 1, y.x)
          ..setEntry(1, 1, y.y)
          ..setEntry(2, 1, y.z)
          ..setEntry(0, 2, z.x)
          ..setEntry(1, 2, z.y)
          ..setEntry(2, 2, z.z))
        .getRotation(),
  )..normalize();
}

/// The arms' keys of [clip] as they are now, to know later how fast the
/// move itself has a hand go ([steadyArms]).
List<Channel> armKeys(Character c, AnimationClip clip) {
  final arms = {
    for (final side in ['L', 'R'])
      for (final part in ['upperArm', 'lowerArm', 'hand'])
        ?c.joints['$part$side'],
  };
  return [
    for (final ch in clip.channels)
      if (ch.path == AnimPath.rotation && arms.contains(ch.target))
        Channel(ch.target, ch.path, ch.times, Float32List.fromList(ch.values)),
  ];
}

/// The frames a hand gets to in a single step (over [least] metres) while
/// it hardly moves on either side, [steps] being how far it goes to each.
List<int> handJumps(List<double> steps, double least, {double share = 0.4}) => [
  for (var i = 1; i < steps.length; i++)
    if (steps[i] > least &&
        math.max(steps[i - 1], i + 1 < steps.length ? steps[i + 1] : 0) <
            steps[i] * share)
      i,
];

/// Takes the jumps out of both arms of [clip] on the figure [c]; [keyed]:
/// the arms as the move has them ([armKeys]), before any of it was fitted
/// to the figure. [head], [legs]: as for [spaceArms]. [marks]:
/// the moments a blow or a touch lands, when the hand stays where it is.
void steadyArms(
  Character c,
  AnimationClip clip,
  List<Channel> keyed, {
  bool head = true,
  bool legs = true,
  List<double> marks = const [],
}) {
  final was = {for (final n in c.joints.values) n: n.rotation.clone()};
  final hips = c.joints['hips'], at = hips?.position.clone();
  armJumpLeft[c.root]?.remove(clip.name);
  for (final side in ['L', 'R']) {
    _steady(c, clip, side, keyed, head, legs, marks);
  }
  for (final e in was.entries) {
    e.key.rotation = e.value;
  }
  if (at != null) hips!.position = at;
}

void _steady(
  Character c,
  AnimationClip clip,
  String side,
  List<Channel> keyed,
  bool head,
  bool legs,
  List<double> marks,
) {
  final names = ['upperArm$side', 'lowerArm$side', 'hand$side'];
  final joints = [for (final n in names) ?c.joints[n]];
  if (joints.length < 3) return;
  final channels = [
    for (final j in joints)
      clip.channels.indexWhere(
        (ch) => ch.target == j && ch.path == AnimPath.rotation,
      ),
  ];
  // (a hand with no keys keeps its own turn on its fore arm)
  if (channels[0] < 0 || channels[1] < 0) return;
  final d = clip.duration;

  double end(double x) => math.min(x, d - 1e-6);

  // Where the hand (or the elbow: [joint] 1) is, seen from the chest.
  final chest = c.joints['chest'] ?? c.joints['spine'];
  final size = c.hipsY / 0.865;
  Vector3 handAt(double t, [int joint = 2]) {
    restPose(c);
    clip.apply(end(t));
    Matrix4? body;
    Vector3? hand;
    for (final child in c.root.children) {
      child.visit(Matrix4.identity(), (n, w) {
        if (n == chest) body = w.clone();
        if (n == joints[joint]) hand = w.getTranslation();
      });
    }
    return body == null ? hand! : Matrix4.inverted(body!).transformed3(hand!);
  }

  // What the move itself has the hand do in the frame up to [t]: that,
  // however fast, is its own.
  double asKeyed(double t) {
    // (an arm with no keys of its own hangs as it is made)
    final own = List.of(clip.channels);
    clip.channels
      ..removeWhere(
        (ch) => ch.path == AnimPath.rotation && joints.contains(ch.target),
      )
      ..addAll(keyed.where((ch) => joints.contains(ch.target)));
    final step = (handAt(t) - handAt(t - 1 / 30)).length;
    clip.channels
      ..clear()
      ..addAll(own);
    return step;
  }

  // What the hand has hold of at [t] (between two keys that both hold,
  // too), if anything.
  final holds = handHolds[clip]?[side] ?? const <HandHold>[];
  HandHold? holdAt(double t) {
    for (final (i, h) in holds.indexed) {
      if ((h.t - t).abs() < 1e-3) return h;
      if (i > 0 &&
          h.t > t &&
          holds[i - 1].t < t &&
          h.t - holds[i - 1].t < 0.05) {
        return t - holds[i - 1].t < h.t - t ? holds[i - 1] : h;
      }
    }
    return null;
  }

  // How much of a turn of the fore arm in the frame up to [t] is the elbow
  // opening or closing between a shoulder and a hold that are where they
  // are (degrees): that is the pace of the thing held (a staff brought
  // down), not an arm thrown about.
  double byHold(double t) {
    if (holdAt(t) == null || holdAt(t - 1 / 30) == null) return 0;
    double bend(double x) {
      final hand = handAt(x), elbow = handAt(x, 1), top = handAt(x, 0);
      final a = (top - elbow).normalized(), b = (hand - elbow).normalized();
      return math.acos(a.dot(b).clamp(-1.0, 1.0)) * 180 / math.pi;
    }

    return (bend(t) - bend(t - 1 / 30)).abs();
  }

  /// Where any of the arm's joints jumps, over the limits of [armJumps], or
  /// the hand does (joint 3, in millimetres), in the frames an export
  /// writes ([half]: in those halfway between them) from [lo] to [hi];
  /// [strict]: what only comes near a jump too.
  List<_Jump> jumps({
    bool half = false,
    bool strict = false,
    double lo = 0,
    double hi = double.infinity,
  }) {
    final from = half ? 1 / 60 : 0.0;
    final times = <double>[
      for (var i = 0; from + i / 30 < d - 1e-6; i++)
        if (from + i / 30 >= lo - 0.11 && from + i / 30 <= hi + 0.11)
          from + i / 30,
      if (d <= hi + 0.11) d,
    ];
    final turns = [for (final _ in joints) <Quaternion>[]];
    final hands = <Vector3>[];
    for (final t in times) {
      hands.add(handAt(t));
      for (final (k, j) in joints.indexed) {
        turns[k].add(j.rotation.clone());
      }
    }
    final steps = [
      0.0,
      for (var i = 1; i < hands.length; i++) (hands[i] - hands[i - 1]).length,
    ];
    return [
        if (!clip.name.startsWith('breakPop'))
          for (final i in handJumps(
            steps,
            (strict ? 0.06 : 0.07) * size,
            share: strict ? 0.45 : 0.4,
          ))
            if (asKeyed(times[i]) < steps[i] * 0.5)
              (t: times[i], joint: 3, by: steps[i] * 1000),
        for (final (k, q) in turns.indexed)
          if (!meantFast(clip.name, names[k]))
            for (final i in armJumps(
              q,
              spike: strict ? 20 : 25,
              snap: strict ? 36 : 45,
            ))
              if (k != 1 || byHold(times[i]) < _between(q[i - 1], q[i]) * 0.8)
                (t: times[i], joint: k, by: _between(q[i - 1], q[i])),
      ].where((j) => j.t >= lo && j.t <= hi).toList()
      ..sort((a, b) => a.t.compareTo(b.t));
  }

  _At look(double t) {
    restPose(c);
    clip.apply(t);
    final w = <Node, Matrix4>{};
    for (final child in c.root.children) {
      child.visit(Matrix4.identity(), (n, m) {
        if (joints.contains(n)) w[n] = m.clone();
      });
    }
    return _At(
      [for (final j in joints) j.rotation.clone()],
      w[joints[0]]!.getTranslation(),
      w[joints[1]]!.getTranslation(),
      w[joints[2]]!.getTranslation(),
      [
        for (final j in joints)
          Quaternion.fromRotation(
            (w[j]!.getRotation())
              ..scale(1 / w[j]!.getRotation().getColumn(0).length),
          )..normalize(),
      ],
    );
  }

  // The grip in the world, and the way what it holds runs, at [t].
  (Vector3, Vector3) gripAt(double t, HandHold h) {
    final p = look(end(t));
    // (the hand's place and turn: a closed mitt's own scale is not in it)
    return (p.wrist + p.world[2].rotated(h.at), p.world[2].rotated(h.along));
  }

  double deepAt(double t) {
    restPose(c);
    clip.apply(t);
    return armInBody(c.root, side);
  }

  // What the hand holds (a wand, a sword), in the hand's own space, and how
  // near any of it comes to the bone of the fore arm at [t].
  final held = <Vector3>[
    for (final n in joints[2].children)
      if (n.name.startsWith('weapon ') && n.mesh != null)
        for (var i = 0; i < n.mesh!.positions.length; i += 3)
          n.local.transformed3(
            Vector3(
              n.mesh!.positions[i],
              n.mesh!.positions[i + 1],
              n.mesh!.positions[i + 2],
            ),
          ),
  ];
  double heldFrom(double t) {
    if (held.isEmpty) return double.infinity;
    restPose(c);
    clip.apply(end(t));
    // (the elbow, from the hand: the wrist is at its origin)
    final hand = joints[2];
    final elbow = Matrix4.inverted(hand.local).transformed3(Vector3.zero());
    var least = double.infinity;
    for (final p in held) {
      // (past the wrist: in the fist it is always as near)
      final x = p.dot(elbow) / elbow.length2;
      if (x < 0.05 || x > 1.1) continue;
      least = math.min(least, (p - elbow * x).length);
    }
    return least;
  }

  List<Channel?> now() => [
    for (final i in channels) i < 0 ? null : clip.channels[i],
  ];
  void use(List<Channel?> own) {
    for (final (k, i) in channels.indexed) {
      if (i >= 0) clip.channels[i] = own[k]!;
    }
  }

  /// The most any joint of the arm turns in a frame between [lo] and [hi]
  /// (not one meant to be so fast).
  double sharpest(double lo, double hi) {
    var most = 0.0;
    final at = <List<Quaternion>>[];
    for (var x = math.max(0.0, lo); x <= math.min(hi, d); x += 1 / 60) {
      clip.apply(end(x));
      at.add([for (final j in joints) j.rotation.clone()]);
    }
    for (var i = 2; i < at.length; i++) {
      for (var k = 0; k < 3; k++) {
        if (meantFast(clip.name, names[k])) continue;
        most = math.max(most, _between(at[i - 2][k], at[i][k]));
      }
    }
    return most;
  }

  /// Leads the arm across the jump at [t]; whether a way was found. [calm]:
  /// only one that takes the most of the jump away, not merely enough of it
  /// (a thrust as fast as it is has none).
  bool mend(double t, {required bool calm}) {
    final own = now();
    final sharp = sharpest(t - 0.1, t + 0.07);
    for (final wide in [
      0.05, 0.07, 0.1, 0.13, 0.17, 0.22, 0.28, //
      if (!calm) ...[0.35, 0.45],
    ]) {
      // (the jump is in the step that ends at t)
      final a = math.max(0.0, t - 1 / 60 - wide);
      final b = math.min(d, t - 1 / 60 + wide);
      final times = <double>[a];
      final all = <double>{
        for (var k = (a * 60).ceil(); k / 60 < b; k++) k / 60,
        for (final ch in own)
          if (ch != null)
            for (final x in ch.times)
              if (x > a && x < b) x,
      }.toList()..sort();
      for (final x in all) {
        if (x - times.last > 1e-3 && b - x > 1e-3) times.add(x);
      }
      times.add(b);
      final posed = [for (final x in times) look(end(x))];
      final deep = [for (final x in times) deepAt(end(x))];
      final clear = [for (final x in times) heldFrom(x)];
      // (jumps already there off to one side are not this one's to answer
      // for)
      List<_Jump> near(bool half) =>
          jumps(half: half, strict: true, lo: a - 0.04, hi: b + 0.04);
      final had = [near(false), near(true)];
      // (the hand itself jumping; one only quick, as in a thrust, is not)
      final fast = [
        for (final half in const [false, true])
          for (final j in jumps(half: half, lo: t - 0.04, hi: t + 0.04))
            if (j.joint == 3) j.by / 1000,
      ].fold(0.0, math.max);
      // How far the elbow and the hand go in a frame, at the jump and in
      // the rest of these frames: a hand's jump is spread, not moved along,
      // no elbow is sent whirling to do it, and an arm that is quick all
      // along is not slowed.
      double step(double x, int joint) =>
          (handAt(x + 1 / 30, joint) - handAt(x, joint)).length;
      final most = [
        for (final joint in const [1, 2])
          () {
            var jump = 0.0, quick = 0.05 * size;
            for (var x = a; x < b; x += 1 / 60) {
              final by = step(x, joint);
              if (x < t + 1 / 60 && x + 1 / 30 > t - 1 / 20) {
                jump = math.max(jump, by);
              } else {
                quick = math.max(quick, by);
              }
            }
            return math.max(quick, jump * (fast > 0 ? 0.7 : 1.02));
          }(),
      ];
      // (a thrust or a throw is as fast as it was: its hand does not jump)
      double top() =>
          [for (var x = a; x < b; x += 1 / 60) step(x, 2)].fold(0.0, math.max);
      final speed = fast > 0 ? 0.0 : top() * 0.93;
      // At a blow or a touch ([marks]) the hand is where it was.
      final kept = [
        for (final m in marks)
          if (m > a && m < b) (m, handAt(m)),
      ];
      // What the hand has hold of, it keeps hold of.
      final grips = [
        for (final x in times)
          if (holdAt(x) case final h?) (x, h, gripAt(x, h)),
      ];
      bool good() {
        for (final (x, h, was) in grips) {
          final now = gripAt(x, h);
          if ((now.$1 - was.$1).length > 0.003 * size) return false;
          if (now.$2.dot(was.$2) < 0.996) return false;
        }
        for (final half in const [false, true]) {
          for (final j in near(half)) {
            final was = had[half ? 1 : 0].any(
              (h) => h.t == j.t && h.joint == j.joint && h.by >= j.by - 1,
            );
            final here = (j.t - t).abs() < 0.04 && (j.joint < 3 || fast > 0);
            if (!was || here) return false;
          }
        }
        for (var x = a; x < b; x += 1 / 60) {
          if (step(x, 1) > most[0] || step(x, 2) > most[1]) return false;
        }
        if (speed > 0 && top() < speed) return false;
        for (final (x, at) in kept) {
          if ((handAt(x) - at).length > 0.01 * size) return false;
        }
        if (calm && sharpest(a, b) > math.max(30, sharp * 0.45)) return false;
        for (final (i, x) in times.indexed) {
          if (deepAt(end(x)) > deep[i] + 0.004) return false;
          // (nor what is held any nearer the arm that holds it)
          final off = heldFrom(x);
          if (off < 0.25 * size && off < clear[i] - 0.0005) return false;
        }
        return true;
      }

      for (final turns in _ways(times, posed, side == 'L' ? 1 : -1)) {
        if (turns == null) continue;
        use([
          for (final (k, ch) in own.indexed)
            if (ch == null)
              null
            else
              _spliced(ch, times, [for (final q in turns) q[k]]),
        ]);
        if (good()) return true;
        use(own);
      }
      // (none of them clear of the body: the same, each given room from it)
      if (wide < 0.1) continue;
      for (final turns in _ways(times, posed, side == 'L' ? 1 : -1).skip(2)) {
        if (turns == null) continue;
        final led = [
          for (final (k, ch) in own.indexed)
            if (ch != null)
              Channel(
                ch.target,
                ch.path,
                Float32List.fromList(times),
                Float32List.fromList([
                  for (final q in turns) ...[q[k].x, q[k].y, q[k].z, q[k].w],
                ]),
              ),
        ];
        final part = AnimationClip(clip.name, [
          for (final ch in clip.channels)
            if (!own.contains(ch)) ch,
          ...led,
        ], duration: d);
        final free = {
          for (final e in c.joints.entries)
            if (!e.key.endsWith(side == 'L' ? 'R' : 'L')) e.key: e.value,
        };
        if (!spaceArms(
          c.root,
          free,
          part,
          times.length,
          () => restPose(c),
          head: head,
          legs: legs,
        )) {
          continue;
        }
        final roomy = [
          for (var i = 0; i < times.length; i++)
            [
              for (final ch in led)
                Quaternion(
                  ch.values[i * 4],
                  ch.values[i * 4 + 1],
                  ch.values[i * 4 + 2],
                  ch.values[i * 4 + 3],
                ),
            ],
        ];
        // (the ends are the move's own)
        for (final (i, x) in times.indexed) {
          final by = (math.min(x - a, b - x) / (wide * 0.4)).clamp(0.0, 1.0);
          for (var k = 0; k < led.length; k++) {
            roomy[i][k] = _mix(posed[i].local[k], roomy[i][k], _smooth(by));
          }
        }
        use([
          for (final (k, ch) in own.indexed)
            if (ch == null)
              null
            else
              _spliced(ch, times, [for (final q in roomy) q[k]]),
        ]);
        if (good()) return true;
        use(own);
      }
    }
    return false;
  }

  var found = jumps();
  if (found.isEmpty) return;
  print(
    'FOUND ${clip.name} $side ${[for (final j in found) '${j.t.toStringAsFixed(2)}:${j.joint}:${j.by.round()}']}',
  ); //DBG
  restPose(c);
  measureRoom(c.root);
  for (var pass = 0; pass < 4 && found.isNotEmpty; pass++) {
    var any = false;
    for (final j in found) {
      // (one led across may have taken the next with it)
      if (jumps(lo: j.t - 0.01, hi: j.t + 0.01).isEmpty) continue;
      if (mend(j.t, calm: true) || mend(j.t, calm: false)) any = true;
    }
    found = jumps();
    if (!any) break; //DBG
  }
  if (found.isNotEmpty) print('LEFT ${clip.name} $side $found'); //DBG
  if (found.isNotEmpty) {
    (armJumpLeft[c.root] ??= {}).putIfAbsent(clip.name, () => []).addAll([
      for (final j in found) (side: side, at: j.t),
    ]);
  }
}

/// A jump: the frame it gets to, which of the arm's joints (3: the hand's
/// place), how far (degrees; millimetres).
typedef _Jump = ({double t, int joint, double by});

/// The ways an arm may be led across a jump, the gentlest first: the elbow
/// alone, then the arm eased, then eased and swung out round the body.
Iterable<List<List<Quaternion>>?> _ways(
  List<double> times,
  List<_At> posed,
  double out,
) sync* {
  yield _elbowLed(times, posed, 0);
  yield _elbowLed(times, posed, out);
  final eased = _armEased(times, posed);
  yield eased;
  final long =
      (posed.first.elbow - posed.first.shoulder).length +
      (posed.first.wrist - posed.first.elbow).length;
  for (final far in const [0.15, 0.3, 0.45]) {
    for (final way in [
      Vector3(out, 0, 0),
      Vector3(0.7 * out, 0, 0.7),
      Vector3(0.7 * out, 0.7, 0),
    ]) {
      yield _elbowLed(times, posed, 0, round: way * (far * long));
      yield _elbowLed(times, posed, out, round: way * (far * long));
    }
  }
  for (final swing in const [0.2, 0.4, 0.6, 0.9]) {
    for (final way in [
      Vector3(0, 0, out),
      Vector3(-0.7, 0, 0.7 * out),
      Vector3(0.7, 0, 0.7 * out),
    ]) {
      yield [
        for (final (i, q) in eased.indexed)
          () {
            final x = (times[i] - times.first) / (times.last - times.first);
            final h = math.sin(math.pi * x);
            final above = posed[i].above;
            final turn = Quaternion.axisAngle(way, swing * h * h);
            return [
              (above.conjugated() * turn * above * q[0])..normalize(),
              q[1],
              q[2],
            ];
          }(),
      ];
    }
  }
}

/// [ch] with its keys between the first and last of [times] taken out and
/// [turns] put in at [times]; every other key as it is.
Channel _spliced(Channel ch, List<double> times, List<Quaternion> turns) {
  final at = <double>[], values = <double>[];
  void add(double t, double x, double y, double z, double w) {
    final n = values.length;
    final s =
        n > 0 &&
            values[n - 4] * x +
                    values[n - 3] * y +
                    values[n - 2] * z +
                    values[n - 1] * w <
                0
        ? -1.0
        : 1.0;
    at.add(t);
    values.addAll([x * s, y * s, z * s, w * s]);
  }

  void keep(bool Function(double) which) {
    for (var i = 0; i < ch.times.length; i++) {
      if (!which(ch.times[i])) continue;
      final v = ch.values;
      add(ch.times[i], v[i * 4], v[i * 4 + 1], v[i * 4 + 2], v[i * 4 + 3]);
    }
  }

  keep((t) => t < times.first - 1e-4);
  for (final (i, q) in turns.indexed) {
    add(times[i], q.x, q.y, q.z, q.w);
  }
  keep((t) => t > times.last + 1e-4);
  return Channel(
    ch.target,
    AnimPath.rotation,
    Float32List.fromList(at),
    Float32List.fromList(values),
  );
}

/// The arm with its hand where it is and turned as it is, the elbow led
/// from where it is at the first of [times] to where it is at the last
/// ([out] not 0: by way of that side, away from the body). [round]: the
/// hand too is led from the one to the other, that far out on the way.
List<List<Quaternion>>? _elbowLed(
  List<double> times,
  List<_At> posed,
  double out, {
  Vector3? round,
}) {
  Vector3 off(_At p) => p.elbow - p.shoulder;
  Vector3 fore(_At p) => p.wrist - p.elbow;
  (Quaternion, Quaternion)? own(_At p) {
    final axis = off(p).cross(fore(p));
    final u = _bent(off(p), axis), f = _bent(fore(p), axis);
    if (u == null || f == null) return null;
    return (u.conjugated() * p.world[0], f.conjugated() * p.world[1]);
  }

  final first = own(posed.first), last = own(posed.last);
  if (first == null || last == null) return null;
  final e0 = off(posed.first).normalized(), e1 = off(posed.last).normalized();
  final via = Vector3(out, -0.25, 0).normalized();
  Vector3 between(Vector3 a, Vector3 b, double x) {
    final angle = math.acos(a.dot(b).clamp(-1.0, 1.0));
    if (angle < 1e-4) return a.clone();
    var side = b - a * a.dot(b);
    // (straight across: down and out is the way an elbow goes)
    if (side.length < 1e-3) side = via - a * a.dot(via);
    side.normalize();
    return a * math.cos(angle * x) + side * math.sin(angle * x);
  }

  final turns = <List<Quaternion>>[];
  for (final (i, p) in posed.indexed) {
    if (i == 0 || i == posed.length - 1) {
      turns.add(p.local);
      continue;
    }
    final x = _smooth((times[i] - times.first) / (times.last - times.first));
    final aim = out == 0
        ? between(e0, e1, x)
        : x < 0.5
        ? between(e0, via, x * 2)
        : between(via, e1, x * 2 - 1);
    final l1 = off(p).length, l2 = fore(p).length;
    var to = p.wrist - p.shoulder, hand = p.world[2];
    if (round != null) {
      final h = math.sin(math.pi * x);
      final a = posed.first.wrist - posed.first.shoulder;
      final b = posed.last.wrist - posed.last.shoulder;
      to = a * (1 - x) + b * x + round * h;
      hand = _mix(posed.first.world[2], posed.last.world[2], x);
      final most = math.max(a.length, math.max(b.length, (l1 + l2) * 0.98));
      if (to.length > most) to = to * (most / to.length);
    }
    final far = to.length;
    if (far < 1e-4) return null;
    final along = to / far;
    final mid = (far * far + l1 * l1 - l2 * l2) / (2 * far);
    final high = math.sqrt(math.max(0, l1 * l1 - mid * mid));
    final up = aim - along * aim.dot(along);
    if (up.length < 0.05) return null;
    final elbow = along * mid + up.normalized() * high;
    final wrist = to - elbow;
    final axis = elbow.cross(wrist);
    final u = _bent(elbow, axis), f = _bent(wrist, axis);
    if (u == null || f == null) return null;
    final upper = u * _mix(first.$1, last.$1, x);
    final lower = f * _mix(first.$2, last.$2, x);
    turns.add([
      (p.above.conjugated() * upper)..normalize(),
      (upper.conjugated() * lower)..normalize(),
      (lower.conjugated() * hand)..normalize(),
    ]);
  }
  return turns;
}

/// Each joint of the arm eased over the frames round it, most in the middle
/// of [times] and not at all at either end.
List<List<Quaternion>> _armEased(List<double> times, List<_At> posed) {
  final middle = (times.first + times.last) / 2;
  final half = (times.last - times.first) / 2;
  return [
    for (final (i, p) in posed.indexed)
      [
        for (var k = 0; k < 3; k++)
          () {
            final reach = half - (times[i] - middle).abs();
            if (reach <= 1e-4) return p.local[k];
            final q = p.local[k];
            var x = 0.0, y = 0.0, z = 0.0, w = 0.0;
            for (var j = 0; j < times.length; j++) {
              final near = 1 - (times[j] - times[i]).abs() / (reach + 1e-3);
              if (near <= 0) continue;
              // (each key counts for the time it stands for)
              final a = times[math.max(0, j - 1)];
              final b = times[math.min(times.length - 1, j + 1)];
              final o = posed[j].local[k];
              final s = o.x * q.x + o.y * q.y + o.z * q.z + o.w * q.w < 0
                  ? -1
                  : 1;
              final by = near * (b - a) * s;
              x += o.x * by;
              y += o.y * by;
              z += o.z * by;
              w += o.w * by;
            }
            return Quaternion(x, y, z, w)..normalize();
          }(),
      ],
  ];
}

/// What a game is told of an arm of move [id] that still jumps on the
/// figure [c] (a clip's extras `armFit`, graded as the other fit markers);
/// null where none does, which is nearly always. It never refuses anything.
Map<String, Object>? armJumpFit(String id, Character c) {
  final left = armJumpLeft[c.root]?[id];
  if (left == null || left.isEmpty) return null;
  double r2(double v) => (v * 100).round() / 100;
  return {
    'marker': 'yellow',
    'conflicts': [
      for (final (side, at) in {for (final j in left) (j.side, r2(j.at))})
        {
          'code': 'armJumps',
          'level': 'yellow',
          'part': side == 'L' ? 'left arm' : 'right arm',
          'at': at,
          'says':
              'the ${side == 'L' ? 'left' : 'right'} arm gets round the body '
              'in a frame or two at $at s: too short to go round it',
        },
    ],
    'blocks': false,
  };
}
