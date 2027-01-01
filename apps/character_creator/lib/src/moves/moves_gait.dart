// Copied unchanged from apps/puppet_stage/lib/src/moves_gait.dart (Character Creator's
// minimal move player; keep in step with Puppet Stage).
// Walk and run, worked out from where the feet go. Posing a walk by leg
// angles leaves the standing foot sliding and floating: here each foot's
// path comes first (on the floor it goes straight back at the speed the
// stage moves the figure, rolling from the heel to the ball; in the air it
// swings forward), the pelvis rides at the height the legs can reach,
// turning with the leading leg, and the leg angles follow from those (two
// bone IK). The chest turns against the pelvis, the arms swing against the
// legs with the fore arms a moment behind, and the head stays on its line.
//
// The lengths are those of the base figure (the angles suit any figure of
// about its build; 'lift' scales with size as in every move).
import 'dart:math' as math;

import 'moves.dart';
import 'turns.dart';

const _thigh = 0.365, _shin = 0.355;

/// The hip joints: height standing, and how far out from the middle.
const _hipY = 0.825, _hipX = 0.076;

/// The ankle above the floor standing; the tip of the shoe (what the foot
/// rolls over as the heel comes up) ahead of the ankle and above the floor.
const _ankleY = 0.105, _ballZ = 0.21, _ballY = 0.0;

/// Metres of 'lift' per metre (the base figure's size).
const _size = 0.865 / 0.95;

const _deg = 180 / math.pi;

class Gait {
  const Gait({
    required this.speed,
    required this.onFloor,
    required this.reach,
    required this.heelOff,
    required this.strike,
    required this.clearance,
    required this.high,
    required this.dip,
    required this.dipAt,
    required this.turn,
    required this.lean,
    required this.armSwing,
    required this.elbow,
    required this.elbowSwing,
    required this.armOut,
    required this.kick,
    required this.pullBack,
    this.hop,
  });

  /// Metres the floor goes by in one cycle (two steps).
  final double speed;

  /// The part of the cycle a foot is on the floor.
  final double onFloor;

  /// How far ahead of the hips the ankle lands, metres.
  final double reach;

  /// Foot pitch in degrees (toes down) as it leaves the floor, and as the
  /// heel lands (toes up: negative).
  final double heelOff, strike;

  /// How high the ankle swings, metres.
  final double clearance;

  /// The hip joints' height at its highest, how far it dips, and where in
  /// the step it is lowest (0 = as the heel lands, 0.5 = mid step).
  final double high, dip, dipAt;

  /// Degrees the pelvis turns with the leading leg.
  final double turn;

  /// Degrees the body leans forward.
  final double lean;

  /// Degrees the upper arms swing; the elbow's bend and how much it opens
  /// and closes; how far the arms are held out.
  final double armSwing, elbow, elbowSwing, armOut;

  /// How much the heel kicks up behind in the swing (0 walk, 1 run).
  final double kick;

  /// How much of the floor's speed the foot has picked up as it lands.
  final double pullBack;

  /// A hop on the standing foot (a skip): the parts of the cycle after it
  /// landed that it leaves the floor and comes down again, and how high
  /// (metres).
  final ({double off, double on, double up})? hop;

  /// How far off the floor the hop is, [q] of a cycle after the landing.
  double hopAt(double q) {
    final h = hop;
    if (h == null || q <= h.off || q >= h.on) return 0;
    final u = (q - h.off) / (h.on - h.off);
    return h.up * 4 * u * (1 - u);
  }
}

const walkGait = Gait(
  speed: 1.3,
  onFloor: 0.56,
  reach: 0.27,
  heelOff: 34,
  strike: -14,
  clearance: 0.055,
  high: 0.815,
  dip: 0.035,
  dipAt: 0.08,
  turn: 5,
  lean: 2,
  armSwing: 20,
  elbow: 16,
  elbowSwing: 9,
  armOut: 6,
  kick: 0.15,
  pullBack: 0.5,
);

