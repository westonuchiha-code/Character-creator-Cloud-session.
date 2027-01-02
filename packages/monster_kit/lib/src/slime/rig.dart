/// The slime's skeleton: the root at the middle of its foot; four rim
/// joints round the foot; the core in its middle with four side joints
/// on its surface and the crown on top; the jaw on the front side; two
/// eye joints (eyes on stalks) on the crown; the inside things' joint on
/// the core; and six tendrils of three joints each on the sides (unused
/// ones rest inside, so every slime has the same skeleton).
///
/// A slime squashes and spreads: its rims, sides, core, crown and inside
/// joints move as well as turn (a clip's `places`). A pose's [SlimePose]
/// numbers are shares of its size, so one move fits every shape.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'spec.dart';
import 'eye.dart';
import 'veins.dart';

/// One moment of a move.
class SlimePose {
  SlimePose({
    Vector3? offset,
    this.yaw = 0,
    this.pitch = 0,
    this.roll = 0,
    this.twist = 0,
    this.nod = 0,
    this.tilt = 0,
    this.squash = 0,
    this.wobble = 0,
    this.wobblePhase = 0,
    this.reach = 0,
    this.jaw = 0,
    this.lookYaw = 0,
    this.lookPitch = 0,
    this.tendrilLift = 0,
    this.tendrilCurl = 0,
    this.tendrilSway = 0,
    this.tendrilWave = 0,
    this.tendrilPhase = 0,
    this.tendrilReach = 0,
    this.swell = 0,
    this.whip = 0,
    this.heap = 0,
    this.lump = 0,
    this.neck = 0,
    this.wave = 0,
  }) : offset = offset ?? Vector3.zero();

  /// The root moved from where it stands at rest.
  final Vector3 offset;

  /// The whole slime turned about up (+ to its left).
  final double yaw;

  /// Its body leant over its planted foot (sheared): forward (+), to its
  /// left (+); twisted to its left (+); its top leant further: forward
  /// (+), to its left (+).
  final double pitch, roll, twist, nod, tilt;

  /// Flattened and spread (+, up to 0.7) or drawn up tall and thin (-,
  /// down to -0.45).
  final double squash;

  /// A jiggle: front and back bulge as the sides pull in, then the other
  /// way ([wobble] a share of its radius, at [wobblePhase]).
  final double wobble, wobblePhase;

  /// Its front pushed forward (a share of its radius).
  final double reach;

  /// The mouth open (0 shut .. 1 wide).
  final double jaw;

  /// Eyes on stalks looking to its left (+) and up (+).
  final double lookYaw, lookPitch;

  /// Tendrils raised (+) or lowered, curled more (+), swung forward (+),
  /// a wave along them of [tendrilWave] radians a joint at
  /// [tendrilPhase], and the front ones reaching forward (+).
  final double tendrilLift,
      tendrilCurl,
      tendrilSway,
      tendrilWave,
      tendrilPhase,
      tendrilReach;

  /// Blown up bigger all over (a share of its size).
  final double swell;

  /// Its first tendril (on its left): drawn back (-1) .. whipped through
  /// straight ahead (1).
  final double whip;

  /// A flat body heaped up in the middle, and its front lifted in a lump
  /// (shares of [SlimeSpec.heapRoom]: nothing on a body with height of
  /// its own).
  final double heap, lump;

  /// Its top drawn up on a neck, its middle pulled in (0 .. 1), and that
  /// top swung over to its left (+), as a share of how high it is.
  final double neck, wave;

  /// The jiggle as it stands now.
  double get jiggle => wobble * math.cos(wobblePhase);

