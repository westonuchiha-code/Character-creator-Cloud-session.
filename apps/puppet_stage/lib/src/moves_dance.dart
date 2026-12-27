// Hip hop dance steps as loops on the beat, shown as "Dance 1", "Dance 2",
// ... (owner's call: the motion capture isn't exact, so the steps don't
// carry real dance names; numbers are easier to refine and talk about).
// The ids below are internal only (saved projects use them).
//
// The motion was measured from reference videos of dancers (pose tracking
// on every frame) and fitted to our skeleton: hips that bounce, slide and
// turn, a chest and shoulders that groove, knees that bend, feet planted
// by leg IK. The keys live in moves_dance_data.dart, written by
// tool/mocap_retarget_test.dart (see tool/MOCAP.md); the hand polish on top
// is in [_polish] below.
//
// Every step is a whole number of beats at [danceBpm] (a beat is
// [danceBeat] seconds); play a move faster or slower with the action's
// rate to sit on another song's tempo (rate = songBpm / danceBpm).
import 'dart:math' as math;

import 'dance_cleanup.dart';
import 'dance_spacing_data.dart';
import 'moves.dart';
import 'moves_dance_data.dart';
import 'moves_more.dart';

const danceBpm = 100.0;
const danceBeat = 60 / danceBpm;

/// The joints of a key line in moves_dance_data.dart, in order.
const _joints = [
  'hips', 'spine', 'chest', 'neck', 'head', //
  'upperArmL', 'lowerArmL', 'upperArmR', 'lowerArmR',
  'upperLegL', 'lowerLegL', 'footL', 'upperLegR', 'lowerLegR', 'footR',
];

/// The steps in the order of the reference videos.
const danceOrder = [
  'runningMan', 'rogerRabbit', 'tomAndJerry', 'flyGirls', 'bizMarkie', //
  'roboCop', 'rooftop', 'wop', 'baseballBat', 'houseParty', 'creep',
  'bartSimpson', 'cabbagePatch', 'fila', 'newSchoolShake', 'oldSchoolShake',
  'smurf', 'prep', 'reebok', 'happyFeet',
  'riverWave', 'riverSway', 'riverTwist', 'alleyCombo', 'alleyStrut',
  'alleyBounce', 'riverSweep', 'riverTurn', 'riverReach', 'riverBow',
  'riverSpell', 'riverKnees', 'partyMachine', 'butterfly', 'butterflyB',
  'bartTwo', 'pepperSeed', 'pepperSeedB', 'brooklyn', 'brooklynB',
  'chainAlley', 'chainRiver', 'chainBlock', 'nodPoint', 'nodRoll', 'nodSway',
  'clubPoint', 'clubHips', 'clubSpread', 'clubWave', 'clubHop', 'clubCheer',
  'clubLow', 'clubCall', 'chainClub', 'chainClubB',
  'maskFeet', 'maskFeetB',
  'fieldKnees', 'fieldWings', 'fieldStomp', 'fieldSway',
  'breakRock', 'breakPop', 'breakCross',
  'gogoElbows', 'gogoSwing', 'gogoStep',
  'singSway', 'singReach',
  'mixReach', 'mixWings', 'mixSlant', 'mixGroove', 'mixSky',
  'maskFeetToon', 'maskFeetBToon',
];

/// The name a step is shown by: "Dance n", n being its place in [danceOrder].
String danceLabel(String id) => 'Dance ${danceOrder.indexOf(id) + 1}';

/// A change to one key of a step, by hand: [phase] is 0..1 round the loop.
typedef Polish = Pose Function(double phase, Pose pose);

/// Hand polish per step, on top of the measured motion (none needed so
/// far: the steps are tuned by their settings in the retarget tool). Only
/// change the upper body here: the legs are solved for planted feet.
final _polish = <String, Polish>{};

/// Keys where the tracker slipped for one frame (every leg joint jerks
/// away and straight back): their legs are set halfway between the keys
/// on either side. Only keys where neither foot is planted.
const _trackerSlips = <String, List<int>>{};

