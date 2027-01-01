/// Who else is about, and the monster that walks behind you. Pure Dart.
library;

import 'dart:math' as math;

import 'place.dart';
import 'walker.dart';

class Someone {
  Someone(this.id, this.place, this.x, this.y, this.z, this.facing);

  /// At one of a place's marked spots.
  Someone.at(String id, Place p, String spot)
    : this._on(id, p.id, p.spot(spot)!);
  Someone._on(String id, String place, Spot s)
    : this(id, place, s.x, s.y, s.z, s.facing);

  final String id;

  /// Whose file they are drawn from.
  String get looks => id;
  String place;
  double x, y, z, facing, speed = 0;

  /// A move they do now, by its name (null: none).
  String? doing;

  /// What they hold out to you, by its name in the bag.
  String? gives;

  /// From how far you can talk to them, metres.
  double get reach => 1.2;

  /// Which way what they sit on faces (null: they stand).
  double? get seat => null;

  /// Nobody comes nearer than [room] to this, metres.
  (double, double) get middle => (x, z);

  /// The part of them nearest to ([px], [pz]).
  (double, double) near(double px, double pz) => middle;
  double get room => 0.55;

  /// Goes [dt] on towards ([tx], [tz]) at [pace]. True: there.
  bool goTo(double tx, double tz, double dt, double pace, Place p) {
    final dx = tx - x, dz = tz - z, d = math.sqrt(dx * dx + dz * dz);
    if (d < 0.02) {
      speed = 0;
      return true;
    }
    facing = Walker.turned(facing, math.atan2(dx, dz), dt * 12);
    final by = math.min(d, pace * dt);
    x += dx / d * by;
    z += dz / d * by;
    y = p.solids.floorBelow(x, z, y + 0.4)?.y ?? y;
    speed = pace;
    return false;
  }

  /// Turns towards ([tx], [tz]). True: turned.
  bool turnTo(double tx, double tz, double dt) {
    speed = 0;
    final to = math.atan2(tx - x, tz - z);
    facing = Walker.turned(facing, to, dt * 10);
    return (math.cos(facing - to) - 1).abs() < 1e-3;
  }
}

/// Someone who sits on a chair, at the mark on its middle, and stays there.
class Sitter extends Someone {
  Sitter.at(String id, Place p, String spot) : this._(id, p.id, p.spot(spot)!);
  Sitter._(String id, String place, Spot s)
    : super(id, place, s.x, s.y, s.z, s.facing);

  @override
  late final double seat = facing;

  /// (Over the table, too.)
  @override
  double get reach => 1.75;
}

/// Someone on a log or a bench out of doors, who gets up from it: there is
/// always room to before them.
class Rester extends Sitter {
  Rester.at(super.id, super.p, super.spot) : super.at();

  /// How far before the seat's middle they stand up, metres. The view sets
  /// it, from their own move.
  double before = 0.4;

  @override
  (double, double) get middle =>
      (x + math.sin(seat) * before, z + math.cos(seat) * before);
  @override
  double get room => 0.9;
}

/// Someone behind a counter, talked to over it.
class Keeper extends Someone {
  Keeper.at(super.id, super.p, super.spot) : super.at();
  @override
  double get reach => 2.2;
}

/// Someone asleep on the ground: nobody steps over any of them.
class Sleeper extends Someone {
  Sleeper.at(super.id, super.p, super.spot) : super.at();

  /// How far from the middle their head and their feet are, metres (to their
  /// right, seen from above, below 0). The view sets it, from their own move.
  (double, double) lies = (-0.85, 0.85);

  @override
  (double, double) near(double px, double pz) {
    final ax = math.cos(facing), az = -math.sin(facing);
    final on = ((px - x) * ax + (pz - z) * az).clamp(lies.$1, lies.$2);
    return (x + ax * on, z + az * on);
  }
}

/// Whom a monster walks behind: where they are and how fast they go.
typedef Leader = ({double x, double y, double z, double speed});

