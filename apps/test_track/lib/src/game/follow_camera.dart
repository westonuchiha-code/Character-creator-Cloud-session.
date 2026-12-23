/// The camera behind the car. It keeps its own steady height and level
/// while the car bounces, leans and dives in front of it; turns after
/// the way the car is going, so a drift shows the car's side; falls back
/// and widens with speed; drops with a hard landing; and never goes
/// through the ground, a wall or a bridge.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../sim/car_body.dart';
import '../sim/ground.dart';
import '../sim/vec.dart';

class FollowCamera extends CameraRig {
  FollowCamera(this.ground);

  final DriveGround ground;

  @override
  final camera = Camera(fov: _fov, near: 0.15);

  // The numbers of its feel.
  /// Metres behind the car standing still, and how much further at
  /// [_fast] m/s; its height over the car's wheels.
  static const _distance = 5.0, _further = 1.3, _height = 2.0;
  static const _fast = 32.0;

  /// The view's height in degrees, and how much wider at [_fast].
  static const _fov = 52.0, _wider = 16.0;

  /// How quickly (1/s) it turns after the car, and rises and sinks after
  /// it on the ground and in the air.
  static const _turnRate = 4.6, _riseRate = 7.0, _airRiseRate = 4.0;

  /// How much of a slide's angle it turns toward where the car is going.
  static const _slideShare = 0.7;

  /// How near it may come to anything solid, metres.
  static const clearance = 0.3;

  /// How far it swings round the car as the player looks (radians), up
  /// and down (metres), and how quickly (1/s).
  static const _lookRound = 2.4, _lookUp = 1.7, _lookRate = 9.0;

  /// Where the player looks: 1 all the way to the right, up, and behind.
  double lookX = 0, lookY = 0;
  bool lookBehind = false;
  double _look = 0, _raise = 0;

  double? _yaw;
  double _y = 0, _tilt = 0;
  double _speed = 0, _slide = 0;
  double _free = 1;
  double _dip = 0, _dipSpeed = 0;
  double _air = 0, _fall = 0;
  final _hit = GroundHit();
  final _wall = WallHit();

  /// How much of its distance it has free (1: nothing in the way).
  double get free => _free;

  /// Straight behind the car, at rest (after a reset).
  void snap() => _yaw = null;