/// Keys (first to last) where the tracker lost one leg's turn: those
/// joints go evenly from the key before to the key after. The stomp's
/// knee lift had its thigh twisted 76 degrees inwards for two keys, the
/// lifted foot through the standing thigh; the lift and the bend of the
/// knee stay as measured. By the measured step (a mix over it has the
/// same legs).
const _twistSlips = <String, (int, int, List<String>)>{
  'fieldStomp': (10, 11, ['upperLegR', 'footR']),
};

const _legJoints = [
  'upperLegL', 'lowerLegL', 'footL', 'upperLegR', 'lowerLegR', 'footR', //
];

typedef _Quat = (double, double, double, double);

/// The rotation of Euler angles in degrees (Y, then X, then Z: as cast.dart's
/// euler).
_Quat _quat((double, double, double) e) {
  const k = math.pi / 360;
  final (cx, sx) = (math.cos(e.$1 * k), math.sin(e.$1 * k));
  final (cy, sy) = (math.cos(e.$2 * k), math.sin(e.$2 * k));
  final (cz, sz) = (math.cos(e.$3 * k), math.sin(e.$3 * k));
  // (w, x, y, z) of Ry * Rx * Rz.
  return (
    cy * cx * cz + sy * sx * sz,
    cy * sx * cz + sy * cx * sz,
    sy * cx * cz - cy * sx * sz,
    cy * cx * sz - sy * sx * cz,
  );
}

/// Euler angles in degrees (as [_quat] takes them) of a rotation.
(double, double, double) _euler(_Quat q) {
  final (w, x, y, z) = q;
  const d = 180 / math.pi;
  final m12 = 2 * (y * z - w * x);
  final m02 = 2 * (x * z + w * y), m22 = 1 - 2 * (x * x + y * y);
  final m10 = 2 * (x * y + w * z), m11 = 1 - 2 * (x * x + z * z);
  return (
    math.asin((-m12).clamp(-1.0, 1.0)) * d,
    math.atan2(m02, m22) * d,
    math.atan2(m10, m11) * d,
  );
}

/// The rotation halfway between [a] and [b] (Euler angles in degrees).
(double, double, double) halfway(
  (double, double, double) a,
  (double, double, double) b,
) {
  final p = _quat(a);
  var q = _quat(b);
  if (p.$1 * q.$1 + p.$2 * q.$2 + p.$3 * q.$3 + p.$4 * q.$4 < 0) {
    q = (-q.$1, -q.$2, -q.$3, -q.$4);
  }
  final m = (p.$1 + q.$1, p.$2 + q.$2, p.$3 + q.$3, p.$4 + q.$4);
  final n = math.sqrt(m.$1 * m.$1 + m.$2 * m.$2 + m.$3 * m.$3 + m.$4 * m.$4);
  return _euler((m.$1 / n, m.$2 / n, m.$3 / n, m.$4 / n));
}

/// For each step, which feet (left, right) stand planted at each key.
final dancePlants = <String, List<(bool, bool)>>{};

/// The steps (and reference clips) played exactly as measured, without the
/// clean-up of dance_cleanup.dart: the fast footwork (16 keys a beat, its
/// speed is the point), the arm figures keyed by hand (their big swings
/// would be doubled through the wrong side) and the reference clips.
const _asMeasured = {
  'maskFeet', 'maskFeetB', 'nodPoint', 'nodRoll', 'nodSway', //
  'ref6Idle', 'ref6Wave',
};

/// The clean-up of each measured step (dance_cleanup.dart); null: none.
CleanCfg? danceCleanup(String id) {
  if (_asMeasured.contains(id)) return null;
  return _cleanups[id] ?? const CleanCfg();
}

