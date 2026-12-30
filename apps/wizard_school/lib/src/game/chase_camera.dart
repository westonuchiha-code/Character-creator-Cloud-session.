/// The camera behind her. The player turns it; where the tuning says so
/// ([Tuning.cameraFollow]) it also eases round behind where she runs,
/// and gives way to the player at once. It keeps level while she jumps, follows her up
/// once she has landed higher and down as soon as she drops away, moves
/// in when a wall is in the way and looks over low things.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../feel/tuning.dart';
import '../sim/hero.dart' show wrap;
import '../sim/solids.dart';

class ChaseCamera extends CameraRig {
  ChaseCamera(this.solids, {this.tuning = const Tuning()})
    : pitch = tuning.cameraPitch,
      camera = Camera(fov: tuning.cameraFov, near: 0.08);

  final Solids solids;
  final Tuning tuning;

  @override
  final Camera camera;

  /// Which way it looks (0: along -Z), and how far down.
  double yaw = 0, pitch;

  /// The ground's height it keeps to.
  double _level = 0;
  double _far = 1, _lift = 0;
  double? _swingTo;

  // A place it is held at while two people talk, and how much of the way
  // there it is.
  (Vector3, double, double)? _shot;
  bool _held = false;
  double _toShot = 0;

  /// Goes to [from], looking at [at], until [release].
  void hold(Vector3 from, Vector3 at) {
    final d = at - from;
    _shot = (
      from,
      math.atan2(-d.x, -d.z),
      math.atan2(d.y, math.sqrt(d.x * d.x + d.z * d.z)),
    );
    _held = true;
  }

  /// Back behind her.
  void release() => _held = false;

  /// How far it is from her now, metres.
  double get distance => _back0 * _far;

  /// How far back it stays with nothing in the way: further at a sprint.
  double get _back0 => tuning.cameraBack + tuning.sprintBack * _stretch;

  /// How much of the sprint's wider, further view it has (0..1).
  double _stretch = 0;

  /// How long ago the player last turned it, and how fast it is turning
  /// by itself (radians a second).
  double _handsOff = 100, _turning = 0;

  /// How fast it turns by itself when she runs at [off] (radians) from
  /// straight away from it: most when she runs across the view, nothing
  /// when she runs away from it or toward it.
  double _eases(double off) {
    final a = off.abs();
    // (Toward the camera, from 100 degrees less and from 150 none: it
    // does not swing round a player who runs back at it.)
    final u = ((a - 1.75) / 0.87).clamp(0.0, 1.0);
    return math.sin(off) * (1 - u * u * (3 - 2 * u));
  }

  // What the engine's view hands on: a drag, the touch stick, the keys.
  double _dragX = 0, _dragY = 0, stickX = 0, stickY = 0;

  @override
  void drag(double dx, double dy) {
    _dragX += dx;
    _dragY += dy;
  }

  @override
  void zoom(double factor) {}

  @override
  void move(double forward, double strafe, double dt) {
    stickX = strafe;
    stickY = forward;
  }

  /// The stick and keys heard since last asked.
  (double, double) takeStick() {
    final s = (stickX, stickY);
    stickX = stickY = 0;
    return s;
  }

  /// Swings round behind her (she faces [facing]).
  void behind(double facing) => _swingTo = wrap(facing + math.pi);

  /// At once: behind her at ([x], [y], [z]).
  void snap(double x, double y, double z, double facing) {
    yaw = wrap(facing + math.pi);
    pitch = tuning.cameraPitch;
    _swingTo = null;
    _level = y;
    _far = 1;
    _lift = 0;
    _held = false;
    _toShot = 0;
    _stretch = _turning = 0;
    _handsOff = 100;
    follow(x, y, z, grounded: true, dt: 0);
  }