/// A monster walking with you: at your side and a little behind, and behind you
/// on the very way you went where there is no room for two. (Your rival's
/// keeps behind.)
class Follower {
  Follower(this.kind, this.x, this.y, this.z, this.facing);

  /// A monster's id.
  String kind;
  double x, y, z, facing, speed = 0;

  /// Metres behind you: a long one further.
  static const near = 1.15;
  double behind = near;

  /// How big it is, metres.
  double wide = 0.3, long = 0.6;

  /// Out of your way: it slips past you where you walk into it.
  void aside(double youX, double youZ, double youFace, double dt) {
    final fx = math.sin(facing), fz = math.cos(facing);
    final half = math.max(0.0, (long - wide) / 2);
    // (The part of its back nearest to you.)
    final along = ((youX - x) * fx + (youZ - z) * fz).clamp(-half, half);
    final dx = x + fx * along - youX, dz = z + fz * along - youZ;
    final d = math.sqrt(dx * dx + dz * dz);
    final over = wide / 2 + 0.25 - d;
    if (over <= 0) return;
    // To the side of the way you go it is on already.
    final sx = math.cos(youFace), sz = -math.sin(youFace);
    final s = (x - youX) * sx + (z - youZ) * sz < 0 ? -1.0 : 1.0;
    final by = math.min(over, 4 * dt);
    x += sx * s * by;
    z += sz * s * by;
    speed = math.max(speed, by / dt);
  }

  /// Not to be seen: in a new place until there is room for it behind you.
  bool hidden = false;
  final _way = <(double, double, double)>[];

  (double, double)? _tried;

  /// The kind [wide], [long], [ahead] and [behind] are of ('': not known).
  String sized = '';

  /// Down at your side at once, where you have just been put: as near its
  /// usual place as there is room, never behind you, between you and whoever
  /// looks. (No room at either side: it stays hidden for now.)
  void settle(Walker you, Place p) {
    if (sized != kind) return;
    // (Looked for again only once you have gone a little.)
    final last = _tried;
    if (last != null &&
        math.pow(you.x - last.$1, 2) + math.pow(you.z - last.$2, 2) < 0.06) {
      return;
    }
    _tried = (you.x, you.z);
    // (A big one where it has room to go on with you, too, if there is such a
    // place: else it is behind you at your first step, and hides you.)
    if (_big && _settles(you, p, 1.5)) return;
    _settles(you, p, 0);
  }

  bool _settles(Walker you, Place p, double pace) {
    final fx = math.sin(you.facing), fz = math.cos(you.facing);
    for (var o = 0.0; o <= (_big ? _furthest : 0); o += 0.4) {
      // (Walking on it waits there for you: so it may be a step further.)
      for (var on = 0.0; on <= (pace > 0 ? 2.9 : 2); on += 0.4) {
        final at = (
          x: you.x + fx * on,
          y: you.y,
          z: you.z + fz * on,
          speed: pace, //
        );
        for (final s in [side, -side]) {
          _out = _outTo = 0;
          if (!_room(at, you.facing, s, p, o)) continue;
          side = s;
          _out = _outTo = o;
          final (tx, tz) = _spot(at, you.facing, s, 0);
          final (ix, iz) = p.solids.within(tx, tz, math.max(wide, long) / 2);
          x = ix;
          z = iz;
          y = p.solids.floorBelow(x, z, you.y + 0.6)?.y ?? you.y;
          facing = _toward = _faced = you.facing;
          _turning = _across = 0;
          _free = 1;
          beside = true;
          hidden = false;
          return true;
        }
      }
    }
    return false;
  }

  /// Where it comes down beside you, when you come down at [you] facing
  /// [facing] (null: no room).
  (double, double, double)? landing(Leader you, double facing, Place p) {
    _out = _outTo = 0;
    for (final s in [side, -side]) {
      if (!_room(you, facing, s, p)) continue;
      side = s;
      final (tx, tz) = _spot(you, facing, s, 0);
      return (tx, p.solids.floorBelow(tx, tz, you.y + 0.6)!.y, tz);
    }
    return null;
  }