/// Steps that need more than the standard clean-up.
const _cleanups = <String, CleanCfg>{
  // The right arm lost: it does what the left one does.
  'creep': CleanCfg(mirrorArm: 'R'),
  // Their cuts land as the hips rise or start to turn: eased through.
  'cabbagePatch': CleanCfg(seamHips: true),
  'breakCross': CleanCfg(seamHips: true),
  'fieldKnees': CleanCfg(seamHips: true),
  // Smoothing turned its elbow the wrong way: flips out, the rest as fast
  // as measured.
  'maskFeetBToon': CleanCfg(smooth: false),
};

/// The keys of a measured step as poses, and its planted feet.
(List<Pose>, List<(bool, bool)>) _measured(String id) {
  final lines = [
    for (final l in danceData[id]!.$3.split('\n'))
      if (l.trim().isNotEmpty) l.trim().split(' '),
  ];
  final poses = <Pose>[];
  final plants = <(bool, bool)>[];
  for (final l in lines) {
    final v = [for (final s in l.take(3 + _joints.length * 3)) double.parse(s)];
    poses.add(<String, (double, double, double)>{
      'lift': (v[0], 0, 0),
      'slide': (v[1], v[2], 0),
      for (final (j, name) in _joints.indexed)
        name: (v[3 + j * 3], v[4 + j * 3], v[5 + j * 3]),
    });
    plants.add((l.last[0] == '1', l.last[1] == '1'));
  }
  return (poses, plants);
}

/// A step re-timed by hand: each run of measured keys in [stretch]
/// (first key, last key, over) plays over [over] keys instead of
/// last - first (a spin slowed down), the loop becoming [beats] beats.
/// [spin] turns the hips one clean full turn over each run (one camera
/// loses a dancer's back), and [hop] metres is how high the hips hop over
/// each run, both legs tucked and no foot planted.
class _Retime {
  const _Retime(this.beats, this.stretch, {this.spin = false, this.hop = 0});
  final int beats;
  final List<(int, int, int)> stretch;
  final bool spin;
  final double hop;
}

const _retimes = <String, _Retime>{
  // Both quick turns take about twice their keys, with a hop; the first
  // lands straight into its lift-off (key 19), so no planted key sits
  // between the hop and the next step.
  'breakPop': _Retime(6, [(12, 19, 15), (25, 31, 14)], spin: true, hop: 0.07),
};

const _tuckL = {
  'upperLegL': (-42.0, 0.0, 6.0),
  'lowerLegL': (70.0, 0.0, 0.0),
  'footL': (25.0, 0.0, 0.0),
};
const _tuckR = {
  'upperLegR': (-42.0, 0.0, -6.0),
  'lowerLegR': (70.0, 0.0, 0.0),
  'footR': (25.0, 0.0, 0.0),
};

/// [p] hopping: the hips [up] metres higher and the legs [w] of the way
/// to tucked.
Pose _hop(Pose p, double up, double w) => {
  ...p,
  'lift': (p['lift']!.$1 + up, 0, 0),
  for (final e in {..._tuckL, ..._tuckR}.entries)
    e.key: _slerp(p[e.key]!, e.value, w),
};