  /// Part way to [o]; [jiggle] more on top, and the tendrils' waves at
  /// [phase].
  SlimePose lerp(SlimePose o, double t, {double jiggle = 0, double? phase}) {
    double f(double a, double b) => a + (b - a) * t;
    return SlimePose(
      offset: offset + (o.offset - offset) * t,
      yaw: f(yaw, o.yaw),
      pitch: f(pitch, o.pitch),
      roll: f(roll, o.roll),
      twist: f(twist, o.twist),
      nod: f(nod, o.nod),
      tilt: f(tilt, o.tilt),
      squash: f(squash, o.squash),
      reach: f(reach, o.reach),
      jaw: f(jaw, o.jaw),
      lookYaw: f(lookYaw, o.lookYaw),
      lookPitch: f(lookPitch, o.lookPitch),
      tendrilLift: f(tendrilLift, o.tendrilLift),
      tendrilCurl: f(tendrilCurl, o.tendrilCurl),
      tendrilSway: f(tendrilSway, o.tendrilSway),
      tendrilWave: f(tendrilWave, o.tendrilWave),
      tendrilPhase: phase ?? f(tendrilPhase, o.tendrilPhase),
      tendrilReach: f(tendrilReach, o.tendrilReach),
      swell: f(swell, o.swell),
      whip: f(whip, o.whip),
      heap: f(heap, o.heap),
      lump: f(lump, o.lump),
      neck: f(neck, o.neck),
      wave: f(wave, o.wave),
      wobble: f(this.jiggle, o.jiggle) + jiggle,
    );
  }

  /// The same with its body swung this much further.
  SlimePose swung({
    double pitch = 0,
    double nod = 0,
    double roll = 0,
    double tilt = 0,
    double squash = 0,
    double twist = 0,
    double jaw = 0,
  }) => SlimePose(
    offset: offset.clone(),
    yaw: yaw,
    pitch: this.pitch + pitch,
    roll: this.roll + roll,
    twist: this.twist + twist,
    nod: this.nod + nod,
    tilt: this.tilt + tilt,
    squash: (this.squash + squash).clamp(-0.45, 0.7),
    wobble: wobble,
    wobblePhase: wobblePhase,
    reach: reach,
    jaw: this.jaw + jaw,
    lookYaw: lookYaw,
    lookPitch: lookPitch,
    tendrilLift: tendrilLift,
    tendrilCurl: tendrilCurl,
    tendrilSway: tendrilSway,
    tendrilWave: tendrilWave,
    tendrilPhase: tendrilPhase,
    tendrilReach: tendrilReach,
    swell: swell,
    whip: whip,
    heap: heap,
    lump: lump,
    neck: neck,
    wave: wave,
  );
}