  /// Down at ([toX], [toY], [toZ]) beside you.
  void lands(double toX, double toY, double toZ, double facing) {
    _way.clear();
    x = toX;
    y = toY;
    z = toZ;
    speed = 0;
    this.facing = _toward = _faced = facing;
    _turning = _across = 0;
    _free = 1;
    beside = true;
  }

  /// With you through a door.
  void through(Walker you) {
    _way.clear();
    x = you.x;
    y = you.y;
    z = you.z;
    facing = you.facing;
    speed = 0;
    hidden = true;
    _tried = null;
  }

  /// How far its nose is before its middle, metres.
  double ahead = 0.3;

  /// Where you are looked at from: it keeps out of the way of that.
  (double, double)? eye;

  /// At your side (else behind you), and which: 1 left of the way you face.
  bool beside = false;
  double side = 1;
  double _free = 0, _across = 0;
  double _toward = 0, _faced = 0, _turning = 0;

  /// How far to the side of you its middle is, and how far back.
  double get apart => 0.6 + wide / 2 + _out;

  /// How much further out than that it goes now: a big one keeps to its side
  /// and goes round the outside of what stands there. (Changing sides it
  /// would pass between you and the camera, and hide all of you.)
  double _out = 0, _outTo = 0;
  static const _furthest = 2.8;

  /// (For the camera: from when it starts to swing out.)
  double get out => math.max(_out, _outTo);
  bool get _big => wide > 1.5;
  double get back => math.max(0.4, ahead - 0.15);

  (double, double) _spot(Leader you, double facing, double s, double on) {
    final fx = math.sin(facing), fz = math.cos(facing);
    return (
      you.x + fz * s * apart + fx * (on - back),
      you.z - fx * s * apart + fz * (on - back),
    );
  }

  /// Whether there is room for it at your side [s], now and a little on.
  /// [out]: that much further from you than now; [lead]: it is that far on
  /// already, and lets you come up.
  bool _room(
    Leader you,
    double facing,
    double s,
    Place p, [
    double out = 0,
    double lead = 0,
  ]) {
    // (A big one's outermost claws and thorns may brush by.)
    final r = math.max(0.15, wide / 2 * (_big ? 0.85 : 1));
    for (final step in [
      0.0,
      if (you.speed > 0.1) 0.5,
      if (you.speed > 0.1) 1.0,
      // (Time enough to swing out.)
      if (you.speed > 0.1 && _big) ...[1.8, 2.6, 3.4],
    ]) {
      final on = math.max(step, lead);
      var (tx, tz) = _spot(you, facing, s, on);
      tx += math.cos(facing) * s * out;
      tz -= math.sin(facing) * s * out;
      // (Before the town's edge it holds back; past it there is no side.)
      final (hx, hz) = p.solids.within(tx, tz, math.max(wide, long) / 2);
      final cut = (hx - tx) * math.cos(facing) - (hz - tz) * math.sin(facing);
      if (cut.abs() > 0.05) return false;
      (tx, tz) = (hx, hz);
      final floor = p.solids.floorBelow(tx, tz, you.y + 0.6)?.y;
      if (floor == null || (floor - you.y).abs() > 0.5) return false;
      if (p.deep(tx, floor, tz)) return false;
      final fx = math.sin(facing) * on, fz = math.cos(facing) * on;
      final low = you.y + 0.45;
      // (Out there something may stand between you, but nothing in its way.)
      if (_out + out > 0.01
          ? step == 0 && p.solids.clear(x, low, z, tx, low, tz) < 1
          : p.solids.clear(you.x + fx, low, you.z + fz, tx, low, tz) < 1) {
        return false;
      }
      // (All its length: at both ends and in the middle.)
      final half = math.max(0.0, long / 2 - r);
      for (final e in [0.0, if (half > 0.1) half, if (half > 0.1) -half]) {
        final ex = tx + math.sin(facing) * e, ez = tz + math.cos(facing) * e;
        final (ox, oz) = p.solids.pushOut(ex, ez, r, low, low + 0.6);
        if ((ox - ex).abs() + (oz - ez).abs() > 1e-4) return false;
      }
    }
    return true;
  }