(List<Pose>, List<(bool, bool)>) _retime(
  List<Pose> poses,
  List<(bool, bool)> plants,
  _Retime r,
) {
  final n = poses.length;
  poses = [for (final p in poses) Map.of(p)];
  // Where each measured key lands, in keys of the new loop.
  final at = List<double>.filled(n + 1, 0);
  for (var i = 0; i < n; i++) {
    var step = 1.0;
    for (final (a, b, over) in r.stretch) {
      if (i >= a && i < b) step = over / (b - a);
    }
    at[i + 1] = at[i] + step;
  }
  if (r.spin) {
    for (final (a, b, _) in r.stretch) {
      final y0 = poses[a]['hips']!.$2;
      final dir = poses[a + 1]['hips']!.$2 < y0 ? -1 : 1;
      for (var i = a; i <= b; i++) {
        final h = poses[i]['hips']!;
        poses[i]['hips'] = (h.$1, y0 + dir * 360 * (i - a) / (b - a), h.$3);
      }
    }
  }
  final m = at[n].round();
  final out = <Pose>[];
  final outPlants = <(bool, bool)>[];
  var i = 0;
  for (var k = 0; k < m; k++) {
    while (i + 1 < n && at[i + 1] <= k + 1e-9) {
      i++;
    }
    final t = ((k - at[i]) / (at[i + 1] - at[i])).clamp(0.0, 1.0);
    final j = (i + 1) % n;
    var pose = t < 1e-9 ? poses[i] : _mix(poses[i], poses[j], t);
    var planted = (
      plants[i].$1 && (t < 1e-9 || plants[j].$1),
      plants[i].$2 && (t < 1e-9 || plants[j].$2),
    );
    for (final (a, b, _) in r.stretch) {
      final u = (k - at[a]) / (at[b] - at[a]);
      if (r.hop <= 0 || u <= 0 || u >= 1) continue;
      // Through the run the legs and the hips' height go straight from
      // the key before it to the key after (the tracker's legs mid-turn
      // are noise), and the hop rides on that.
      final ends = _mix(poses[a], poses[b], u);
      pose = {
        ...pose,
        'lift': ends['lift']!,
        for (final j in _legJoints) j: ends[j]!,
      };
      // Up and down with no kick at either end: the keys either side
      // stand planted, and a curve through them must not pull a foot.
      final s = 0.5 - 0.5 * math.cos(2 * math.pi * u);
      final w = s * s;
      pose = _hop(pose, r.hop * w, w);
      planted = (false, false);
    }
    out.add(pose);
    outPlants.add(planted);
  }
  return (out, outPlants);
}

Move _decode(String id) {
  final mix = danceMixes[id];
  final base = mix?.$1 ?? id;
  final label = danceLabel(id);
  var (poses, plants) = _measured(base);
  final cfg = danceCleanup(id);
  if (cfg != null) poses = cleanMeasured(poses, plants, cfg);
  final retime = _retimes[id];
  if (retime != null) (poses, plants) = _retime(poses, plants, retime);
  final beats = retime?.beats ?? danceData[base]!.$2;
  final n = poses.length;
  final duration = beats * danceBeat;
  final polish = _polish[id];
  final keys = <(double, Pose)>[];
  for (var (i, pose) in poses.indexed) {
    if (polish != null) pose = polish(i / n, pose);
    if (mix != null) pose = {...pose, ...mix.$2(beats * i / n)};
    keys.add((duration * i / n, pose));
  }
  for (final i in _trackerSlips[id] ?? const <int>[]) {
    final before = keys[(i + n - 1) % n].$2, after = keys[(i + 1) % n].$2;
    final pose = Map.of(keys[i].$2);
    for (final j in _legJoints) {
      pose[j] = halfway(before[j]!, after[j]!);
    }
    keys[i] = (keys[i].$1, pose);
  }
  if (_twistSlips[base] case (final first, final last, final joints)) {
    final before = keys[first - 1].$2, after = keys[last + 1].$2;
    for (var i = first; i <= last; i++) {
      final t = (i - first + 1) / (last - first + 2);
      keys[i] = (
        keys[i].$1,
        {
          ...keys[i].$2,
          for (final j in joints) j: _slerp(before[j]!, after[j]!, t),
        },
      );
    }
  }
  // The loop closes on its first key.
  keys.add((duration, keys.first.$2));
  dancePlants[id] = plants;
  return Move(id, label, duration, keys);
}

/// Arms by hand, at a time in beats.
typedef ArmFigure = Pose Function(double beat);

