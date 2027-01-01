/// Her running, jumping and falling: one fixed step at a time, nothing
/// drawn. Pure Dart, so it can be tested.
library;

import 'dart:math' as math;

import '../feel/tuning.dart';
import 'moving.dart';
import 'solids.dart';
import 'tumble.dart';

/// What the player asks of her for one step: which way (in the world, 0
/// to 1 long) and whether jump is held.
class HeroWish {
  const HeroWish({this.x = 0, this.z = 0, this.jump = false});
  final double x, z;
  final bool jump;
}

/// Somewhere to fall into (a pit, deep water): over this ground, below
/// [y] she has fallen.
class Drop {
  const Drop(this.x0, this.z0, this.x1, this.z1, this.y, {this.water = false});
  final double x0, z0, x1, z1, y;
  final bool water;
  bool over(double x, double z) => x >= x0 && x <= x1 && z >= z0 && z <= z1;
}

/// Pulling herself up onto a ledge: how high over her feet and how far
/// in front of her its edge is as she hangs, how long it takes, and how
/// far onto it she stands after (all from her exported moves).
class PullUp {
  const PullUp({
    this.reach = 1.56,
    this.ahead = 0.3,
    this.time = 0.6,
    this.onto = 0.19,
    this.ontoRun = 0.67,
  });
  final double reach, ahead, time, onto, ontoRun;
}

/// One pull-up going on: where she hangs from, where she will stand.
class Climb {
  Climb(this.x, this.y, this.z, this.toX, this.toY, this.toZ, this.run);
  final double x, y, z, toX, toY, toZ;

  /// On into a run.
  final bool run;
  double time = 0;
}

enum HeroState { ground, rising, falling, sliding, fallen, climbing, down }

class Hero {
  Hero(this.solids, {this.tuning = const Tuning(), this.fallenBelow = -1000});

  final Solids solids;
  final Tuning tuning;

  /// Lower than this she has fallen out of the course.
  final double fallenBelow;

  /// People standing about, that she walks round: where, and how wide.
  final List<(double x, double z, double radius)> others = [];

  final List<Drop> drops = [];

  /// What she last fell into (null: out of the course).
  Drop? into;

  /// The moving thing she stands on, or null. Her speed is over it.
  MovingBox? on;

  /// Her pull-up, and the one going on (null: none).
  PullUp pullUp = const PullUp();
  Climb? climb;
  int climbs = 0;

  /// Knocked down, and getting up again (null: she is not).
  Tumble? tumble;
  TumbleMoves tumbles = const TumbleMoves();

  /// Down she goes, away from ([fromX], [fromZ]), at least [far] metres.
  /// [keepWay]: she gets up facing the way she was going, not what
  /// knocked her down.
  void knock(
    double fromX,
    double fromZ, {
    double far = 0,
    bool keepWay = false,
  }) {
    if (tumble != null || state == HeroState.fallen) return;
    final way = speed > 1 ? math.atan2(vx, vz) : facing;
    _stand();
    tumble = Tumble(
      tumbles,
      solids,
      x,
      y,
      z,
      fromX,
      fromZ,
      far: far,
      after: keepWay ? way : null,
    );
    facing = tumble!.facing;
    state = HeroState.down;
  }

  /// A small knock from ([fromX], [fromZ]): she keeps her feet and her
  /// way, loses most of her speed and is shoved off a little ([shove]
  /// metres a second, if not the tuning's).
  void stumble(double fromX, double fromZ, {double? shove}) {
    if (tumble != null || climb != null || state == HeroState.fallen) return;
    final t = tuning;
    final dx = x - fromX, dz = z - fromZ;
    final d = math.sqrt(dx * dx + dz * dz);
    vx *= t.stumbleKeeps;
    vz *= t.stumbleKeeps;
    if (d > 1e-6) {
      vx += dx / d * (shove ?? t.stumbleShove);
      vz += dz / d * (shove ?? t.stumbleShove);
    }
    if (vy > 0) vy = 0;
    pace = 0;
    stumbling = t.stumbleTime;
    stumbles++;
  }

  /// How much longer she stumbles (0: she does not), and how often she
  /// has.
  double stumbling = 0;
  int stumbles = 0;

  /// How much of the build-up to her sprint she has (0..1).
  double pace = 0;

  /// The fastest she runs just now, the stick all the way.
  double get topSpeed {
    final t = tuning, left = 1 - pace;
    return t.runSpeed + (t.sprintSpeed - t.runSpeed) * (1 - left * left);
  }

  void _tumbleOn(Tumble t, double dt) {
    t.advance(dt);
    x = t.x;
    z = t.z;
    final floor = solids.floorBelow(x, z, y + tuning.stepUp)?.y;
    vy -= tuning.gravity * dt;
    y += vy * dt;
    if (floor != null && y <= floor) {
      // (Off a kerb or onto it: eased, as steps are.)
      if (vy > -3 && (floor - y).abs() > 0.02) stepped += floor - y;
      y = floor;
      vy = 0;
    }
    if (t.done) {
      _stand();
      facing = t.heading;
    }
  }