  /// Follows her feet at ([x], [y], [z]). [lookX], [lookY]: how far the
  /// player pushes the camera stick (right, up).
  void follow(
    double x,
    double y,
    double z, {
    required bool grounded,
    required double dt,
    double lookX = 0,
    double lookY = 0,
    double vx = 0,
    double vz = 0,
    double sprint = 0,
  }) {
    final t = tuning;
    double ease(double rate) => 1 - math.exp(-rate * dt);
    if (lookX != 0 || _dragX != 0) _swingTo = null;
    // The player's hand on it: it is theirs, and for a while after.
    final theirs = lookX != 0 || lookY != 0 || _dragX != 0 || _dragY != 0;
    _handsOff = theirs ? 0 : _handsOff + dt;
    var turn = 0.0;
    if (t.cameraFollow > 0 &&
        !theirs &&
        !_held &&
        _swingTo == null &&
        _handsOff >= t.cameraWait) {
      final v = math.sqrt(vx * vx + vz * vz);
      if (v > 0.8) {
        final off = wrap(math.atan2(vx, vz) + math.pi - yaw);
        turn =
            t.cameraFollow *
            _eases(off) *
            math.min(1, v / t.runSpeed) *
            // (Something between them: sooner round to where it is not.)
            (1 + (1 - _far).clamp(0.0, 0.5) / 0.5) *
            // (Gently in again after the wait.)
            math.min(1, (_handsOff - t.cameraWait) / 0.5);
      }
    }
    // (Never a jerk: it gathers its turning and lets it go; the player's
    // hand stops it dead.)
    _turning = theirs ? 0 : _turning + (turn - _turning) * ease(6);
    yaw = wrap(yaw + _turning * dt);
    _stretch += (sprint.clamp(0.0, 1.0) - _stretch) * ease(2.5);
    final back = _back0;
    camera.fov = t.cameraFov + t.sprintFov * _stretch;
    yaw = wrap(yaw - lookX * t.lookSpeed * dt - _dragX * 0.0065);
    pitch = (pitch + lookY * t.lookSpeed * 0.7 * dt - _dragY * 0.005).clamp(
      -1.1,
      0.45,
    );
    _dragX = _dragY = 0;
    if (_swingTo case final double to) {
      yaw = wrap(yaw + wrap(to - yaw) * ease(3 / t.cameraBehindTime));
      if (wrap(to - yaw).abs() < 0.01) _swingTo = null;
    }

    // Its height: hers on the ground; in the air it waits.
    if (grounded) {
      _level += (y - _level) * ease(t.cameraRise);
    } else if (y < _level - t.cameraDropBelow) {
      _level += (y + t.cameraDropBelow - _level) * ease(10);
    } else if (y > _level + t.cameraJumpRoom) {
      _level += (y - t.cameraJumpRoom - _level) * ease(10);
    }
    // Whatever she does, the tip of her hat stays in the picture.
    final sees =
        t.cameraAim -
        math.sin(pitch) * back +
        math.cos(pitch) * back * math.tan(pitch + camera.fov * math.pi / 360);
    _level = math.max(_level, y + t.hatTip - sees);

    // It looks at [aim], and must have a clear line to [her] herself: just
    // up on a block, the aim may still be down inside it.
    final aim = Vector3(x, _level + t.cameraAim, z);
    final her = Vector3(x, y + t.cameraAim, z);
    // (Something low in the way: look over it, if that helps.)
    var lift = 0.0, best = _open(her, aim, 0);
    if (best < 0.75) {
      for (final more in const [0.25, 0.5]) {
        if (pitch - more < -1.2) break;
        final open = _open(her, aim, more);
        if (open > best + 0.2) {
          best = open;
          lift = more;
        }
        if (best >= 0.95) break;
      }
    }
    _lift = dt == 0 ? lift : _lift + (lift - _lift) * ease(6);
    final open = _open(her, aim, _lift);
    // (Where she will be in a moment: a corner she is about to put
    // between them brings it in ahead, gently, and not at a jerk.)
    var soon = open;
    if (t.cameraFollow > 0 && dt > 0) {
      for (final ahead in const [0.15, 0.3, 0.45, 0.6]) {
        final by = Vector3(vx * ahead, 0, vz * ahead);
        soon = math.min(soon, _open(her + by, aim + by, _lift));
      }
    }
    _far = open < _far || dt == 0
        ? open
        : soon < _far
        ? _far + (soon - _far) * ease(6)
        : _far + (open - _far) * ease(t.cameraOut);
    camera
      ..position = her + (aim + _back(_lift) * back - her) * _far
      ..yaw = yaw
      ..pitch = pitch - _lift;
    _toShot = (_toShot + (_held ? dt : -dt) / 0.45).clamp(0, 1);
    if (_shot case (final from, final toYaw, final toPitch) when _toShot > 0) {
      final k = _toShot * _toShot * (3 - 2 * _toShot);
      camera
        ..position = camera.position + (from - camera.position) * k
        ..yaw = wrap(camera.yaw + wrap(toYaw - camera.yaw) * k)
        ..pitch = camera.pitch + (toPitch - camera.pitch) * k;
    }
  }

  /// From her toward the camera, tilted [lift] further down.
  Vector3 _back(double lift) {
    final p = pitch - lift;
    return Vector3(
      math.sin(yaw) * math.cos(p),
      -math.sin(p),
      math.cos(yaw) * math.cos(p),
    );
  }

  /// How much of the way from [her] to the camera's place behind [aim] is
  /// clear for the whole camera, not only its middle (0..1).
  double _open(Vector3 her, Vector3 aim, double lift) {
    const room = 0.22;
    final way = aim + _back(lift) * _back0 - her;
    final length = way.length;
    final on = way * (1 / length);
    final right = Vector3(math.cos(yaw), 0, -math.sin(yaw));
    final up = on.cross(right);
    final far = length + room;
    var open = 1.0;
    for (final (a, b) in const [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]) {
      final to = her + on * far + right * (a * room) + up * (b * room);
      // (Starting at her middle and spreading out: beside a wall her own
      // place is always clear.)
      open = math.min(
        open,
        solids.clear(her.x, her.y, her.z, to.x, to.y, to.z),
      );
    }
    return math.max(0.02, (open * far - room) / length);
  }
}