// Arm poses for the figures below (left, right: upper and lower arm).
const _hipL = {'upperArmL': (8.0, 0.0, 50.0), 'lowerArmL': (-20.0, 0.0, -80.0)};
const _hipR = {'upperArmR': (8.0, 0.0, -50.0), 'lowerArmR': (-20.0, 0.0, 80.0)};
const _lowL = {'upperArmL': (0.0, 0.0, 38.0), 'lowerArmL': (0.0, 0.0, 10.0)};
const _lowR = {'upperArmR': (0.0, 0.0, -38.0), 'lowerArmR': (0.0, 0.0, -10.0)};
const _sideL = {'upperArmL': (0.0, 0.0, 96.0), 'lowerArmL': (0.0, 0.0, 6.0)};
const _sideR = {'upperArmR': (0.0, 0.0, -96.0), 'lowerArmR': (0.0, 0.0, -6.0)};
const _slantL = {'upperArmL': (0.0, 0.0, 140.0), 'lowerArmL': (0.0, 0.0, 8.0)};
const _slantR = {
  'upperArmR': (0.0, 0.0, -140.0),
  'lowerArmR': (0.0, 0.0, -8.0),
};
const _earL = {'upperArmL': (-10.0, 0.0, 92.0), 'lowerArmL': (0.0, 0.0, 128.0)};
const _earR = {
  'upperArmR': (-10.0, 0.0, -92.0),
  'lowerArmR': (0.0, 0.0, -128.0),
};
// Arms low with the elbows bent forward: the way from a hand by the head
// to a hand on the hip, so the elbow never straightens and flips.
const _passL = {'upperArmL': (-20.0, 0.0, 30.0), 'lowerArmL': (-70.0, 0.0, 10.0)};
const _passR = {
  'upperArmR': (-20.0, 0.0, -30.0),
  'lowerArmR': (-70.0, 0.0, -10.0),
};

/// Hands by the ears, the elbows flapping out and in on the beat.
Pose _ears(double beat) {
  final f = 10 * math.sin(2 * math.pi * beat);
  return {
    'upperArmL': (-10, 0, 92 + f),
    'lowerArmL': (0, 0, 128 - 1.5 * f),
    'upperArmR': (-10, 0, -92 - f),
    'lowerArmR': (0, 0, -128 + 1.5 * f),
  };
}

/// [arms] with the shoulders grooving: the upper arms lift a little on
/// every beat and swing forward and back over two, so a held arm figure
/// is never frozen.
Pose _groove(double beat, Pose arms) {
  final lift = 6 * (0.5 - 0.5 * math.cos(2 * math.pi * beat));
  final swing = 5 * math.sin(math.pi * beat);
  return {
    ...arms,
    for (final (j, k) in const [('upperArmL', 1.0), ('upperArmR', -1.0)])
      if (arms[j] case final a?)
        j: (a.$1 + swing, a.$2, a.$3 + k * lift),
  };
}

/// A finger held up beside the head, drawing a little circle: [turn] is
/// how far round the circle (in turns).
Pose _fingerUp(bool left, double turn) {
  final a = turn * 2 * math.pi, k = left ? 1.0 : -1.0;
  return {
    'upperArm${left ? 'L' : 'R'}': (-8 + 7 * math.sin(a), 0, k * 84),
    'lowerArm${left ? 'L' : 'R'}': (
      12 * math.cos(a),
      0,
      k * (98 + 10 * math.sin(a)),
    ),
  };
}

/// Both fore arms rolled round each other in front of the chest.
Pose _roll(double turn) {
  final a = turn * 2 * math.pi;
  return {
    'upperArmL': (-48 + 14 * math.sin(a), 0, 22),
    'lowerArmL': (-92 + 24 * math.cos(a), 0, -52),
    'upperArmR': (-48 - 14 * math.sin(a), 0, -22),
    'lowerArmR': (-92 - 24 * math.cos(a), 0, 52),
  };
}

/// The arm pose at [beat] of a list of (beat, pose) keys round a loop of
/// [length] beats: held, then eased into the next over its last [ease]
/// beats.
Pose _keyed(
  List<(double, Pose)> keys,
  double beat,
  double length, {
  double ease = 0.5,
}) {
  for (final (i, k) in keys.indexed) {
    final next = keys[(i + 1) % keys.length];
    final end = i + 1 < keys.length ? next.$1 : length + keys.first.$1;
    final b = beat < keys.first.$1 ? beat + length : beat;
    if (b < k.$1 || b >= end) continue;
    final t = ((b - (end - ease)) / ease).clamp(0.0, 1.0);
    return _mix(k.$2, next.$2, t * t * (3 - 2 * t));
  }
  return keys.first.$2;
}

