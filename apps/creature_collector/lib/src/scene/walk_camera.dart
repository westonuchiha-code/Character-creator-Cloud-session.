/// The camera while you walk: behind you, turning with you, turned by the
/// player whenever they like. It comes in where a wall is in the way, looks
/// over low things and goes round where that shows more. It never goes
/// through anything, and never leaves a room.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../world/solids.dart';

/// [a] as the same angle between -pi and pi.
double wrap(double a) {
  final d = a % (2 * math.pi);
  return d > math.pi ? d - 2 * math.pi : d;
}

class WalkCamera {
  WalkCamera(this.camera);
  final Camera camera;

  /// How high on you it looks, and how far down it tilts to begin with.
  static const aim = 1.4, tilt = -0.27;

  /// The top of your head, over that.
  static const _head = 0.35;

  /// How long before you are there it makes way for a corner, seconds.
  static const _ahead = 0.4;

  /// The player's own turning: how fast with the stick all the way, how
  /// much for each point a finger is dragged, and how long it is then left
  /// alone.
  static const lookSpeed = 2.7, dragged = 0.0065, leftAlone = 1.4;

  /// How fast it comes round behind you, at a run right across the picture.
  static const comesRound = 1.5;

  late Solids _solids;

  /// The trees' branches: it keeps before them, but never nearer to you for
  /// them than [_nearest] (one may stand among them).
  Solids? _leaves;
  static const _nearest = 1.5, _offLeaves = 0.35;

  /// Half the room's width and depth (null: out of doors).
  (double, double)? _room;

  /// Which way it looks (0: along -Z), and how far up.
  double yaw = 0, pitch = tilt;
  double _back = 3.4, _far = 1, _lift = 0, _over = 0, _level = 0;
  double _sinceLook = 99;
  Vector3 _mid = Vector3.zero(), _leans = Vector3.zero();

  /// How far it is from you now, metres.
  double get distance => _back * _far;

  double _usual(double big) => (_room == null ? 3.4 : 2.9) + big;

  /// At once: behind someone at [at] turned [facing] ([before]: before them,
  /// seeing their face), or to the side of there if that shows more.
  void begin(
    Solids solids,
    (double, double)? room,
    Vector3 at,
    double facing, {
    double big = 0,
    bool before = false,
    Solids? leaves,
  }) {
    _solids = solids;
    _leaves = leaves;
    _room = room;
    pitch = tilt;
    _back = _usual(big);
    _sinceLook = 99;
    _over = _lift = _aside = 0;
    _talk = null;
    _leans = Vector3.zero();
    _round = 0;
    _level = at.y;
    _mid = at + Vector3(0, aim, 0);
    var best = -1.0, pick = 0.0;
    final behind = before ? facing : facing + math.pi;
    for (final off in const [
      0.0,
      0.35,
      -0.35,
      0.7,
      -0.7,
      1.0,
      -1.0,
      1.3,
      -1.3,
      1.6,
      -1.6,
    ]) {
      yaw = wrap(behind + off);
      final open = math.min(_open(_mid, 0), _clearOfLeaves(_mid, 0));
      var worth = open - off.abs() * 0.2;
      // (Indoors, not with a wall, a curtain or a shelf against the lens.)
      if (room != null) {
        worth -= _crowded(_mid + _away(0) * (_back * open), yaw, pitch);
      }
      if (worth > best + 1e-6) {
        best = worth;
        pick = behind + off;
      }
    }
    yaw = wrap(pick);
    follow(0, at, facing, big: big);
  }