  /// Which side, if either has room.
  void _choose(double dt, Leader you, double facing, Place p) {
    // (While you stand it stays.)
    if (beside && you.speed < 0.05) return;
    // (Not between you and whoever looks, once that has lasted.)
    var over = 0.0;
    if (eye case (final ex, final ez)) {
      final dx = ex - you.x, dz = ez - you.z;
      final d = math.sqrt(dx * dx + dz * dz);
      if (d > 0.1) {
        over = (dx * math.cos(facing) - dz * math.sin(facing)) / d * side;
      }
    }
    _across = over > 0.6 ? _across + dt : 0;
    // (You turned about: it stays where it is, now your other side.)
    final on = (x - you.x) * math.cos(facing) - (z - you.z) * math.sin(facing);
    if (on * side < -apart * 0.4 && _room(you, facing, -side, p)) {
      side = -side;
      _across = 0;
    }
    // (What stands where it has gone by is not in its way.)
    final lead = beside && you.speed > 0.3
        ? ((x - you.x) * math.sin(facing) +
                  (z - you.z) * math.cos(facing) +
                  back)
              .clamp(0.0, 3.0)
        : 0.0;
    var here = _room(you, facing, side, p, -_out, lead);
    if (_big) {
      // The nearest to you there is room for.
      var to = here ? 0.0 : _out;
      for (var o = 0.4; !here && o <= _furthest; o += 0.4) {
        here = _room(you, facing, side, p, o - _out, lead);
        if (here) to = o;
      }
      final most = dt * math.max(you.speed, 1.2);
      _outTo = to;
      _out += (to - _out).clamp(-most, most);
    }
    final there = (!here || _across > 0.6) && _room(you, facing, -side, p);
    if (there) {
      side = -side;
      _across = 0;
      _out = _outTo = 0;
    }
    _free = here || there ? _free + dt : 0;
    // (Behind at once, out again when there has been room for a moment.)
    beside = _free > (beside ? 0 : 0.35);
  }

  /// Towards its place at your side.
  void _besides(double dt, Leader you, double facing, Place p) {
    // (The way behind you stays known, for when it narrows.)
    while (_way.length > 1 && _long(_way.first) > behind) {
      _way.removeAt(0);
    }
    var (tx, tz) = _spot(you, facing, side, you.speed / 5);
    (tx, tz) = p.solids.within(tx, tz, math.max(wide, long) / 2);
    var dx = tx - x, dz = tz - z;
    // Round the back of you, not through you.
    final ux = you.x - x, uz = you.z - z, l2 = dx * dx + dz * dz;
    final on = -ux * math.cos(facing) + uz * math.sin(facing);
    if (l2 > 0.01 && on * side < -0.25 * apart) {
      final k = ((ux * dx + uz * dz) / l2).clamp(0.0, 1.0);
      final nx = ux - dx * k, nz = uz - dz * k;
      if (nx * nx + nz * nz < math.pow(wide / 2 + 0.3, 2)) {
        dx = you.x - math.sin(facing) * behind - x;
        dz = you.z - math.cos(facing) * behind - z;
      }
    }
    final d = math.sqrt(dx * dx + dz * dz);
    // (While you stand it stands where it is, if that is beside you.)
    if (you.speed < 0.05 ? on * side > apart * 0.6 : d < 0.01) {
      speed = 0;
      return;
    }
    final pace = math.min(d * 5, math.max(you.speed, 1.2) * 1.5);
    // On the way with you it looks where you go, near enough, and steps aside
    // with that; nor does it go back: it lets you come up.
    final fx = math.sin(facing), fz = math.cos(facing);
    var goes = (dx * fx + dz * fz) / d * pace;
    final aside = (dx * fz - dz * fx) / d * pace;
    final walking = you.speed > 0.3;
    if (walking) goes = math.max(goes, 0);
    x += (fx * goes + fz * aside) * dt;
    z += (fz * goes - fx * aside) * dt;
    y = p.solids.floorBelow(x, z, y + 0.5)?.y ?? y;
    speed = math.sqrt(goes * goes + aside * aside);
    if (walking || pace > 0.3) {
      final on = walking ? math.max(goes, aside.abs() * 1.5 + 0.1) : goes;
      this.facing = Walker.turned(
        this.facing,
        math.atan2(fx * on + fz * aside, fz * on - fx * aside),
        dt * (long < 1.2 ? 9 : 5),
      );
    }
  }