double _smooth(double x) {
  final t = x.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

Quaternion _axis(Vector3 a, double angle) =>
    Quaternion.axisAngle(a.normalized(), angle);

final _x = Vector3(1, 0, 0), _y = Vector3(0, 1, 0), _z = Vector3(0, 0, 1);

/// The slime's skeleton and how it poses.
class SlimeRig {
  SlimeRig(this.spec) {
    _setUp();
  }
  final SlimeSpec spec;

  /// Joint names, parents first.
  final joints = <String>[];
  final parent = <String, String?>{};

  /// Where each joint is at rest (world).
  final bind = <String, Vector3>{};

  /// How those ride (told as they are built).
  final eyeSeats = <EyeSeat>[];

  static const eyeJoints = ['eyeL', 'eyeR'];
  static List<String> tendrilJoints(int i) => [
    'tendril${i + 1}a',
    'tendril${i + 1}b',
    'tendril${i + 1}c',
  ];

  void _add(String name, String? up, Vector3 at) {
    joints.add(name);
    parent[name] = up;
    bind[name] = at;
  }

  /// Where an eye on a stalk sits (its left; the right mirrors it).
  Vector3 get stalkBase {
    final s = spec;
    final top = s.point(0.93, math.pi / 2 * 0.55);
    return Vector3(top.x * 0.7, top.y, top.z);
  }

  void _setUp() {
    final s = spec;
    _add('body', null, Vector3.zero());
    for (var i = 0; i < 4; i++) {
      _add(SlimeSpec.rimNames[i], 'body', s.rimJoint(i));
    }
    _add('core', 'body', s.coreJoint);
    for (var i = 0; i < 4; i++) {
      _add(SlimeSpec.sideNames[i], 'core', s.sideJoint(i));
    }
    _add('crown', 'core', s.crownJoint);
    _add('jaw', 'sideF', s.mouthAt.clone());
    final st = stalkBase;
    _add('eyeL', 'crown', st);
    _add('eyeR', 'crown', Vector3(-st.x, st.y, st.z));
    _add('inside', 'core', s.insideAt);
    // (What it has swallowed, each by itself, and the bubbles rising.)
    for (final (i, t) in s.relics.indexed) {
      _add(SlimeSpec.relicJoints[i], 'body', t.at);
    }
    if (s.relics.isNotEmpty) {
      for (final (i, j) in SlimeSpec.fizzJoints.indexed) {
        _add(j, 'body', s.fizz(i).$1);
      }
    }
    for (var i = 0; i < 6; i++) {
      final t = s.tendrilList[i];
      final names = tendrilJoints(i);
      for (var k = 0; k < 3; k++) {
        _add(names[k], k == 0 ? t.parent : names[k - 1], t.points[k]);
      }
    }
    // (Flesh's eyes ride on its skin, each on its own.)
    if (s.isFlesh) {
      for (final (i, j) in ballJoints(s.eyes.length).indexed) {
        _add(j, 'body', s.eyes[i].at);
      }
    }
    // (Where its veins swell.)
    for (final (i, j) in beatJoints(s).indexed) {
      final (t, a) = s.beats[i];
      _add(j, 'body', s.point(t, a));
    }
  }

  /// How far each joint moves from its rest place against its parent in
  /// [p] (only the ones that move).
  Map<String, Vector3> moves(SlimePose p) {
    final s = spec;
    final sq = p.squash.clamp(-0.45, 0.7);
    final out = <String, Vector3>{};
    // (Flattened, it keeps about the same bulk: as tall x (1 - sq), its
    // middle widens by about half as much, its foot a little less.)
    final wide = sq >= 0 ? sq * 0.55 : sq * 0.4;
    final h = s.height;
    // (It leans by shearing, its foot planted: the core and the crown
    // carried over, not turned into the ground.)
    final squat = 1 - sq;
    out['core'] =
        Vector3(0, -SlimeSpec.coreT * h * sq, 0) +
        Vector3(p.roll, 0, p.pitch) * (SlimeSpec.coreT * h * squat * 0.9);
    out['crown'] =
        Vector3(0, -(SlimeSpec.crownT - SlimeSpec.coreT) * h * sq, 0) +
        Vector3(p.roll + p.tilt * 0.6, 0, p.pitch + p.nod * 0.6) *
            ((SlimeSpec.crownT - SlimeSpec.coreT) * h * squat * 1.1);
    out['core']!.y += SlimeSpec.coreT * h * p.swell;
    out['crown']!.y += (SlimeSpec.crownT - SlimeSpec.coreT) * h * p.swell;
    final room = s.heapRoom;
    if (room > 0) {
      out['core']!.y += room * p.heap * 0.35;
      out['crown']!.y += room * (p.heap * 0.65 + p.lump * 0.45);
    }
    final rise = p.neck * (0.5 * h + 1.2 * room);
    final aside = p.wave * (0.55 * h + 0.9 * room);
    out['crown']!
      ..x += aside
      ..y += rise;
    // (What floats inside sinks as it flattens, but never through its
    // foot.)
    final insideY = math.max(
      SlimeSpec.insideT * h * (1 - sq),
      SlimeSpec.insideT * h - s.insideDepth,
    );
    out['inside'] = Vector3(
      0,
      insideY -
          (SlimeSpec.coreT * h * (1 - sq)) -
          (SlimeSpec.insideT - SlimeSpec.coreT) * h,
      0,
    );

    final j = p.jaw.clamp(0.0, 1.2);
    // (The jaw rides the front side joint, which sinks as far as the
    // core; the mouth lower on the body sinks less.)
    out['jaw'] =
        (s.mawLies
            // (One that lies open stays in over its foot.)
            ? Vector3(0, 0, j * s.jawDrop * 0.6)
            : Vector3(0, -j * s.jawDrop, j * s.jawDrop * 0.15) * squat) +
        Vector3(0, (SlimeSpec.coreT - s.jawT) * h * sq, 0);
    // (Its upper lip opens it, rising with its top like a lid.)
    if (s.mawLies) out['crown']!.y += j * 2 * s.jawDrop * squat;
    if (room > 0) {
      // (A flat body's mouth is up on its top, so the skin round it goes
      // partly with the crown: the jaw goes with the skin.)
      final k = s.weightsAt(s.jawT, 0)['crown'] ?? 0.0;
      final up =
          (SlimeSpec.crownT - SlimeSpec.coreT) * h * p.swell +
          room * (p.heap * 0.65 + p.lump * 0.45);
      final front = (s.sideJoint(0) - s.centre(SlimeSpec.coreT))..y = 0;
      final push = p.swell + p.reach * p.lump.clamp(0.0, 1.0);
      out['jaw']!
        ..y += k * (up - room * p.lump)
        ..z -= k * front.length * push;
    }
    if (rise != 0 || aside != 0) {
      // (The jaw goes with the skin round it, partly the crown's.)
      final k = s.weightsAt(s.jawT, 0)['crown'] ?? 0.0;
      out['jaw']!
        ..x += k * aside
        ..y += k * rise;
    }
    if (s.mawLies) {
      // (Its gums are all but on the ground there: they never go into it.)
      final gum = s.point(s.jawT, 0).y - 0.14 * s.mawSize;
      final at = bind['jaw']!.y + out['core']!.y + out['jaw']!.y;
      final low = at + (gum - bind['jaw']!.y) * sizes(p)['jaw']!.y;
      out['jaw']!.y += math.max(0, 0.03 * h - low);
    }
    for (var i = 0; i < 4; i++) {
      final a = SlimeSpec.sideAngles[i];
      final dir = Vector3(math.sin(a), 0, math.cos(a));
      final rimR = (s.rimJoint(i) - s.centre(0))..y = 0;
      final sideR = (s.sideJoint(i) - s.centre(SlimeSpec.coreT))..y = 0;
      // (The jiggle: front and back one way, the sides the other.)
      final jig = p.wobble * math.cos(p.wobblePhase) * (i.isEven ? 1 : -1);
      final push = i == 0 ? p.reach : (i == 2 ? -p.reach * 0.3 : 0.0);
      out[SlimeSpec.rimNames[i]] =
          dir * (rimR.length * (wide * 0.7 + jig * 0.4 + p.swell * 0.5));
      out[SlimeSpec.sideNames[i]] =
          dir * (sideR.length * (wide + jig + push + p.swell - p.neck * 0.3));
      if (i == 0) out['sideF']!.y += room * p.lump;
    }
    if (s.mawLies) {
      // (However far its front is thrown, its two lips stay together, and its
      // lower one comes in to the upper as it is pressed flat: a bite.)
      final up = s.mawAt(0, s.mawHalf.$2).$1;
      final k = s.weightsAt(up, 0)['crown'] ?? 0.0;
      final apart = s.point(s.jawT, 0).z - s.point(up, 0).z;
      final shut = (sq / 0.35).clamp(0.0, 1.0) * (1 - j).clamp(0.0, 1.0);
      out['jaw']!.z +=
          k * (out['crown']!.z - out['sideF']!.z) - 0.5 * apart * shut;
    }
    return out;
  }

  /// How much of the way round to the front a lash leaves to the body's
  /// own twist.
  static const whipLead = 0.6;

  /// The way its first tendril grows, about up from straight ahead.
  double get lashAngle {
    final o = spec.tendrilList[0].out;
    return math.atan2(o.x, o.z);
  }

  /// How far joint [k] of a tendril turns for a whip of [w]: about up,
  /// and down (+) about the way across it. Drawn back it cocks up and
  /// away; whipped through it lies out straight and level, ahead.
  static (double, double) _whip(SlimeTendril t, int k, double w) {
    Vector3 way(int i) => (t.points[i + 1] - t.points[i]).normalized();
    double rise(int i) => math.asin(way(i).y.clamp(-1.0, 1.0));
    final a = math.atan2(t.out.x, t.out.z);
    if (k == 0) {
      return w < 0
          ? (0.7 * -w, -0.35 * -w)
          : (-a * (1 - whipLead) * w, (rise(0) - 0.12) * w);
    }
    // (Its own curl laid out straight.)
    final curl = math.acos(way(k - 1).dot(way(k)).clamp(-1.0, 1.0));
    return (0, curl * (w > 0 ? w : 0.6 * w));
  }

  /// How each joint of tendril [i] turns in [p].
  List<Quaternion> tendrilTurns(SlimePose p, int i) {
    final t = spec.tendrilList[i];
    final o = t.out;
    // (Its lift turns it about the way across it; its sway about up.)
    final across = _y.cross(o).normalized();
    final front = o.z > 0.2 ? 1.0 : 0.0;
    final side = o.x >= 0 ? 1.0 : -1.0;
    final out = <Quaternion>[];
    for (var k = 0; k < 3; k++) {
      final wave = p.tendrilWave * math.sin(p.tendrilPhase - k * 1.1 - i);
      final lift = k == 0
          ? -p.tendrilLift - p.tendrilReach * front * 0.6
          : -p.tendrilCurl * 0.5 - wave;
      final sway = k == 0
          ? -p.tendrilSway * side - p.tendrilReach * front * side * 0.5
          : 0.0;
      final (turn, dip) = i == 0 && p.whip != 0
          ? _whip(t, k, p.whip)
          : (0.0, 0.0);
      out.add(_axis(_y, sway + turn) * _axis(across, lift + dip));
    }
    return out;
  }

  /// Every joint's turn against its parent, and every place a joint
  /// moved to (against its parent; the root's in the world), for [p]:
  /// what a scene's nodes (or a clip's keys) take.
  (Map<String, Vector3>, Map<String, Quaternion>) local(SlimePose p) {
    final out = <String, Quaternion>{};
    out['body'] = _axis(_y, p.yaw);
    out['core'] = _axis(_y, p.twist);
    // (A wide, low top tips less: its edge would swing into the ground.)
    final tip = math.min(1.0, spec.height / (spec.radius * 1.2));
    out['crown'] =
        _axis(_x, (p.nod + p.pitch * 0.4) * tip) *
        _axis(_z, -(p.tilt + p.roll * 0.4 + p.wave * 0.8) * tip);
    out['jaw'] = _axis(_x, spec.mawLies ? 0 : -p.jaw.clamp(0.0, 1.2) * 0.2);
    for (final e in eyeJoints) {
      out[e] = _axis(_y, p.lookYaw) * _axis(_x, -p.lookPitch);
    }
    for (var i = 0; i < 6; i++) {
      for (final (k, q) in tendrilTurns(p, i).indexed) {
        out[tendrilJoints(i)[k]] = q;
      }
    }
    final places = <String, Vector3>{};
    for (final e in moves(p).entries) {
      final up = parent[e.key]!;
      places[e.key] = bind[e.key]! - bind[up]! + e.value;
    }
    places['body'] = bind['body']! + p.offset;
    if (spec.jawed) _hangJaw(p, places, out);
    return (places, out);
  }

  /// A painted mouth's jaw: where the skin is that it is on, however that
  /// leans, twists and is thrown, and dropped from there as far as it opens;
  /// but its lower lip stays on the body, over its foot.
  void _hangJaw(
    SlimePose p,
    Map<String, Vector3> places,
    Map<String, Quaternion> turns,
  ) {
    final s = spec;
    Matrix4 at(String j) => Matrix4.compose(
      places[j] ?? bind[j]! - bind[parent[j]!]!,
      turns[j] ?? Quaternion.identity(),
      Vector3.all(1),
    );
    final core = at('core');
    Vector3 goes(double t, double a, Vector3 rest) {
      final sum = Vector3.zero();
      s.weightsAt(t, a).forEach((j, w) {
        final m = parent[j] == 'body' ? at(j) : core * at(j) as Matrix4;
        sum.add(m.transformed3(rest - bind[j]!) * w);
      });
      return sum;
    }

    final skin = goes(s.jawT, 0, s.mouthAt);
    // Which way the skin lies there, at rest and now: it drops along that, and
    // lies as it does.
    final half = s.mouthWidth * s.mouthHalfShare / s.height;
    final a = math.min(1.0, s.jawT + half), b = math.max(0.0, s.jawT - half);
    final side = s.mouthWidth / 2 / math.max(s.radiusAt(s.jawT, 0), 1e-6);
    final pa = s.point(a, 0), pb = s.point(b, 0);
    final pl = s.point(s.jawT, side), pr = s.point(s.jawT, -side);
    final down = goes(b, 0, pb) - goes(a, 0, pa);
    final turn =
        skinFrame(down, goes(s.jawT, side, pl) - goes(s.jawT, -side, pr)) *
                (skinFrame(pb - pa, pl - pr)..transpose())
            as Matrix4;
    final j = p.jaw.clamp(0.0, 1.2);
    final squat = 1 - p.squash.clamp(-0.45, 0.7);
    skin.add(down.normalized() * (j * s.jawDrop * squat));
    final lip = s.mouthWidth * (s.mouthHalfShare + 0.05);
    skin.y = math.max(skin.y, 0.05 * s.height * squat + lip);
    final up = Matrix4.inverted(core * at('sideF') as Matrix4);
    places['jaw'] = up.transformed3(skin);
    turns['jaw'] = Quaternion.fromRotation(
      (up * turn as Matrix4).getRotation(),
    );
  }

  /// Where the jelly at [p] (body space, at rest) is with its joints at
  /// [world]: inside it as on its skin.
  Vector3 jellyAt(Map<String, Matrix4> world, Vector3 p) {
    final s = spec;
    final t = (p.y / s.height).clamp(0.0, 1.0);
    final c = s.centre(t);
    final a = math.atan2(p.x - c.x, p.z - c.z);
    final far = math.sqrt(
      (p.x - c.x) * (p.x - c.x) + (p.z - c.z) * (p.z - c.z),
    );
    final out = (far / math.max(1e-6, s.radiusAt(t, a))).clamp(0.0, 1.0);
    final sum = Vector3.zero();
    void add(String j, double w) {
      if (w > 1e-6) sum.add(world[j]!.transformed3(p - bind[j]!) * w);
    }

    s.weightsAt(t, a).forEach((j, w) => add(j, w * out));
    final low = t <= SlimeSpec.coreT;
    final k = low
        ? t / SlimeSpec.coreT
        : _smooth((t - SlimeSpec.coreT) / (1 - SlimeSpec.coreT));
    add(low ? 'body' : 'core', (1 - k) * (1 - out));
    add(low ? 'core' : 'crown', k * (1 - out));
    return sum;
  }

  /// Where something at [p] (at rest) floats with the joints at [world], [half]
  /// of its height kept in the jelly above it and below; and how much height
  /// there is for it there. [over]: the skin over it and under it, wherever it
  /// reaches ([columns]).
  (Vector3, double) floats(
    Map<String, Matrix4> world,
    Vector3 p,
    double half,
    List<(Vector3, Vector3)> over,
  ) {
    final at = jellyAt(world, p);
    var lid = double.infinity, floor = -double.infinity;
    for (final (up, down) in over) {
      lid = math.min(lid, jellyAt(world, up).y);
      floor = math.max(floor, jellyAt(world, down).y);
    }
    final m = 0.02 * (lid - floor);
    final lo = floor + half + m, hi = lid - half - m;
    at.y = lo > hi ? (lid + floor) / 2 : at.y.clamp(lo, hi);
    return (at, lid - floor);
  }

  /// The skin straight over and under each of [at], at rest.
  List<(Vector3, Vector3)> columns(Iterable<Vector3> at) => [
    for (final p in at)
      (Vector3(p.x, spec.topOver(p), p.z), Vector3(p.x, 0, p.z)),
  ];

  /// Those over what it has swallowed: its middle, and as far as it reaches.
  late final List<List<(Vector3, Vector3)>> relicColumns = [
    for (final t in spec.relics)
      columns([
        t.at,
        for (var i = 0; i < 6; i++)
          () {
            final a = i * math.pi / 3;
            final way = Vector3(math.sin(a), 0, math.cos(a));
            return spec
                .thingHull(t)
                .reduce((x, y) => x.dot(way) >= y.dot(way) ? x : y);
          }(),
      ]),
  ];

  /// The joints [p] makes smaller, and to what: a maw's jaw, pressed flat with
  /// the jelly round it, so its lip and chin never go into the ground.
  Map<String, Vector3> sizes(SlimePose p) => spec.maw
      ? {'jaw': Vector3(1, 1 - p.squash.clamp(0.0, 0.7), 1)}
      : const {};

  /// Every joint's world matrix in [p].
  Map<String, Matrix4> world(SlimePose p) {
    final (places, turns) = local(p);
    final size = sizes(p);
    final out = <String, Matrix4>{};
    for (final j in joints) {
      final up = parent[j];
      final pos = places[j] ?? (up == null ? bind[j]! : bind[j]! - bind[up]!);
      final m = Matrix4.compose(
        pos,
        turns[j] ?? Quaternion.identity(),
        size[j] ?? Vector3.all(1),
      );
      out[j] = up == null ? m : out[up]! * m;
    }
    return out;
  }
}