const runGait = Gait(
  speed: 3.6 * 0.62,
  onFloor: 0.3,
  reach: 0.2,
  heelOff: 44,
  strike: -4,
  clearance: 0.12,
  high: 0.8,
  dip: 0.055,
  dipAt: 0.5,
  turn: 8,
  lean: 11,
  armSwing: 36,
  elbow: 82,
  elbowSwing: 14,
  armOut: 8,
  kick: 1,
  pullBack: 0.85,
);

double _ease(double u) => u * u * (3 - 2 * u);

/// The ankle of the foot that lands at phase 0: (z ahead of the hips, y
/// above the floor, foot pitch in degrees with toes down positive).
(double, double, double) _foot(Gait g, double p) {
  final d = g.onFloor;
  (double, double) ankleOverBall(double pitch) {
    final a = pitch / _deg, c = math.cos(a), s = math.sin(a);
    const y = _ankleY - _ballY;
    return (y * s - _ballZ * c, _ballY + y * c + _ballZ * s);
  }

  // Where the ball of the foot is while it stands.
  // (Carried along with the body while it hops, and put down a little
  // further on.)
  double ball(double q) {
    final h = g.hop;
    if (h == null || q <= h.off) return g.reach + _ballZ - g.speed * q;
    final long = h.on - h.off;
    if (q >= h.on) return g.reach + _ballZ - g.speed * (q - long * 1.35);
    final u = (q - h.off) / long, u2 = u * u, u3 = u2 * u;
    final from = g.reach + _ballZ - g.speed * h.off;
    final back = -g.speed * long;
    return from +
        (u3 - 2 * u2 + u) * back +
        (-2 * u3 + 3 * u2) * (-back * 0.35) +
        (u3 - u2) * back;
  }

  // The heel comes off the floor over the last part of the stance.
  double pitchOnFloor(double q) {
    final u = q / d;
    if (u < 0.14) return g.strike * (1 - _ease(u / 0.14));
    if (g.hop case final h?) {
      // (the toes hang as it hops)
      if (q > h.off && q < h.on) return 26 * g.hopAt(q) / h.up;
    }
    if (u < 0.58) return 0;
    final v = (u - 0.58) / 0.42;
    return g.heelOff * v * v;
  }

  if (p < d) {
    final pitch = pitchOnFloor(p), up = g.hopAt(p);
    if (pitch <= 0) {
      // Flat, or rolling down from the heel (which is 5 cm behind the
      // ankle: the ankle rides a little higher).
      return (
        ball(p) - _ballZ,
        _ankleY + 0.05 * math.sin(-pitch / _deg),
        pitch,
      );
    }
    final (z, y) = ankleOverBall(pitch);
    return (ball(p) + z, y + up, pitch);
  }
  // In the air: from where it left the floor to where it lands.
  final (z0, y0) = ankleOverBall(g.heelOff);
  final from = (ball(d) + z0, y0);
  final to = (g.reach, _ankleY + 0.05 * math.sin(-g.strike / _deg));
  final u = (p - d) / (1 - d);
  // It leaves the floor going back with it, swings through, and is drawn
  // back again before it lands, so it meets the floor at the floor's speed
  // (a foot still swinging forward as it lands skids).
  final span = to.$1 - from.$1;
  final off = -g.speed * (1 - d) * 0.45, on = -g.speed * (1 - d) * g.pullBack;
  final u2 = u * u, u3 = u2 * u;
  final along =
      ((u3 - 2 * u2 + u) * off + (-2 * u3 + 3 * u2) * span + (u3 - u2) * on) /
      span;
  final up =
      g.clearance * math.pow(math.sin(math.pi * u), 1.3) +
      g.kick *
          0.2 *
          math.pow(math.sin(math.pi * math.pow(u, 0.6)), 2) *
          (1 - u);
  final pitch =
      g.heelOff + (g.strike - g.heelOff) * _ease(math.pow(u, 0.7).toDouble());
  return (
    from.$1 + (to.$1 - from.$1) * along,
    from.$2 + (to.$2 - from.$2) * u + up,
    pitch,
  );
}