  /// [dt] on. [speed]: how fast you go; [lookX], [lookY]: how far the
  /// player pushes the camera stick (right, up); [dragX], [dragY]: how far
  /// a finger was dragged; [big]: how much further off for the one that
  /// follows you, [other]: whom you listen to or what
  /// you look at (its middle); [round]: it is to come behind you, whichever
  /// way you go; [lean]: how far beside you it looks; [face]: it is to
  /// see your face, from a little to your right; [beast]: which way from you
  /// a big one stands that it is not to swing behind; [under]: a bank stands
  /// between you and it, to be looked down over; [wide]: the picture's
  /// width over its height; [speaks]: [other] is someone talking to you;
  /// [near]: where others stand, who are not to be in the way of that.
  void follow(
    double dt,
    Vector3 at,
    double facing, {
    double speed = 0,
    double lookX = 0,
    double lookY = 0,
    double dragX = 0,
    double dragY = 0,
    double big = 0,
    Vector3? other,
    bool round = false,
    Vector3? lean,
    bool face = false,
    double? beast,
    bool under = false,
    double wide = 1.15,
    bool speaks = false,
    List<Vector3> near = const [],
  }) {
    double ease(double rate) => 1 - math.exp(-rate * dt);
    _sinceLook = lookX != 0 || lookY != 0 || dragX != 0 || dragY != 0
        ? 0
        : _sinceLook + dt;
    yaw = wrap(yaw - lookX * lookSpeed * dt - dragX * dragged);
    pitch = (pitch + lookY * lookSpeed * 0.6 * dt - dragY * dragged * 0.8)
        .clamp(-1.1, 0.35);

    if (_sinceLook == 0) _round = 0;
    _level += (at.y - _level) * ease(8);
    var mid = Vector3(at.x, _level + aim, at.z);
    var back = _usual(big);
    if (!speaks || other == null) _talk = null;
    if (speaks && other != null && !face) {
      final had = _talk;
      if (had == null || (had.other - other).length > 0.3) {
        _talk = _between(at, other, wide, near);
      }
      final t = _talk!;
      yaw = wrap(yaw + wrap(t.yaw - yaw) * ease(3.5));
      pitch += (t.pitch - pitch) * ease(3.5);
      mid = (mid + other) * 0.5;
      back = t.back;
    } else if (face) {
      yaw = wrap(yaw + wrap(facing - 0.55 - yaw) * ease(2.5));
      pitch += (-0.12 - pitch) * ease(2.5);
      mid.y -= 0.1;
      back = 2.1;
    } else if (other != null) {
      // Over your shoulder at whoever speaks, both in the picture.
      final dx = other.x - at.x, dz = other.z - at.z;
      final apart = math.sqrt(dx * dx + dz * dz);
      if (apart > 0.3) {
        final to = math.atan2(dx, dz) + math.pi;
        // (To the side it is on already.)
        // (Less far round the further apart you are, in a narrow picture.)
        final far = math.max(_room == null ? 2.8 : 2.4, apart * 0.8 + 1.7);
        var round = 0.55;
        while (round > 0.1 &&
            apart / 2 * math.sin(round) + _half >
                (far - apart / 2 * math.cos(round)) * _across(wide)) {
          round -= 0.05;
        }
        final side = wrap(yaw - to) < 0 ? -round : round;
        yaw = wrap(yaw + wrap(to + side - yaw) * ease(3.5));
      }
      mid = (mid + other) * 0.5;
      back = math.max(_room == null ? 2.8 : 2.4, apart * 0.8 + 1.7);
    } else if (round && _sinceLook > leftAlone) {
      final off = wrap(facing + math.pi - yaw);
      yaw = wrap(yaw + off.sign * math.min(off.abs(), 2.0 * dt));
    } else if (_sinceLook > leftAlone && speed > 0.3) {
      // Round behind you, the more the further you go across the picture;
      // not at all when you come towards it.
      final off = wrap(facing + math.pi - yaw);
      var turn = math.sin(off);
      if (beast == null || off.abs() < 1.4) {
        _round = 0;
      } else if (_round == 0 && off.abs() < 2.9) {
        // (Round the side of you that is free, and then all the way.)
        final to = (beast - yaw) * off.sign % (2 * math.pi);
        if (to < off.abs() + 0.3) _round = -off.sign;
      }
      if (_round != 0) turn = _round;
      yaw = wrap(yaw + turn * comesRound * math.min(1.2, speed / 3) * dt);
    }
    // (Slowly: it is not to swing with every step beside you.)
    _leans += ((lean ?? Vector3.zero()) - _leans) * ease(1.5);
    mid += _leans;
    _back += (back - _back) * ease(3);
    _over += ((big * 0.13).clamp(0.0, 0.25) - _over) * ease(3);
    _mid = dt == 0 ? mid : _mid + (mid - _mid) * ease(other == null ? 16 : 4);
    if (other != null && !speaks) {
      // While it turns to them, you do not slip out at the side.
      final right = Vector3(math.cos(yaw), 0, -math.sin(yaw));
      final you = at - _mid;
      final deep = _back * _far - you.x * math.sin(yaw) - you.z * math.cos(yaw);
      final aside = you.dot(right);
      final over = aside.abs() + _half - math.max(0.0, deep) * _across(wide);
      if (over > 0) _mid += right * (over * aside.sign);
    }

    // Something low in the way: over it, if that helps.
    var lift = 0.0, best = _open(_mid, 0);
    // (Two who talk are seen from a place that is chosen for that.)
    if (best < 0.8 && _talk == null) {
      for (final more in const [0.2, 0.4]) {
        if (pitch - more < -0.95) break;
        final open = _open(_mid, more);
        if (open > best + 0.12) {
          best = open;
          lift = more;
        }
        if (best >= 0.95) break;
      }
    }
    // A low roof's edge before your head: down a little, to look in under it.
    if (_room == null && _talk == null && lift == 0 && !_headSeen(0)) {
      for (final less in const [-0.12, -0.24, -0.36]) {
        if (!_headSeen(less) || _open(_mid, less) < best - 0.05) continue;
        lift = less;
        break;
      }
    }
    if (under && lift < 0.35 && pitch - 0.35 > -0.95) lift = 0.35;
    // Round, where it is still close and one side is better: in time, before
    // a corner you are just coming to.
    final among = _clearOfLeaves(_mid, lift);
    final goes = Vector3(math.sin(facing), 0, math.cos(facing)) * speed;
    final soon = speed > 0.3 && _talk == null
        ? math.min(best, _open(_mid + goes * _ahead, lift))
        : best;
    if (dt > 0 &&
        (soon < 0.5 || among < 0.85) &&
        _sinceLook > leftAlone &&
        speed > 0.3) {
      final was = yaw;
      final from = soon < best ? _mid + goes * _ahead : _mid;
      double side(double by) {
        yaw = was + by;
        final open = math.min(
          math.min(_open(from, lift), _open(_mid, lift)),
          _clearOfLeaves(from, lift),
        );
        yaw = was;
        return open;
      }

      final now = math.min(soon, among) + 0.15;
      var left = side(-0.5), right = side(0.5);
      if (math.max(left, right) <= now) {
        left = side(-1);
        right = side(1);
      }
      if (math.max(left, right) > now) {
        // (The quicker the closer it would be.)
        final rate = 0.9 + 4.5 * math.max(0.0, 0.5 - soon);
        yaw = wrap(yaw + (right > left ? 1 : -1) * rate * dt);
      }
    }
    _lift = dt == 0 ? lift : _lift + (lift - _lift) * ease(5);
    final open = _open(_mid, _lift);
    _leafy = dt == 0
        ? among
        : _leafy + (among - _leafy) * ease(among < _leafy ? 8 : 2.5);
    _far = open < _far || dt == 0 ? open : _far + (open - _far) * ease(2.5);
    _far = math.min(_far, _leafy);
    // (It eases after you: where you are this moment it must see you too.)
    // (Who talk are both seen from between them.)
    final you = _talk == null ? at + Vector3(0, aim, 0) : _mid;
    var to = _mid + _away(_lift) * (_back * _far);
    if (_room != null) {
      // Away from what is right beside it.
      final by = _besides(to);
      _aside = dt == 0 ? by : _aside + (by - _aside) * ease(5);
      to += Vector3(math.cos(yaw), 0, -math.sin(yaw)) * _aside;
      // (Nor out by an open door.)
      final (w, d) = _room!;
      to
        ..x = to.x.clamp(0.1 - w, w - 0.1)
        ..z = to.z.clamp(0.1 - d, d - 0.1);
    }
    final seen = _solids.sight(you.x, you.y, you.z, to.x, to.y, to.z);
    if (seen < 1) {
      final way = to - you, length = way.length;
      to = you + way * (math.max(0.02, seen * length - 0.2) / length);
    }
    camera
      ..position = to
      ..yaw = yaw
      ..pitch = pitch - _lift - _over;
  }

