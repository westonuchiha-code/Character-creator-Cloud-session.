/// Who else is about, and the monster that walks behind you. Pure Dart.
library;

import 'dart:math' as math;

import 'place.dart';
import 'walker.dart';

class Someone {
  Someone(this.id, this.place, this.x, this.y, this.z, this.facing);

  /// At one of a place's marked spots.
  factory Someone.at(String id, Place p, String spot) {
    final s = p.spot(spot)!;
    return Someone(id, p.id, s.x, s.y, s.z, s.facing);
  }

  final String id;
  String place;
  double x, y, z, facing, speed = 0;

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

/// Whom a monster walks behind: where they are and how fast they go.
typedef Leader = ({double x, double y, double z, double speed});

/// A monster behind you or your rival, on the very way they went.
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

  /// With you through a door.
  void through(Walker you) {
    _way.clear();
    x = you.x;
    y = you.y;
    z = you.z;
    facing = you.facing;
    speed = 0;
    hidden = true;
  }

  void advance(double dt, Leader you) {
    final last = _way.isEmpty ? (x, y, z) : _way.last;
    if (_far(last, (you.x, you.y, you.z)) > 0.05) {
      _way.add((you.x, you.y, you.z));
    }
    var left = _long() - behind;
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
      facing = long < 1.2
          ? Walker.turned(facing, math.atan2(tx - x, tz - z), dt * 10)
          : Walker.turned(facing, math.atan2(you.x - x, you.z - z), dt * 4);
      x += (tx - x) * k;
      y += (ty - y) * k;
      z += (tz - z) * k;
      gone += left;
      left = 0;
    }
    speed = dt <= 0 ? 0 : gone / dt;
    // (Room for all of it: a big one is seen again later than a small one.)
    final dx = you.x - x, dz = you.z - z;
    final room = math.max(0.7, behind - 0.15);
    if (hidden && dx * dx + dz * dz > room * room) {
      hidden = false;
      facing = math.atan2(dx, dz);
    }
  }

  double _long() {
    var sum = 0.0;
    var from = (x, y, z);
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