/// Upper and lower leg bend in degrees for an ankle [dz] ahead of and [dy]
/// below its hip joint.
(double, double) _leg(double dz, double dy) {
  const reach = _thigh + _shin - 0.002;
  final d = math.min(math.sqrt(dz * dz + dy * dy), reach);
  final knee = math.acos(
    ((_thigh * _thigh + _shin * _shin - d * d) / (2 * _thigh * _shin)).clamp(
      -1.0,
      1.0,
    ),
  );
  final toAnkle = math.atan2(dz, dy);
  final inside = math.acos(
    ((_thigh * _thigh + d * d - _shin * _shin) / (2 * _thigh * d)).clamp(
      -1.0,
      1.0,
    ),
  );
  return (-(toAnkle + inside) * _deg, 180 - knee * _deg);
}

/// The move [id] ([duration] seconds a cycle) walked or run as [g].
Move gaitMove(String id, String label, double duration, Gait g) {
  const n = 48;
  const tau = 2 * math.pi;
  // The pelvis: its turn, and the height both legs can reach.
  double turnAt(double p) => -g.turn * math.cos(tau * p);
  final feet = [
    for (var i = 0; i < n; i++) (_foot(g, i / n), _foot(g, (i / n + 0.5) % 1)),
  ];
  var height = <double>[];
  for (var i = 0; i < n; i++) {
    final p = i / n;
    var h =
        g.high -
        g.dip * (0.5 + 0.5 * math.cos(2 * tau * (p - g.dipAt * 0.5))) +
        g.hopAt(p) +
        g.hopAt((p + 0.5) % 1);
    final back = _hipX * math.sin(turnAt(p) / _deg);
    for (final (f, side, q) in [
      (feet[i].$1, -1.0, p),
      (feet[i].$2, 1.0, (p + 0.5) % 1),
    ]) {
      // A foot in the air does not hold the pelvis down.
      if (q > g.onFloor + 0.04 && q < 0.97) continue;
      final dz = f.$1 - side * back;
      const reach = _thigh + _shin - 0.004;
      if (dz.abs() < reach) {
        h = math.min(h, f.$2 + math.sqrt(reach * reach - dz * dz));
      }
    }
    height.add(h);
  }
  // Round off the corners where a leg ran out of reach.
  for (var pass = 0; pass < 3; pass++) {
    height = [
      for (var i = 0; i < n; i++)
        math.min(
          height[i],
          (height[(i + n - 1) % n] + 2 * height[i] + height[(i + 1) % n]) / 4,
        ),
    ];
  }
  final keys = <(double, Pose)>[];
  for (var i = 0; i <= n; i++) {
    final k = i % n, p = k / n;
    final turn = turnAt(p);
    final back = _hipX * math.sin(turn / _deg);
    final (l, r) = feet[k];
    final (ul, ll) = _leg(l.$1 + back, height[k] - l.$2);
    final (ur, lr) = _leg(r.$1 - back, height[k] - r.$2);
    // Arms against the legs (the left arm is back as the left foot lands),
    // the fore arms a moment behind, bending more as they come forward.
    double arm(double q) => g.armSwing * math.cos(tau * q);
    double fore(double q) =>
        -(g.elbow + g.elbowSwing * math.cos(tau * (q - 0.07)));
    final step = math.cos(2 * tau * (p - 0.06));
    keys.add((
      i == n ? duration : duration * p,
      {
        'lift': ((height[k] - _hipY) / _size, 0, 0),
        'hips': (0, turn, 0),
        'spine': (g.lean * 0.6, -turn * 1.5, 0),
        'chest': (g.lean * 0.4 + 0.8 * step, -turn * 0.7, 0),
        'neck': (-g.lean * 0.3 - 0.5 * step, turn * 0.7, 0),
        'head': (-g.lean * 0.3, turn * 0.5, 0),
        'upperLegL': (ul, -turn, 0),
        'lowerLegL': (ll, 0, 0),
        'footL': (l.$3 - ul - ll, 0, 0),
        'upperLegR': (ur, -turn, 0),
        'lowerLegR': (lr, 0, 0),
        'footR': (r.$3 - ur - lr, 0, 0),
        'upperArmL': (arm(p - 0.02), 0, g.armOut),
        'upperArmR': (arm(p + 0.48), 0, -g.armOut),
        'lowerArmL': (fore(p + 0.5), 0, 0),
        'lowerArmR': (fore(p), 0, 0),
      },
    ));
  }
  return Move(id, label, duration, keys, grounded: true, floorSlack: 0.012);
}