  /// How far it has stepped aside (right is above 0) from a wall, a curtain or
  /// a shelf beside it.
  double _aside = 0;
  static const _beside = 0.65;

  double _besides(Vector3 from) {
    final right = Vector3(math.cos(yaw), 0, -math.sin(yaw));
    double free(double side) {
      final to = from + right * (side * _beside * 2);
      return _beside *
          2 *
          _solids.clear(from.x, from.y, from.z, to.x, to.y, to.z);
    }

    final r = free(1), l = free(-1);
    if (r >= _beside && l >= _beside) return 0;
    // (Half way between two that are both close.)
    return r < l
        ? -math.min(_beside - r, math.max(0.0, (l - r) / 2))
        : math.min(_beside - l, math.max(0.0, (r - l) / 2));
  }

  /// How much of the picture (0 to 1) something right before the lens takes up,
  /// seen from [from].
  double _crowded(Vector3 from, double yaw, double pitch, [double wide = 1.5]) {
    const close = 1.3;
    final up = math.tan(camera.fov * math.pi / 360);
    final right = Vector3(math.cos(yaw), 0, -math.sin(yaw));
    final on = Vector3(
      -math.sin(yaw) * math.cos(pitch),
      math.sin(pitch),
      -math.cos(yaw) * math.cos(pitch),
    );
    final top = right.cross(on);
    var n = 0.0;
    for (final x in const [-0.9, -0.45, 0.0, 0.45, 0.9]) {
      for (final y in const [-0.7, 0.0, 0.7]) {
        final way = on + right * (x * up * wide) + top * (y * up);
        final to = from + way * (close / way.length);
        n += 1 - _solids.clear(from.x, from.y, from.z, to.x, to.y, to.z);
      }
    }
    return n / 15;
  }