const _armJoints = {'upperArmL', 'lowerArmL', 'upperArmR', 'lowerArmR'};

/// The keys of a measured clip, as poses.
final _clipPoses = <String, List<Pose>>{};
List<Pose> _clip(String id) => _clipPoses[id] ??= () {
  final (poses, plants) = _measured(id);
  final cfg = danceCleanup(id);
  return [
    for (final p in cfg == null ? poses : cleanMeasured(poses, plants, cfg))
      {
        for (final e in p.entries)
          if (e.key != 'lift' && e.key != 'slide') e.key: e.value,
      },
  ];
}();

/// The pose of the measured clip [id] at [phase] (0 to 1 round its loop).
Pose clipPose(String id, double phase) {
  final keys = _clip(id);
  final at = (phase % 1) * keys.length;
  final i = at.floor() % keys.length;
  return _mix(keys[i], keys[(i + 1) % keys.length], at - at.floor());
}

/// Joint by joint, the rotation [t] of the way from [a] to [b].
(double, double, double) turnBetween(
  (double, double, double) a,
  (double, double, double) b,
  double t,
) => _slerp(a, b, t);

/// The [joints] of the measured clip [id] as a figure to lay over another
/// step: read [rate] times as fast, starting [shift] beats in, and
/// mirrored left to right with [mirror]; [spread] degrees lifts the upper
/// arms away from the body.
ArmFigure _part(
  String id, {
  Set<String> joints = _armJoints,
  double shift = 0,
  double rate = 1,
  bool mirror = false,
  double spread = 0,
}) {
  return (beat) {
    final keys = _clip(id);
    final length = danceData[id]!.$2;
    final at = ((beat * rate + shift) % length) / length * keys.length;
    final i = at.floor() % keys.length;
    var pose = _mix(keys[i], keys[(i + 1) % keys.length], at - at.floor());
    if (mirror) pose = mirrorPose(pose);
    if (spread != 0) {
      final (l, r) = (pose['upperArmL']!, pose['upperArmR']!);
      pose = {
        ...pose,
        'upperArmL': (l.$1, l.$2, l.$3 + spread),
        'upperArmR': (r.$1, r.$2, r.$3 - spread),
      };
    }
    return {
      for (final e in pose.entries)
        if (joints.contains(e.key)) e.key: e.value,
    };
  };
}