  /// Follows [car] drawn at [at], turned [turned], [dt] seconds after
  /// the last time.
  void follow(CarBody car, Vec3 at, Quat turned, double dt) {
    final v = car.velocity;
    final level = math.sqrt(v.x * v.x + v.z * v.z);
    double ease(double rate) => 1 - math.exp(-dt * rate);

    final first = _yaw == null;
    if (first) {
      _y = at.y;
      _speed = level;
      _slide = 0;
      _free = 1;
      _dip = _dipSpeed = 0;
      _air = _fall = 0;
      _tilt = 0;
      _look = _raise = 0;
    }
    _slide += ((car.reversing ? 0 : car.slideAngle) - _slide) * ease(6);
    final want = turned.yaw + _slide * _slideShare;
    final yaw = first
        ? want
        : wrapAngle(_yaw! + wrapAngle(want - _yaw!) * ease(_turnRate));
    _yaw = yaw;

    // Speed: it is left behind a little as the car pulls away, and
    // closes up under braking.
    final pull = (level - _speed).clamp(-6.0, 6.0) * 0.12;
    _speed += (level - _speed) * ease(2.2);
    final fast = (_speed / _fast).clamp(0.0, 1.2);
    final back = _distance + _further * fast + pull;

    // Height: its own, slow enough that the car's bounce shows.
    final flying = car.airborne && car.airTime > 0.08;
    _y += (at.y - _y) * ease(flying ? _airRiseRate : _riseRate);
    _y = _y.clamp(at.y - 1.6, at.y + 1.6);

    // A landing: a dip as deep as the fall was hard.
    if (car.airborne) {
      _air = car.airTime;
      _fall = math.max(0, -v.y);
    } else if (_air > 0) {
      if (_air > 0.15) _dipSpeed -= math.min(3.2, _fall * 0.55);
      _air = _fall = 0;
    }
    for (var left = dt; left > 0; left -= 1 / 120) {
      final h = math.min(left, 1 / 120);
      _dipSpeed += (-170 * _dip - 13 * _dipSpeed) * h;
      _dip += _dipSpeed * h;
    }

    // Uphill and downhill it looks along the road.
    final climb = level > 3 ? math.atan2(v.y, level).clamp(-0.35, 0.35) : 0.0;
    _tilt += ((flying ? 0.0 : climb) - _tilt) * ease(2.5);

    // Looking round swings it round the car, the other way; looking
    // behind is at once.
    _look += (-lookX * _lookRound - _look) * ease(_lookRate);
    _raise += (lookY * _lookUp - _raise) * ease(_lookRate);
    final facing = yaw + _look + (lookBehind ? math.pi : 0);
    final f = Vec3(math.sin(facing), 0, math.cos(facing));
    final pivot = Vec3(at.x, _y + car.spec.height * 0.55 + 0.45, at.z);
    final high =
        _height + (car.spec.height - 1.4) * 0.55 - _tilt * back * 0.8 - _raise;
    final eye = Vec3(at.x, _y, at.z) - f * back + Vec3(0, high + _dip * 0.8, 0);
    final open = _open(pivot, eye);
    // (In at once, out again gently.)
    _free = open < _free ? open : _free + (open - _free) * ease(3);
    final p = _overGround(pivot + (eye - pivot) * _free);

    final look =
        Vec3(at.x, _y * 0.55 + at.y * 0.45, at.z) +
        f * (2.4 + 1.6 * fast) +
        Vec3(0, car.spec.height * 0.62 + _tilt * 2.4 + _raise * 0.4, 0);
    final d = look - p;
    camera
      ..position = Vector3(p.x, p.y, p.z)
      // (Yaw 0 looks along -Z.)
      ..yaw = math.atan2(-d.x, -d.z)
      ..pitch = math.atan2(d.y, math.sqrt(d.x * d.x + d.z * d.z))
      ..fov = _fov + _wider * fast;
  }

  /// How much of the way from [from] (over the car) to [to] is clear
  /// (0..1): walked in short steps, each asked for walls, the undersides
  /// of bridges and ground coming between.
  double _open(Vec3 from, Vec3 to) {
    const steps = 20;
    var last = from;
    for (var i = 1; i <= steps; i++) {
      final p = from + (to - from) * (i / steps);
      _wall.depth = 0;
      final low = math.min(p.y, last.y) - clearance * 0.5;
      if (ground.deepestWall(
        last.x,
        last.z,
        p.x,
        p.z,
        clearance,
        low,
        math.max(p.y, last.y) + clearance * 0.5,
        0,
        0,
        _wall,
      )) {
        return math.max(0.12, (i - 1) / steps);
      }
      // A deck between this step and the last, or just over it.
      if (ground.ceilingAbove(p.x, p.z, last.y - 0.05, _hit) &&
          _hit.y < p.y + clearance) {
        return math.max(0.12, (i - 1) / steps);
      }
      last = p;
    }
    return 1;
  }

  /// [p] lifted clear of the ground under it (never up through a deck).
  Vec3 _overGround(Vec3 p) {
    if (!ground.surfaceBelow(p.x, p.z, p.y + 1.2, _hit)) return p;
    var y = math.max(p.y, _hit.y + 0.55);
    if (ground.ceilingAbove(p.x, p.z, _hit.y + 0.6, _hit)) {
      y = math.min(y, _hit.y - clearance);
    }
    return Vec3(p.x, y, p.z);
  }

  // The player drives; the camera only follows.
  @override
  void drag(double dx, double dy) {}

  @override
  void zoom(double factor) {}

  @override
  void move(double forward, double strafe, double dt) {}
}
