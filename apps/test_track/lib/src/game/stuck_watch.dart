/// Notices a car that cannot go on by itself, for [DriveSession] to put
/// back on the road: one lying on its side or roof, hung up with its
/// wheels off the ground, or off the road where neither its engine nor
/// its brake pedal (backing up) moves it.
///
/// It is judged by getting nowhere, not by its speed: a car that rolls,
/// falls, slides or is worked free is soon somewhere else, one that
/// only shakes where it lies is not. Nor is one that creeps along with
/// its wheels spinning: off the road with a pedal down, it must get a
/// few metres on in a few seconds.
library;

import '../sim/car_body.dart';
import '../sim/vec.dart';

class StuckWatch {
  StuckWatch({this.after = 2});

  /// THE setting: how long it lies still before it is put back, seconds
  /// (0: never by itself).
  double after;

  /// Lying still: within this many metres, and turned by less than this
  /// (the cosine of about 25 degrees).
  static const _near = 0.4, _turned = 0.9;

  /// Creeping: with a pedal down off the road, less than this many metres
  /// from where it was in [_creeps] times [after].
  static const _far = 3.0, _creeps = 1.75;

  Vec3? _from;
  double _creep = 0;
  int _creepWay = 0, _turns = 0;

  Vec3? _at;
  Vec3 _up = Vec3.unitY, _forward = Vec3.unitZ;
  double _still = 0;

  /// The way the player tries to drive it out (1 on, -1 back, 0 not at
  /// all), and whether the other way was tried from here too.
  int _way = 0;
  bool _bothWays = false;

  /// It was put somewhere, or has moved: it starts again.
  void clear() {
    _from = null;
    _creep = 0;
    _lying();
  }

  void _lying() {
    _at = null;
    _still = 0;
    _way = 0;
    _bothWays = false;
  }

  /// [dt] seconds on: whether [car] has been stuck for [after] seconds.
  /// [offRoad]: none of its wheels stands on a road (asked only of a car
  /// on its wheels that the player tries to drive).
  bool step(CarBody car, double dt, bool Function() offRoad) {
    if (after <= 0) return false;
    final c = car.controls;
    // (Tried in earnest: some gas alone may not pull away on grass.)
    final on = c.throttle > 0.7, back = c.brake > 0.7;
    // (Both pedals, or the handbrake: held where it is on purpose.)
    final held = c.handbrake > 0.5 || (c.throttle > 0.1 && c.brake > 0.1);
    final way = held || on == back ? 0 : (on ? 1 : -1);
    if (_creeping(car, dt, way, offRoad)) return true;
    final at = _at;
    if (at == null ||
        car.origin.distanceTo(at) > _near ||
        car.up.dot(_up) < _turned ||
        car.forward.dot(_forward) < _turned) {
      _lying();
      _at = car.origin;
      _up = car.up;
      _forward = car.forward;
      return false;
    }
    // Lying there, whatever the player does; on its wheels only while
    // the player tries.
    final lies = car.up.y < 0.5 || car.wheelsOnGround <= 1;
    if (!lies && (way == 0 || !offRoad())) {
      _still = 0;
      _way = 0;
      return false;
    }
    if (!lies && way != _way) {
      // (Trying the other way: as long again for that, once.)
      if (_way != 0 && !_bothWays) {
        _bothWays = true;
        _still = 0;
      }
      _way = way;
    }
    return (_still += dt) >= after;
  }

  /// Off the road, a pedal held down, and hardly moving on. (It may hop
  /// as it does: a car that falls or jumps is soon out of [_far].)
  bool _creeping(CarBody car, double dt, int way, bool Function() offRoad) {
    final from = _from;
    if (way == 0 ||
        from == null ||
        car.origin.distanceTo(from) > _far ||
        !offRoad()) {
      _from = car.origin;
      _creep = 0;
      _creepWay = way;
      _turns = 0;
      return false;
    }
    // (To and fro, turning round or rocking free: as long again, twice.)
    if (way != _creepWay) {
      _creepWay = way;
      if (++_turns <= 2) _creep = 0;
    }
    return (_creep += dt) >= after * _creeps;
  }
}