  /// The fixed step.
  static const step = 1 / 120;

  double x = 0, y = 0, z = 0;
  double vx = 0, vy = 0, vz = 0;

  /// Which way she faces: 0 along +Z, toward +X.
  double facing = 0;
  HeroState state = HeroState.falling;

  /// Where she goes back to after a fall.
  double safeX = 0, safeY = 0, safeZ = 0;

  /// Counted up: jumps, landings and falls (for sounds and moves).
  int jumps = 0, landings = 0, falls = 0;

  /// How long she has been in the air, and how fast she last landed.
  double airTime = 0, landedAt = 0;

  /// How much higher than drawn she was just stepped (eased away by the
  /// picture so steps and kerbs do not jerk).
  double stepped = 0;

  double _sinceGround = 1, _sincePress = 1, _fallenFor = 0, _safeIn = 0;
  bool _held = false, _cut = false;

  bool get grounded => state == HeroState.ground;
  double get speed => math.sqrt(vx * vx + vz * vz);

  void placeAt(double px, double pz, {double from = 100, double face = 0}) {
    x = px;
    z = pz;
    y = solids.floorBelow(px, pz, from)?.y ?? 0;
    safeX = x;
    safeY = y;
    safeZ = z;
    facing = face;
    _stand();
  }

  void _stand() {
    vx = vy = vz = 0;
    on = null;
    climb = null;
    tumble = null;
    pace = stumbling = 0;
    state = HeroState.ground;
    _sinceGround = 0;
    _sincePress = 1;
    airTime = stepped = _fallenFor = 0;
    _cut = false;
  }

  void advance(HeroWish w) {
    const dt = step;
    final t = tuning;
    final pressed = w.jump && !_held;
    _held = w.jump;
    if (state == HeroState.fallen) {
      _fallenFor += dt;
      if (_fallenFor >= t.fallenWait) {
        x = safeX;
        y = safeY;
        z = safeZ;
        _stand();
      }
      return;
    }
    if (climb case final Climb c) {
      _climbOn(c, dt);
      return;
    }
    if (tumble case final Tumble t) {
      _tumbleOn(t, dt);
      return;
    }
    _sincePress = pressed ? 0 : _sincePress + dt;
    _sinceGround = grounded ? 0 : _sinceGround + dt;

    // What she stands on takes her along.
    if (on case final MovingBox m when grounded) {
      if (m.gone) {
        _leave();
      } else {
        final (cx, cz) = m.carry(x, z);
        _rideX = (cx - x) / dt;
        _rideZ = (cz - z) / dt;
        x = cx;
        z = cz;
        y += m.movedY;
        facing = wrap(facing + m.turned);
      }
    }

    // Which way, how fast.
    var push = math.sqrt(w.x * w.x + w.z * w.z);
    final wx = push > 1e-6 ? w.x / push : 0.0;
    final wz = push > 1e-6 ? w.z / push : 0.0;
    push = math.min(1, push);
    // (The first half of the stick walks.)
    _pace(wx, wz, push, dt);
    var want = push <= 0.5
        ? t.walkSpeed * push * 2
        : t.walkSpeed + (topSpeed - t.walkSpeed) * (push - 0.5) * 2;
    final air = !grounded;
    // (Nothing asked in the air: she keeps going, only a little less.)
    var rate = air
        ? (push > 0 ? t.airSteer : t.airSteer * 0.35)
        : (want >= speed - 0.01 || _against(wx, wz) ? t.speedUp : t.slowDown);
    if (stumbling > 0) {
      // (Finding her feet: slow, and not yet hers to steer.)
      stumbling = math.max(0, stumbling - dt);
      want = math.min(want, t.walkSpeed);
      rate = math.min(rate, 9);
      _sincePress = 1;
    }
    if (state != HeroState.sliding) {
      final dx = wx * want - vx, dz = wz * want - vz;
      final d = math.sqrt(dx * dx + dz * dz), most = rate * dt;
      final k = d <= most ? 1.0 : most / d;
      vx += dx * k;
      vz += dz * k;
    }
    if (push > 0.05) {
      final to = math.atan2(wx, wz);
      facing = wrap(
        facing + wrap(to - facing) * (1 - math.exp(-t.turnRate * dt)),
      );
    }

    // The jump.
    if (_sincePress <= t.earlyPress &&
        _sinceGround <= t.edgeGrace &&
        state != HeroState.rising) {
      vy = t.jumpSpeed;
      _getOff();
      state = HeroState.rising;
      jumps++;
      airTime = 0;
      _sincePress = 1;
      _sinceGround = 1;
      // (Pressed early and already let go: a short hop.)
      _cut = false;
    }
    if (state == HeroState.rising && !w.jump && !_cut && vy > 0) {
      _cut = true;
      vy *= t.shortHop;
    }
    if (!grounded) {
      airTime += dt;
      vy -= t.gravity * (vy > 0 ? 1 : t.fallFaster) * dt;
      vy = math.max(vy, -t.fastestFall);
      if (vy <= 0 && state == HeroState.rising) state = HeroState.falling;
    }

    // Sideways, out of walls, then up or down.
    final up = grounded ? t.stepUp : t.airStepUp;
    var nx = x + vx * dt, nz = z + vz * dt;
    for (final (ax, az, wide) in others) {
      final dx = nx - ax, dz = nz - az;
      final d = math.sqrt(dx * dx + dz * dz), apart = wide + t.radius;
      if (d >= apart || d < 1e-6) continue;
      final go = math.min(apart - d, 0.05);
      nx += dx / d * go;
      nz += dz / d * go;
    }
    final (ox, oz) = solids.pushOut(
      nx,
      nz,
      t.radius,
      y + up,
      y + t.height,
      steepest: t.steepest,
      most: math.max(0.05, speed * dt * 1.5),
    );
    // (What the wall took: she slides along it.)
    final px = ox - nx, pz = oz - nz, pl = math.sqrt(px * px + pz * pz);
    if (pl > 1e-6) {
      final into = (vx * px + vz * pz) / pl;
      if (into < 0) {
        vx -= px / pl * into;
        vz -= pz / pl * into;
      }
    }
    x = ox;
    z = oz;
    _vertical(dt, up);
    if (push > 0.3 && _catch(wx, wz, push)) return;

    final drop = drops.where((d) => y < d.y && d.over(x, z)).firstOrNull;
    if (drop != null || y < fallenBelow) {
      into = drop;
      state = HeroState.fallen;
      falls++;
      _fallenFor = 0;
      vx = vy = vz = 0;
    }
  }