/// Leg and foot angles that keep both feet standing where they are while
/// the hips are [lift] up and slid [x] to the side and [z] forward (in the
/// units of a pose's 'lift' and 'slide'). Hips above the legs' reach bring
/// the heels up. [level]: the move levels its feet itself.
Pose plantedLegs(double lift, double x, double z, {bool level = false}) {
  const reach = _thigh + _shin - 0.004;
  final dx = x * _size, dz = -z * _size;
  var down = math.sqrt(math.pow(_hipY + lift * _size - _ankleY, 2) + dx * dx);
  final most = math.sqrt(reach * reach - dz * dz);
  var heel = 0.0;
  if (down > most) {
    heel = math.asin(((down - most) / _ballZ).clamp(0.0, 0.9));
    down = most;
  }
  final (upper, lower) = _leg(dz, down);
  final side = math.atan2(dx, _hipY + lift * _size - _ankleY) * _deg;
  final foot = heel * _deg - (level ? 0 : upper + lower);
  return {
    for (final s in ['L', 'R']) ...{
      'upperLeg$s': (upper, 0, -side),
      'lowerLeg$s': (lower, 0, 0),
      'foot$s': (foot, 0, side),
    },
  };
}

/// How a gait goes along a curve ([gaitAlong]), by its phase (1 = a cycle
/// of two steps; the left foot lands at whole numbers): [seconds] into the
/// clip, [along] metres on, [heading] degrees (+ to the left).
class GaitPath {
  const GaitPath({
    required this.from,
    required this.to,
    required this.seconds,
    required this.along,
    required this.heading,
    this.leanIn = _none,
    this.look = _none,
    this.onSpot = false,
  });

  /// The phases it starts and ends at.
  final double from, to;
  final double Function(double phase) seconds, along, heading;

  /// Degrees the body leans into the curve (+ to the left), and how far
  /// the head looks round ahead of it.
  final double Function(double phase) leanIn, look;

  /// A loop that stays where it is (the game moves and turns the root),
  /// not a clip that goes there itself.
  final bool onSpot;

  static double _none(double p) => 0;
}

/// How far a planted foot is left behind the turning pelvis before it
/// swivels on its ball after it: toes out, toes in (degrees).
const _swivelOut = 38.0, _swivelIn = 22.0;