  /// From where two who talk are seen (null: nobody talks).
  ({Vector3 other, double yaw, double pitch, double back})? _talk;

  /// The best place to see you at [at] and [other], who speaks, both in the
  /// picture, neither before the other, with nothing and nobody of [near]
  /// before who speaks: over your shoulder where there is room for that.
  ({Vector3 other, double yaw, double pitch, double back}) _between(
    Vector3 at,
    Vector3 other,
    double wide,
    List<Vector3> near,
  ) {
    final you = at + Vector3(0, aim, 0);
    final mid = (you + other) * 0.5;
    final dx = other.x - at.x, dz = other.z - at.z;
    final apart = math.sqrt(dx * dx + dz * dz);
    final behind = apart < 0.05 ? yaw : math.atan2(dx, dz) + math.pi;
    final usual = math.max(_room == null ? 2.8 : 2.4, apart * 0.8 + 1.7);
    final across = math.tan(camera.fov * math.pi / 360) * math.min(wide, 1.6);
    final wasYaw = yaw, wasPitch = pitch, wasBack = _back, wasOver = _over;
    _over = 0;
    var best = double.negativeInfinity;
    var pick = (other: other, yaw: yaw, pitch: tilt, back: usual);
    for (final far in const [1.0, 1.35]) {
      for (final down in const [tilt, -0.12, -0.42, -0.6]) {
        for (final round in const [0.3, 0.55, 0.8, 1.1, 1.4, 1.75]) {
          for (final side in const [1, -1]) {
            yaw = wrap(behind + round * side);
            pitch = down;
            _back = usual * far;
            final open = _open(mid, 0);
            var eye = mid + _away(0) * (_back * open);
            final right = Vector3(math.cos(yaw), 0, -math.sin(yaw));
            if (_room != null) eye += right * _besides(eye);
            var worth =
                -0.35 * (round - 0.55).abs() -
                0.15 * wrap(yaw - wasYaw).abs() -
                0.5 * (down - tilt).abs() -
                0.4 * (far - 1);
            final on = _away(0) * -1;
            (double, double) seen(Vector3 p) {
              final to = p - eye;
              final deep = math.max(0.05, to.dot(on));
              return (to.dot(right) / deep / across, deep);
            }

            bool sees(Vector3 p) =>
                _solids.clear(eye.x, eye.y, eye.z, p.x, p.y, p.z) > 0.97;
            final (x0, d0) = seen(you);
            final (x1, d1) = seen(other);
            for (final (x, d) in [(x0, d0), (x1, d1)]) {
              worth -= 4 * math.max(0.0, x.abs() + 0.3 / d / across - 0.95);
              worth -= 3 * math.max(0.0, 1.4 - d);
            }
            // Side by side, not one before the other.
            final room = (0.27 / d0 + 0.27 / d1) / across;
            worth -= 3 * math.max(0.0, 1 - (x0 - x1).abs() / room);
            // Their face, both sides of it, and the front of them.
            for (final (by, high, costs) in const [
              (0.0, 0.1, 4.0),
              (0.16, 0.1, 2.0),
              (-0.16, 0.1, 2.0),
              (0.0, -0.25, 1.0),
            ]) {
              if (!sees(other + right * by + Vector3(0, high, 0))) {
                worth -= costs;
              }
            }
            for (final by in const [0.0, 0.16, -0.16]) {
              if (!sees(you + right * by)) worth -= 1.5;
            }
            for (final p in near) {
              final (x, d) = seen(Vector3(p.x, eye.y, p.z));
              if (d < d1 && (x - x1).abs() < (0.27 / d + 0.2 / d1) / across) {
                worth -= 3;
              }
            }
            worth -= 2 * _crowded(eye, yaw, pitch, math.min(wide, 1.6));
            if (worth > best) {
              best = worth;
              pick = (other: other, yaw: yaw, pitch: down, back: usual * far);
            }
          }
        }
      }
    }
    yaw = wasYaw;
    pitch = wasPitch;
    _back = wasBack;
    _over = wasOver;
    return pick;
  }