  /// Whether her hands reach a ledge in front of her, near the top of a
  /// jump or falling past it. (Rising fast she may still clear it.)
  bool _catch(double wx, double wz, double push) {
    if (state != HeroState.rising && state != HeroState.falling) return false;
    if (vy > 0.6) return false;
    final t = tuning, p = pullUp;
    // (Walls and ledges stand square to the place: the side she faces.)
    final (dx, dz) = wx.abs() > wz.abs() ? (wx.sign, 0.0) : (0.0, wz.sign);
    final top = solids.floorBelow(
      x + dx * (t.radius + 0.18),
      z + dz * (t.radius + 0.18),
      y + p.reach,
    );
    if (top == null || top.on != null || top.ny < 0.95) return false;
    if (top.y < y + 0.7 || top.y < y + p.reach - 0.55) return false;
    // Its edge: the first point that high, from her out.
    var edge = 0.0;
    while (edge < t.radius + 0.18) {
      final f = solids.floorBelow(x + dx * edge, z + dz * edge, y + p.reach);
      if (f != null && f.y > top.y - 0.05) break;
      edge += 0.02;
    }
    final ex = x + dx * edge, ez = z + dz * edge;
    // Room to stand up there, and level.
    final run = push > 0.8, on = run ? p.ontoRun : p.onto;
    final sx = ex + dx * on, sz = ez + dz * on;
    final f = solids.floorBelow(sx, sz, top.y + 0.3);
    if (f == null || f.on != null || (f.y - top.y).abs() > 0.1) return false;
    final (ox, oz) = solids.pushOut(
      sx,
      sz,
      t.radius,
      f.y + t.stepUp,
      f.y + t.height,
    );
    if ((ox - sx).abs() + (oz - sz).abs() > 1e-3) return false;
    if (solids.clear(sx, f.y + 0.2, sz, sx, f.y + t.height, sz) < 1) {
      return false;
    }
    climb = Climb(
      ex - dx * p.ahead,
      top.y - p.reach,
      ez - dz * p.ahead,
      sx,
      f.y,
      sz,
      run,
    );
    climbs++;
    state = HeroState.climbing;
    facing = math.atan2(dx, dz);
    vx = vy = vz = 0;
    return true;
  }

  /// (Where she is, for the camera and what she picks up: from the hang to
  /// the ledge; the move itself is the picture's.)
  void _climbOn(Climb c, double dt) {
    c.time += dt;
    final f = (c.time / pullUp.time).clamp(0.0, 1.0);
    x = c.x + (c.toX - c.x) * f;
    y = c.y + (c.toY - c.y) * f;
    z = c.z + (c.toZ - c.z) * f;
    if (f < 1) return;
    _stand();
    _sinceGround = 1;
    if (c.run) {
      vx = math.sin(facing) * tuning.runSpeed * 0.8;
      vz = math.cos(facing) * tuning.runSpeed * 0.8;
    }
  }

