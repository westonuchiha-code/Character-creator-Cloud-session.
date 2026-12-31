/// Moving platforms underfoot in walk mode ([WalkPlatform]): where each
/// is now, whether someone at a spot is on it or has it in their way, and
/// where it carries them.
library;

import 'dart:math' as math;

import 'design.dart';
import 'platform_fit.dart';
import 'platform_motion.dart';
import 'platforms.dart';
import 'rules.dart';

/// One moving platform of a walked room, as it is now.
class WalkPlatform {
  WalkPlatform._(this.id, this._p, this._m, this._state, this._at)
    : now = platformAt(_m, _state, 0, false);

  /// Those of [d]; [from]: the same room's before something in it changed
  /// (they go on from where they are).
  static List<WalkPlatform> of(
    RoomDesign d, [
    List<WalkPlatform> from = const [],
  ]) => [
    for (final o in d.objects)
      if (o.platform case final p?)
        () {
          final m = platformMotionIn(d, o)!;
          final was = from.where((w) => w.id == o.id && w._p == p).firstOrNull;
          final s = was?._state ?? PlatformState(m);
          s.on = m.on;
          return WalkPlatform._(o.id, p, m, s, objectPlacement(d, o));
        }(),
  ];

  final String id;
  final RoomPlatform _p;
  final PlatformMotion _m;
  final PlatformState _state;
  final (double, double, double, double) _at;

  /// Where it is and what it does this moment.
  PlatformNow now;

  /// How far past its edge still counts as on it: the gap between it and
  /// the floor (or the next one) is no gap to a foot.
  static const _lip = 0.015;

  /// How high its top is now, and its underside (room space, metres; a
  /// spring's as it is squashed).
  double get top => _at.$2 + _p.top + now.offset.$2 - 0.12 * now.squash;
  double get under => top - _p.thick;

  /// Room-space ([x], [z]) in its object's space.
  (double, double) _in(double x, double z) {
    final c = math.cos(_at.$4), s = math.sin(_at.$4);
    final dx = x - _at.$1, dz = z - _at.$3;
    return (dx * c - dz * s, dx * s + dz * c);
  }

  /// Whether ([x], [z]) is over or under it, there to be stood on.
  bool covers(double x, double z) {
    if (!now.solid) return false;
    final (ox, oz) = _in(x, z);
    final c = math.cos(now.turn), s = math.sin(now.turn);
    final dx = ox - now.offset.$1, dz = oz - now.offset.$3;
    final lx = dx * c - dz * s, lz = dx * s + dz * c;
    final (w, _, d) = _p.size;
    if (_p.round) return math.sqrt(lx * lx + lz * lz) <= w / 2 + _lip;
    return lx.abs() <= w / 2 + _lip && lz.abs() <= d / 2 + _lip;
  }

  /// Whether ([x], [z]) is in one of its frame's two posts.
  bool post(double x, double z) {
    if (!_p.hung || _p.ceiling) return false;
    final (lx, lz) = _in(x, z);
    return lx.abs() < 0.25 && (lz.abs() - (_p.depth * 0.25 - 0.08)).abs() < 0.1;
  }

  /// Moves it on by [dt] seconds, [ridden] or not.
  void step(double dt, bool ridden) => now = platformAt(_m, _state, dt, ridden);

  /// Where someone who stood on it at ([x], [z]) before this moment's
  /// [step] is now, and how far it turned them.
  (double, double, double) carry(double x, double z) {
    final (ox, oz) = _in(x, z);
    final (nx, _, nz) = now.carry((ox, 0, oz));
    final c = math.cos(_at.$4), s = math.sin(_at.$4);
    return (_at.$1 + nx * c + nz * s, _at.$3 - nx * s + nz * c, now.turned);
  }
}

/// Where the platforms leave someone after a moment ([WalkMap.carried]).
class WalkCarry {
  const WalkCarry(
    this.x,
    this.z,
    this.y, {
    this.turned = 0,
    this.launch = 0,
    this.fell = false,
  });
  final double x, z, y;

  /// How far they were turned with it (radians about +y), and how high a
  /// spring threw them this moment (metres; 0: none did).
  final double turned, launch;

  /// What they stood on is gone from under them, over a drop.
  final bool fell;
}