/// Our own steps: the legs, hips and body of a measured step with an arm
/// figure made by hand on top (a nod to an animated dance the owner likes:
/// only the kind of move, in our own timing).
final danceMixes = <String, (String, ArmFigure)>{
  // A finger circling by the head, the other hand on the hip; then the
  // other side (the arms swap by way of a low pass, elbows bent).
  'nodPoint': (
    'butterflyB',
    (b) => _groove(
      b,
      _keyed(
        [
          (0, {..._fingerUp(false, b), ..._hipL}),
          (1.6, {..._passL, ..._passR}),
          (2, {..._fingerUp(true, b), ..._hipR}),
          (3.6, {..._passL, ..._passR}),
        ],
        b,
        4,
      ),
    ),
  ),
  // Fore arms rolling, then one arm thrown out to the side.
  'nodRoll': (
    'smurf',
    (b) => _groove(
      b,
      _keyed(
        [
          (0, _roll(b)),
          (2, {..._sideR, ..._hipL}),
          (3, {..._sideL, ..._hipR}),
        ],
        b,
        4,
        ease: 0.4,
      ),
    ),
  ),
  // Hands by the ears with the sway, then an arm up at a slant each way.
  'nodSway': (
    'riverSway',
    (b) => _groove(
      b,
      _keyed(
        [
          (0, _ears(b)),
          (4, {..._slantR, ..._lowL}),
          (5, _roll(b * 2)),
          (6, {..._slantL, ..._lowR}),
          (7, _roll(b * 2)),
          // Down and out of the roll, so the hands do not cross on the
          // way back up to the ears.
          (7.5, {..._passL, ..._passR}),
        ],
        b,
        8,
      ),
    ),
  ),
  // Our own combinations: one part of a reference clip (the `ref7` data is
  // reference only, never a step by itself) over a measured step of ours,
  // or the other way round, at our own timing.
  // Hands thrown up over the alley bounce.
  'mixReach': ('alleyBounce', _part('ref7b')),
  // Wide arms, a beat late and mirrored, over the go-go step.
  'mixWings': ('gogoStep', _part('ref7c', shift: 1, mirror: true)),
  // Slanting arms, held a little wider, over the pepper seed.
  'mixSlant': ('pepperSeed', _part('ref7e', spread: 16)),
  // A wide-legged groove under our own arms: hands by the ears, then an
  // arm up at a slant each way.
  'mixGroove': (
    'ref7d',
    (b) => _keyed(
      [
        (0, {..._earL, ..._earR}),
        (2, {..._slantR, ..._sideL}),
        (3, {..._slantL, ..._sideR}),
      ],
      b,
      4,
    ),
  ),
  // Arms overhead for two beats, rolling fore arms for two, over the stomp
  // (each turned into the other over half a beat).
  'mixSky': (
    'fieldStomp',
    (b) {
      final p = b % 4;
      double s(double x) {
        final c = x.clamp(0.0, 1.0);
        return c * c * (3 - 2 * c);
      }

      final roll = p < 0.25
          ? 1 - s((p + 0.25) / 0.5)
          : s((p - 1.75) / 0.5) - s((p - 3.75) / 0.5);
      final sky = _part('ref7i')(b), r = _roll(b);
      return {for (final j in sky.keys) j: _slerp(sky[j]!, r[j]!, roll)};
    },
  ),
};

/// Our own dances: steps played one after another as one loop. Each step
/// is crossfaded into the next over [_chainFade] keys either side of the
/// join (both steps keep playing as loops while one fades into the other),
/// and no foot counts as planted during a fade.
const danceChains = <String, List<String>>{
  'chainAlley': ['alleyCombo', 'alleyBounce', 'alleyBounce'],
  'chainRiver': ['riverKnees', 'riverWave'],
  'chainBlock': ['bartTwo', 'pepperSeed', 'brooklyn', 'alleyBounce'],
  'chainClub': ['clubPoint', 'alleyBounce', 'clubHips', 'riverTwist'],
  'chainClubB': ['clubCheer', 'butterflyB', 'clubLow', 'bartTwo'],
};

const _chainFade = 3;

/// The pose [t] of the way from [a] to [b].
Pose _mix(Pose a, Pose b, double t) => {
  for (final e in a.entries)
    e.key: e.key == 'lift' || e.key == 'slide'
        ? (
            e.value.$1 + (b[e.key]!.$1 - e.value.$1) * t,
            e.value.$2 + (b[e.key]!.$2 - e.value.$2) * t,
            0.0,
          )
        : _slerp(e.value, b[e.key]!, t),
};

(double, double, double) _slerp(
  (double, double, double) a,
  (double, double, double) b,
  double t,
) {
  final p = _quat(a);
  var q = _quat(b);
  var dot = p.$1 * q.$1 + p.$2 * q.$2 + p.$3 * q.$3 + p.$4 * q.$4;
  if (dot < 0) {
    q = (-q.$1, -q.$2, -q.$3, -q.$4);
    dot = -dot;
  }
  var (u, v) = (1 - t, t);
  if (dot < 0.9995) {
    final w = math.acos(dot), k = math.sin(w);
    u = math.sin((1 - t) * w) / k;
    v = math.sin(t * w) / k;
  }
  final m = (
    p.$1 * u + q.$1 * v,
    p.$2 * u + q.$2 * v,
    p.$3 * u + q.$3 * v,
    p.$4 * u + q.$4 * v,
  );
  final n = math.sqrt(m.$1 * m.$1 + m.$2 * m.$2 + m.$3 * m.$3 + m.$4 * m.$4);
  return _euler((m.$1 / n, m.$2 / n, m.$3 / n, m.$4 / n));
}