  bool _against(double wx, double wz) => wx * vx + wz * vz < 0;

  /// The build-up to her sprint: steady running, the stick all the way,
  /// adds to it; a turn costs some of it, the sharper the more; slowing,
  /// stopping or a wall loses it.
  void _pace(double wx, double wz, double push, double dt) {
    final t = tuning;
    if (t.sprintSpeed <= t.runSpeed) return;
    final v = speed;
    if (push > 0.9 && v > t.runSpeed * 0.6) {
      // (0 straight on, 1 square across, 2 right round.)
      final across = 1 - (wx * vx + wz * vz) / v;
      pace += (1 / t.sprintIn - across * t.sprintTurnCost) * dt;
    } else if (grounded || push <= 0.9) {
      pace -= dt / 0.3;
    }
    pace = pace.clamp(0.0, 1.0);
  }

  void _vertical(double dt, double up) {
    final t = tuning;
    if (vy > 0) {
      final clear = solids.clear(
        x,
        y + t.height * 0.5,
        z,
        x,
        y + t.height + vy * dt,
        z,
      );
      if (clear < 1) {
        vy = 0;
        state = HeroState.falling;
      } else {
        y += vy * dt;
      }
      return;
    }
    final ny = y + vy * dt;
    final f = _under(y + up);
    if (f == null) {
      y = ny;
      if (grounded) _leave();
      return;
    }
    final steep = f.ny < t.steepest;
    if (grounded) {
      // (Down a kerb or a slope she stays on it; off an edge she falls.)
      if (steep || f.y < y - t.stepUp * 0.6) {
        _leave();
        return;
      }
      stepped += f.y - y;
      y = f.y;
      if (!identical(on, f.on)) {
        _getOff();
        _getOn(f.on);
      }
      if (on == null) _mindSafe(dt);
      return;
    }
    if (ny > f.y) {
      y = ny;
      if (state == HeroState.sliding) state = HeroState.falling;
      return;
    }
    if (steep) {
      // Down the slope.
      state = HeroState.sliding;
      final l = math.sqrt(f.nx * f.nx + f.nz * f.nz);
      vx = f.nx / l * t.slideSpeed * f.ny;
      vz = f.nz / l * t.slideSpeed * f.ny;
      vy = -t.slideSpeed * l;
      y = f.y;
      return;
    }
    landedAt = -vy;
    if (f.y > y) stepped += f.y - y;
    y = f.y;
    vy = 0;
    state = HeroState.ground;
    landings++;
    _getOn(f.on);
  }

  /// How fast what she stands on goes.
  double _rideX = 0, _rideZ = 0;

  void _getOn(MovingBox? m) {
    on = m;
    _rideX = _rideZ = 0;
    if (m == null) return;
    final (cx, cz) = m.carry(x, z);
    vx -= (cx - x) / step;
    vz -= (cz - z) / step;
  }

  /// Off it, with its speed.
  void _getOff() {
    if (on == null) return;
    vx += _rideX;
    vz += _rideZ;
    on = null;
  }

  void _leave() {
    _getOff();
    state = HeroState.falling;
    airTime = 0;
    vy = 0;
  }

  /// The ground under her middle, or under an edge she still has a foot
  /// on.
  Floor? _under(double from) {
    final mid = solids.floorBelow(x, z, from);
    if (mid != null && mid.ny >= tuning.steepest && mid.y > y - 0.24) {
      return mid;
    }
    Floor? best = mid;
    final r = tuning.edgeStand;
    for (final (dx, dz) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
      final f = solids.floorBelow(x + dx * r, z + dz * r, from);
      if (f == null || f.ny < tuning.steepest) continue;
      if (best == null || f.y > best.y) best = f;
    }
    return best;
  }

  /// Remembers a place to come back to: level ground all round.
  void _mindSafe(double dt) {
    _safeIn -= dt;
    if (_safeIn > 0) return;
    _safeIn = 0.2;
    for (final (dx, dz) in const [
      (1, 0), (-1, 0), (0, 1), (0, -1), //
      (0.7, 0.7), (-0.7, 0.7), (0.7, -0.7), (-0.7, -0.7),
    ]) {
      final f = solids.floorBelow(x + dx * 0.7, z + dz * 0.7, y + 0.5);
      if (f == null || f.ny < tuning.steepest || (f.y - y).abs() > 0.5) return;
    }
    safeX = x;
    safeY = y;
    safeZ = z;
  }
}

/// An angle brought to -pi..pi.
double wrap(double a) {
  final r = (a + math.pi) % (2 * math.pi);
  return (r < 0 ? r + 2 * math.pi : r) - math.pi;
}