  /// [dt] on, with you facing [facing] in [place] (null: always behind).
  /// ([walker]: you, to be set down beside while it is hidden.)
  void advance(
    double dt,
    Leader you, {
    double facing = 0,
    Place? place,
    Walker? walker,
  }) {
    final last = _way.isEmpty ? (x, y, z) : _way.last;
    if (_far(last, (you.x, you.y, you.z)) > 0.05) {
      _way.add((you.x, you.y, you.z));
    }
    if (hidden && walker != null && place != null) settle(walker, place);
    if (place != null && !hidden) {
      // (While you turn about it waits to see which way you go.)
      final turning = 1 - math.cos(facing - _faced) > 1e-4;
      _faced = facing;
      _turning = turning ? _turning + dt : 0;
      if (!turning || _turning > 0.4) _toward = facing;
      facing = _toward;
      final was = beside;
      _choose(dt, you, facing, place);
      if (beside) return _besides(dt, you, facing, place);
      if (was) {
        // (From your side it comes in behind you further on: it does not go
        // back to where you were.)
        final fx = math.sin(facing), fz = math.cos(facing);
        while (_way.isNotEmpty &&
            (_way.first.$1 - x) * fx + (_way.first.$3 - z) * fz < 0) {
          _way.removeAt(0);
        }
      }
    } else {
      beside = false;
      _free = 0;
      _toward = _faced = facing;
    }
    var left = _long((x, y, z)) - behind;
    // (Catching up it hurries.)
    final most = dt * math.max(you.speed, 1.2) * (left > 0.6 ? 1.5 : 1);
    left = math.min(left, most);
    var gone = 0.0;
    while (left > 1e-6 && _way.isNotEmpty) {
      final (tx, ty, tz) = _way.first;
      final d = _far((x, y, z), _way.first);
      if (d <= left) {
        x = tx;
        y = ty;
        z = tz;
        _way.removeAt(0);
        left -= d;
        gone += d;
        continue;
      }
      final k = left / d;
      // (A big one goes for you, not round each little bend you took.)
      this.facing = long < 1.2
          ? Walker.turned(this.facing, math.atan2(tx - x, tz - z), dt * 10)
          : Walker.turned(
              this.facing,
              math.atan2(you.x - x, you.z - z),
              dt * 4,
            );
      x += (tx - x) * k;
      y += (ty - y) * k;
      z += (tz - z) * k;
      gone += left;
      left = 0;
    }
    speed = dt <= 0 ? 0 : gone / dt;
    // (Room for all of it: a big one is seen again later than a small one.)
    final dx = you.x - x, dz = you.z - z;
    final room = long < 1.2 ? math.max(0.7, behind - 0.15) : behind;
    if (hidden && dx * dx + dz * dz > room * room) {
      hidden = false;
      this.facing = math.atan2(dx, dz);
    }
  }

  /// How long the way you went is, from [from].
  double _long((double, double, double) from) {
    var sum = 0.0;
    for (final p in _way) {
      sum += _far(from, p);
      from = p;
    }
    return sum;
  }

  static double _far((double, double, double) a, (double, double, double) b) {
    final dx = a.$1 - b.$1, dy = a.$2 - b.$2, dz = a.$3 - b.$3;
    return math.sqrt(dx * dx + dy * dy + dz * dz);
  }
}