/// [g] walked or run along [path]: the straight gait's own feet (where
/// and when each lands, how it rolls and swings), laid along the curve. A
/// foot on the floor keeps its spot and its heading there, the outer one
/// takes the longer steps, the pelvis turns over them and the body leans
/// in. On a straight path at the gait's own speed it is [gaitMove]'s.
Move gaitAlong(String id, String label, Gait g, GaitPath path) {
  const perCycle = 48;
  const tau = 2 * math.pi;
  final n = ((path.to - path.from) * perCycle).round();
  double phase(int i) => path.from + i / perCycle;

  // The curve on the floor, by the metres along it. (Steps reach a little
  // past both ends.)
  const fine = 400.0, past = 1.25;
  final first = path.from - past;
  final count = ((path.to - path.from + 2 * past) * fine).round() + 1;
  final s = [for (var i = 0; i < count; i++) path.along(first + i / fine)];
  final yaws = [for (var i = 0; i < count; i++) path.heading(first + i / fine)];
  final xs = List.filled(count, 0.0), zs = List.filled(count, 0.0);
  for (var i = 1; i < count; i++) {
    final a = (yaws[i - 1] + yaws[i]) / 2 / _deg, d = s[i] - s[i - 1];
    xs[i] = xs[i - 1] + d * math.sin(a);
    zs[i] = zs[i - 1] + d * math.cos(a);
  }
  ({double x, double z, double yaw}) spot(double at, [double left = 0]) {
    var lo = 0, hi = count - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      s[mid] <= at ? lo = mid : hi = mid;
    }
    final u = (at - s[lo]) / (s[hi] - s[lo]);
    double mix(List<double> v) => v[lo] + (v[hi] - v[lo]) * u;
    final yaw = mix(yaws), a = yaw / _deg;
    return (
      x: mix(xs) + left * math.cos(a),
      z: mix(zs) - left * math.sin(a),
      yaw: yaw,
    );
  }

  // Where the ball of the foot landing at phase [land] stands: under the
  // hips as they come over it.
  final under = (g.reach + _ballZ) / g.speed;
  // (One already down as the clip starts: where the straight gait set it.)
  double stands(double land) => land <= path.from + 1e-9
      ? path.along(land) + g.reach + _ballZ
      : path.along(land + under);
  // The ankle from the ball, along the foot.
  double fromBall(double pitch) {
    if (pitch <= 0) return -_ballZ;
    final a = pitch / _deg;
    return (_ankleY - _ballY) * math.sin(a) - _ballZ * math.cos(a);
  }

  // The ball's spot on the floor from phase [land] on, and its heading.
  // (One down as the clip starts is straight ahead, off the curve.)
  ({double x, double z, double yaw}) set(double land, double side) {
    if (path.onSpot || land > path.from + 1e-9) {
      return spot(stands(land), side * _hipX);
    }
    final o = spot(path.along(path.from)), a = o.yaw / _deg;
    final on = stands(land) - path.along(path.from), out = side * _hipX;
    return (
      x: o.x + on * math.sin(a) + out * math.cos(a),
      z: o.z + on * math.cos(a) - out * math.sin(a),
      yaw: o.yaw,
    );
  }

  double pace(double p) => (path.along(p + 1e-3) - path.along(p - 1e-3)) / 2e-3;

  // A planted foot's heading as the pelvis goes over it.
  double planted(double land, double p, double side) {
    var yaw = set(land, side).yaw;
    final pelvis = path.heading(p);
    final toes = (yaw - pelvis) * side;
    if (toes > _swivelOut) yaw = pelvis + side * _swivelOut;
    if (toes < -_swivelIn) yaw = pelvis - side * _swivelIn;
    return yaw;
  }

  // The ankle on the floor plan, its height, the foot's heading and pitch.
  ({double x, double z, double y, double yaw, double pitch, bool down}) foot(
    double p,
    double lands,
    double side,
  ) {
    final land = (p - lands).floorToDouble() + lands, q = p - land;
    final (_, y, pitch) = _foot(g, q);
    final d = g.onFloor;
    final double yaw;
    final ({double x, double z, double yaw}) at;
    if (q < d) {
      at = set(land, side);
      yaw = planted(land, p, side);
    } else {
      // (as [_foot] swings it, from its own spot to its next)
      final off = land + d, on = land + 1, u = (q - d) / (1 - d);
      final u2 = u * u, u3 = u2 * u;
      double swung(double from, double to, double paceOff, double paceOn) =>
          (2 * u3 - 3 * u2 + 1) * from +
          (u3 - 2 * u2 + u) * -paceOff * (1 - d) * 0.45 +
          (3 * u2 - 2 * u3) * to +
          (u3 - u2) * -paceOn * (1 - d) * g.pullBack;
      var ankle = swung(
        stands(land) - path.along(off) + fromBall(g.heelOff),
        stands(on) - path.along(on) - _ballZ,
        pace(off),
        pace(on),
      );
      if (!path.onSpot && (off < path.from || on > path.to)) {
        // (In the air as the clip starts: the straight gait's step still,
        // and this path's by the time it lands; and so as the clip ends.)
        final v = g.speed;
        final own = swung(
          (land + under - off) * v + fromBall(g.heelOff),
          g.reach,
          v,
          v,
        );
        final k = off < path.from
            ? (on - p) / (on - path.from)
            : (p - off) / (path.to - off);
        ankle += (own - ankle) * _ease(k.clamp(0.0, 1.0));
      }
      final over = spot(path.along(p) + ankle - fromBall(pitch), side * _hipX);
      // (from where it really stood)
      final stood = set(land, side), lane = spot(stands(land), side * _hipX);
      final left = 1 - _ease(u);
      at = (
        x: over.x + (stood.x - lane.x) * left,
        z: over.z + (stood.z - lane.z) * left,
        yaw: over.yaw,
      );
      final was = planted(land, off, side), next = planted(on, on, side);
      yaw = was + (next - was) * _ease(u);
    }
    final a = yaw / _deg;
    final back = fromBall(pitch);
    return (
      x: at.x + back * math.sin(a),
      z: at.z + back * math.cos(a),
      y: y,
      yaw: yaw,
      pitch: pitch,
      down: q <= d + 0.04 || q >= 0.97,
    );
  }

  final origin = spot(path.along(path.from));
  const nodeY = 0.865;
  double turnAt(double p) => -g.turn * math.cos(tau * p);
  // The pelvis at phase [p] with its joints [h] up, and a hip joint.
  ({double x, double z, Turn turn}) pelvis(double p) {
    final at = spot(path.along(p)), a = at.yaw / _deg;
    final lean = path.leanIn(p), over = g.high * math.tan(lean / _deg);
    return (
      x: at.x + over * math.cos(a),
      z: at.z - over * math.sin(a),
      turn: turnOfAngles((0, path.heading(p) + turnAt(p), -lean * 0.6)),
    );
  }

  _V3 joint(({double x, double z, Turn turn}) c, double h, double side) {
    const down = nodeY - _hipY;
    final (x, y, z) = _spun(c.turn, (side * _hipX, -down, 0));
    return (c.x + x, h + down + y, c.z + z);
  }

  var height = [
    for (var i = 0; i <= n; i++)
      () {
        final p = phase(i), c = pelvis(p);
        var h =
            g.high -
            g.dip * (0.5 + 0.5 * math.cos(2 * tau * (p - g.dipAt * 0.5)));
        for (final (lands, side) in const [(0.0, 1.0), (0.5, -1.0)]) {
          final f = foot(p, lands, side);
          if (!f.down) continue;
          final (jx, jy, jz) = joint(c, h, side);
          final dx = f.x - jx, dz = f.z - jz;
          const reach = _thigh + _shin - 0.004;
          final far = dx * dx + dz * dz;
          if (far < reach * reach) {
            h = math.min(h, f.y + math.sqrt(reach * reach - far) + h - jy);
          }
        }
        return h;
      }(),
  ];
  for (var pass = 0; pass < 3; pass++) {
    double at(int i) =>
        path.onSpot ? height[(i % n + n) % n] : height[i.clamp(0, n)];
    height = [
      for (var i = 0; i <= n; i++)
        math.min(at(i), (at(i - 1) + 2 * at(i) + at(i + 1)) / 4),
    ];
  }

  final start = path.seconds(path.from);
  final keys = <(double, Pose)>[];
  for (var i = 0; i <= n; i++) {
    // (A loop's last key is its first.)
    final p = phase(path.onSpot && i == n ? 0 : i);
    final c = pelvis(p), h = height[path.onSpot && i == n ? 0 : i];
    final turn = turnAt(p), lean = path.leanIn(p), look = path.look(p);
    // The clip's own axes: the root's as it starts, or as it goes.
    final o = path.onSpot ? spot(path.along(p)) : origin;
    final a = -o.yaw / _deg, sx = c.x - o.x, sz = c.z - o.z;
    Pose leg(String s, double lands, double side) {
      final f = foot(p, lands, side);
      final (jx, jy, jz) = joint(c, h, side);
      // (the knee between where the foot and the pelvis point)
      final body = path.heading(p);
      final knee = turnOfAngles((0, body + (f.yaw - body) * 0.6, 0));
      final (x, y, z) = _spun(_back(knee), (f.x - jx, f.y - jy, f.z - jz));
      final (upper, lower) = _leg(z, math.sqrt(x * x + y * y));
      final out = math.atan2(x, -y) * _deg;
      final thigh = _times(
        _times(knee, turnOfAngles((0, 0, out))),
        turnOfAngles((upper, 0, 0)),
      );
      final shin = _times(thigh, turnOfAngles((lower, 0, 0)));
      return {
        'upperLeg$s': anglesOfTurn(_times(_back(c.turn), thigh)),
        'lowerLeg$s': (lower, 0, 0),
        'foot$s': anglesOfTurn(
          _times(_back(shin), turnOfAngles((f.pitch, f.yaw, 0))),
        ),
      };
    }

    double arm(double q) => g.armSwing * math.cos(tau * q);
    double fore(double q) =>
        -(g.elbow + g.elbowSwing * math.cos(tau * (q - 0.07)));
    final step = math.cos(2 * tau * (p - 0.06));
    keys.add((
      path.seconds(phase(i)) - start,
      {
        'lift': ((h - _hipY) / _size, 0, 0),
        'slide': (
          (sx * math.cos(a) + sz * math.sin(a)) / _size,
          (-sx * math.sin(a) + sz * math.cos(a)) / _size,
          0,
        ),
        'hips': (0, path.heading(p) - o.yaw + turn, -lean * 0.6),
        'spine': (g.lean * 0.6, -turn * 1.5 + look * 0.15, -lean * 0.25),
        'chest': (
          g.lean * 0.4 + 0.8 * step,
          -turn * 0.7 + look * 0.2,
          -lean * 0.15,
        ),
        // (The eyes stay level.)
        'neck': (
          -g.lean * 0.3 - 0.5 * step,
          turn * 0.7 + look * 0.25,
          lean * 0.3,
        ),
        'head': (-g.lean * 0.3, turn * 0.5 + look * 0.4, lean * 0.4),
        ...leg('L', 0, 1),
        ...leg('R', 0.5, -1),
        'upperArmL': (arm(p - 0.02), 0, g.armOut),
        'upperArmR': (arm(p + 0.48), 0, -g.armOut),
        'lowerArmL': (fore(p + 0.5), 0, 0),
        'lowerArmR': (fore(p), 0, 0),
      },
    ));
  }
  return Move(
    id,
    label,
    keys.last.$1,
    keys,
    grounded: true,
    floorSlack: 0.012,
    loop: path.onSpot,
  );
}

typedef _V3 = (double, double, double);

Turn _times(Turn a, Turn b) => (
  a.$1 * b.$1 - a.$2 * b.$2 - a.$3 * b.$3 - a.$4 * b.$4,
  a.$1 * b.$2 + a.$2 * b.$1 + a.$3 * b.$4 - a.$4 * b.$3,
  a.$1 * b.$3 - a.$2 * b.$4 + a.$3 * b.$1 + a.$4 * b.$2,
  a.$1 * b.$4 + a.$2 * b.$3 - a.$3 * b.$2 + a.$4 * b.$1,
);

Turn _back(Turn q) => (q.$1, -q.$2, -q.$3, -q.$4);

_V3 _spun(Turn q, _V3 v) {
  final (_, x, y, z) = _times(_times(q, (0, v.$1, v.$2, v.$3)), _back(q));
  return (x, y, z);
}