  /// Which way it is going round you to keep clear of a big one (0: it is not).
  double _round = 0;

  /// Half of what you take up in the picture's width, and how much of it is to
  /// each side for each metre away.
  static const _half = 0.35;
  double _across(double wide) =>
      math.tan(camera.fov * math.pi / 360) * math.min(wide, 1.15);

  /// The way from you to the camera, tilted [lift] further down.
  Vector3 _away(double lift) {
    final p = pitch - lift - _over;
    return Vector3(
      math.sin(yaw) * math.cos(p),
      -math.sin(p),
      math.cos(yaw) * math.cos(p),
    );
  }

  /// How much of the way from [from] to the camera's place is clear for all
  /// of it, not only its middle (0 to 1).
  double _open(Vector3 from, double lift) {
    const room = 0.2;
    final on = _away(lift);
    final right = Vector3(math.cos(yaw), 0, -math.sin(yaw));
    final up = on.cross(right);
    var far = _back + room;
    if (_room case (final w, final d)) {
      // (Not out through an open door.)
      if (on.x.abs() > 1e-6) {
        far = math.min(far, (w - from.x * on.x.sign) / on.x.abs());
      }
      if (on.z.abs() > 1e-6) {
        far = math.min(far, (d - from.z * on.z.sign) / on.z.abs());
      }
      far = math.max(far, 0.05);
    }
    var open = 1.0;
    for (final (a, b) in const [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]) {
      final to = from + on * far + right * (a * room) + up * (b * room);
      open = math.min(
        open,
        _solids.sight(from.x, from.y, from.z, to.x, to.y, to.z),
      );
    }
    return ((open * far - room) / _back).clamp(0.03, 1.0);
  }

  /// Whether the top of your head is seen from there.
  bool _headSeen(double lift) {
    final to = _mid + _away(lift) * (_back * _far);
    return _solids.sight(_mid.x, _mid.y + _head, _mid.z, to.x, to.y, to.z) == 1;
  }

  /// The same for branches, or how near it goes for them if they are nearer.
  double _clearOfLeaves(Vector3 from, double lift) {
    final leaves = _leaves;
    if (leaves == null || _back <= _nearest) return 1;
    final on = _away(lift);
    final right = Vector3(math.cos(yaw), 0, -math.sin(yaw));
    final up = on.cross(right), far = _back + _offLeaves;
    var free = 1.0;
    for (final (a, b) in const [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]) {
      final to =
          from + on * far + right * (a * _offLeaves) + up * (b * _offLeaves);
      free = math.min(
        free,
        leaves.clear(from.x, from.y, from.z, to.x, to.y, to.z),
      );
    }
    return math.max(_nearest, free * far - _offLeaves) / _back;
  }

  /// How near it is for the branches' sake: it eases in for them, and looks
  /// for a side without them, where a wall stops it at once.
  double _leafy = 1;
}