Move _chain(String id, Map<String, Move> steps) {
  final parts = [for (final p in danceChains[id]!) steps[p]!];
  final poses = <Pose>[];
  final plants = <(bool, bool)>[];
  final starts = <int>[];
  for (final m in parts) {
    starts.add(poses.length);
    poses.addAll([for (final k in m.keys.take(m.keys.length - 1)) k.$2]);
    plants.addAll(dancePlants[m.id]!);
  }
  final n = poses.length;
  for (var s = 0; s < parts.length; s++) {
    final a = parts[(s + parts.length - 1) % parts.length], b = parts[s];
    if (a.id == b.id) continue;
    final na = a.keys.length - 1, nb = b.keys.length - 1;
    for (var j = -_chainFade; j < _chainFade; j++) {
      final w = (j + _chainFade + 0.5) / (2 * _chainFade);
      poses[(starts[s] + j + n) % n] = _mix(
        a.keys[(j + na) % na].$2,
        b.keys[(j + nb) % nb].$2,
        w * w * (3 - 2 * w),
      );
    }
    for (var j = -_chainFade - 1; j <= _chainFade; j++) {
      plants[(starts[s] + j + n) % n] = (false, false);
    }
  }
  final step = danceBeat / 8;
  dancePlants[id] = plants;
  return Move(id, danceLabel(id), n * step, [
    for (final (i, p) in poses.indexed) (i * step, p),
    (n * step, poses.first),
  ]);
}

/// How many beats each hip hop step lasts.
final danceBeats = <String, int>{
  for (final e in danceData.entries)
    e.key: _retimes[e.key]?.beats ?? e.value.$2,
  for (final e in danceMixes.entries) e.key: danceData[e.value.$1]!.$2,
  for (final e in danceChains.entries)
    e.key: [for (final p in e.value) danceData[p]!.$2].reduce((a, b) => a + b),
};

/// [m] with twice the keys (dance_cleanup.dart's doubleKeys), unless it
/// is played as measured, and with [spacing] the turns at the shoulders
/// and hips that keep the arms and legs clear of the body
/// (dance_spacing_data.dart).
Move _finer(Move m, bool spacing) {
  if (danceCleanup(m.id) == null) return m;
  final poses = [for (final k in m.keys.take(m.keys.length - 1)) k.$2];
  var fine = doubleKeys(poses);
  final room = spacing ? danceSpacing[m.id] : null;
  if (room != null) fine = applySpacing(fine, room);
  final p = dancePlants[m.id]!;
  final n = p.length;
  dancePlants[m.id] = [
    for (var i = 0; i < n; i++) ...[
      p[i],
      (p[i].$1 && p[(i + 1) % n].$1, p[i].$2 && p[(i + 1) % n].$2),
    ],
  ];
  final step = m.duration / fine.length;
  return Move(m.id, m.label, m.duration, [
    for (final (i, pose) in fine.indexed) (i * step, pose),
    (m.duration, fine.first),
  ]);
}

/// The hip hop steps; without [spacing] (for the tool that works it out,
/// tool/dance_spacing_test.dart) the arms and legs are not yet kept clear
/// of the body.
List<Move> buildDanceMoves({bool spacing = true}) {
  final steps = {
    for (final id in danceOrder)
      if (danceData.containsKey(id) || danceMixes.containsKey(id))
        id: _decode(id),
  };
  final all = <Move>[
    for (final id in danceOrder)
      if (steps.containsKey(id))
        steps[id]!
      else if (danceChains.containsKey(id))
        _chain(id, steps),
  ];
  return [for (final m in all) _finer(m, spacing)];
}

/// The hip hop steps.
final danceMoves = buildDanceMoves();
