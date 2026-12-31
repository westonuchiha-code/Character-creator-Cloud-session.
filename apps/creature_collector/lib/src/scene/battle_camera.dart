/// The camera of a fight: further back, always moving a little, cutting
/// from one angle to another. Every shot is worked out for the two
/// monsters there are and the place they are in: both whole in the
/// picture, no box of the screen over either, nothing between them and
/// the camera, and the camera never in a wall.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../battle/battle.dart' show Side;
import '../world/solids.dart';

/// A part of the picture, each side 0 to 1 from its top left.
typedef Part = ({double left, double top, double right, double bottom});

/// Room for one of them: where it stands and how big it is.
class Body {
  Body(this.foot, double wide, double high, double long)
    // (A little more than its size: it lifts its arms and its tail.)
    : round = math.max(wide, long) * 0.55,
      high = high * 1.15;
  final Vector3 foot;
  final double round, high;
  Vector3 get middle => foot + Vector3(0, high * 0.5, 0);
}

/// A way of looking. Angles in degrees: [from] to [to] round the middle of
/// the fight, 0 from behind the one it is about, 180 from behind the other;
/// [high] to [highTo] over the ground.
class Shot {
  const Shot(this.from, this.to, this.high, this.highTo, this.lasts);
  final double from, to, high, highTo, lasts;

  /// While the player thinks: one after the other.
  static const waiting = [
    Shot(38, 22, 16, 14, 7),
    Shot(72, 112, 12, 13, 8),
    Shot(-30, -58, 32, 24, 7),
    Shot(150, 128, 14, 17, 7),
    Shot(-104, -72, 11, 14, 8),
    Shot(24, 56, 42, 36, 7),
  ];

  /// As it begins: down and round from high up.
  static const opening = Shot(165, 40, 38, 16, 4.5);

  /// Behind whoever does something; from the side as it lands; from in
  /// front of whoever something happens to; round the one that falls.
  static const start = Shot(26, 38, 12, 12, 4);
  static const lands = Shot(102, 84, 10, 11, 4);
  static const happens = Shot(146, 132, 13, 14, 5);
  static const falls = Shot(150, 112, 12, 22, 5);
}

/// A shot worked out.
class _Taken {
  _Taken(this.shot, this.turn, this.arc, this.far, this.sx, this.sy);
  final Shot shot;

  /// Radians: where it begins round the fight and how far it goes.
  final double turn, arc;
  final double far, sx, sy;
  double gone = 0;
}

typedef Pose = ({Vector3 eye, double yaw, double pitch, double fov});

class BattleCamera {
  BattleCamera(this.solids);

  /// What the camera must keep out of (null: open ground, flat at 0).
  final Solids? solids;

  late Body mine, theirs;
  double _aspect = 1.15;
  List<Part> _boxes = const [];

  _Taken? _now;
  Side _about = Side.mine;
  Shot _asked = Shot.opening;
  int _next = 0, _count = 0;

  /// Gliding on from here instead of cutting (null: not).
  Pose? _was;
  double _glide = 1;

  /// How much had to be let go for the shot there is (0: nothing).
  int gaveUp = 0;

  void begin(Body mine, Body theirs) {
    this.mine = mine;
    this.theirs = theirs;
    if (solids case final s?) _rough ??= _Rough(s, _middle);
    _now = null;
    _next = 0;
    _count = 0;
    take(Shot.opening);
  }

  /// The picture's shape and the boxes that stand on it.
  void frame(double aspect, List<Part> boxes) {
    if (aspect == _aspect && _same(boxes)) return;
    _aspect = aspect;
    _boxes = boxes;
    if (_now != null) take(_asked, about: _about);
  }

  bool _same(List<Part> b) {
    if (b.length != _boxes.length) return false;
    for (var i = 0; i < b.length; i++) {
      if (b[i] != _boxes[i]) return false;
    }
    return true;
  }

  /// The next of the waiting shots.
  void wait() {
    take(Shot.waiting[_next++ % Shot.waiting.length]);
  }

  void take(Shot shot, {Side about = Side.mine}) {
    final before = _now == null ? null : pose;
    final found = _find(shot, about);
    _about = about;
    _asked = shot;
    _now = found;
    _count++;
    // Hardly another angle: over to it, no cut.
    if (before != null) {
      final now = _poseOf(found, 0);
      var d = (now.yaw - before.yaw) % (2 * math.pi);
      if (d > math.pi) d -= 2 * math.pi;
      final near = d.abs() < 0.5 && (now.eye - before.eye).length < 1.5;
      _was = near ? before : null;
      _glide = near ? 0 : 1;
    }
  }

  void advance(double dt, {required bool waiting}) {
    final t = _now!;
    t.gone += dt;
    _glide = math.min(1, _glide + dt / 0.7);
    if (t.gone > t.shot.lasts + (waiting ? 0 : 3)) wait();
  }

  Pose get pose {
    final t = _now!;
    final p = _poseOf(t, math.min(1, t.gone / t.shot.lasts));
    final w = _was;
    if (w == null || _glide >= 1) return p;
    final k = _glide * _glide * (3 - 2 * _glide);
    var d = (p.yaw - w.yaw) % (2 * math.pi);
    if (d > math.pi) d -= 2 * math.pi;
    return (
      eye: w.eye + (p.eye - w.eye) * k,
      yaw: w.yaw + d * k,
      pitch: w.pitch + (p.pitch - w.pitch) * k,
      fov: p.fov,
    );
  }

  /// Up and down; a narrow picture sees as much across as a square one.
  double get _fov =>
      2 * math.atan(math.tan(math.pi / 9) / math.min(1, _aspect));

  static final _up = Vector3(0, 0.3, 0);
  Vector3 get _middle => (mine.middle + theirs.middle) * 0.5;

  Pose _poseOf(_Taken t, double k) {
    final round = t.turn + t.arc * k;
    final up =
        (t.shot.high + (t.shot.highTo - t.shot.high) * k) * math.pi / 180;
    final tan = math.tan(_fov / 2);
    final out = Vector3(
      math.sin(round) * math.cos(up),
      math.sin(up),
      math.cos(round) * math.cos(up),
    );
    final right = Vector3(math.cos(round), 0, -math.sin(round));
    final over = out.cross(right);
    final aim =
        _middle +
        right * (t.sx * t.far * tan * _aspect) +
        over * (t.sy * t.far * tan);
    return (
      eye: aim + out * t.far,
      yaw: round,
      pitch: -up,
      fov: _fov * 180 / math.pi,
    );
  }

  _Taken _find(Shot shot, Side about) {
    final from = about == Side.mine ? mine.foot : theirs.foot;
    final to = about == Side.mine ? theirs.foot : mine.foot;
    final behind = math.atan2(from.x - to.x, from.z - to.z);
    const deg = math.pi / 180;
    // (Now from the one side, now from the other.)
    final side = shot == Shot.opening || _count.isEven ? 1.0 : -1.0;
    for (gaveUp = 0; gaveUp < 3; gaveUp++) {
      // This one, or lower down (a ceiling, a lamp), or any other.
      final low = Shot(
        shot.from,
        shot.to,
        math.min(shot.high, 18),
        math.min(shot.highTo, 14),
        shot.lasts,
      );
      for (final of in [shot, low, ...Shot.waiting]) {
        for (final arc in const [1.0, 0.5, 0.15]) {
          for (final m in [side, -side]) {
            // Of the angles about it, the one it can be seen nearest from.
            _Taken? best;
            var least = double.infinity;
            for (final off in const [0.0, 12.0, -12.0, 26.0, -26.0]) {
              final turn = behind + m * (of.from + off) * deg;
              final way = m * (of.to - of.from) * arc * deg;
              final worse = 1 + off.abs() * 0.006;
              final t = _fit(of, turn, way, least / worse);
              if (t == null) continue;
              best = t;
              least = t.far * worse;
            }
            if (best != null) return best;
          }
        }
      }
    }
    // (Nowhere to stand at all: over the first angle, close.)
    return _Taken(shot, behind + side * shot.from * deg, 0, 2, 0, -0.2);
  }

  _Taken? _fit(Shot shot, double turn, double arc, double most) {
    final size = math.max(
      math.max(mine.round, theirs.round) * 2,
      math.max(mine.high, theirs.high),
    );
    final apart = (mine.foot - theirs.foot).length + size;
    final steps = math.max(2, (arc.abs() / 0.2).ceil());
    // (Whether one stands before the other hardly changes with how far off
    // it is seen from: such an angle is no use at all.)
    for (var i = 0; i <= steps; i++) {
      final p = _poseOf(_Taken(shot, turn, arc, apart * 2.5, 0, 0), i / steps);
      final a = seen(p, mine), b = seen(p, theirs);
      if (a == null || b == null || _hides(a, b) > _mayHide(gaveUp) * 1.3) {
        return null;
      }
    }
    var blocked = 0;
    for (var far = apart * 0.8; far < math.min(most, apart * 5); far *= 1.07) {
      // Too near still, or through a wall already?
      var near = false;
      for (final k in const [0.0, 1.0]) {
        final p = _poseOf(_Taken(shot, turn, arc, far, 0, -0.2), k);
        final a = seen(p, mine), b = seen(p, theirs);
        near = near || a == null || b == null || !_small(a, b, gaveUp);
        if (_rough case final r? when !r.sees(p.eye, _middle + _up)) {
          return null;
        }
      }
      if (near) continue;
      var walls = 0;
      search:
      for (final sy in const [-0.2, -0.28, -0.12, -0.36, -0.44, -0.04]) {
        for (final sx in const [0.0, 0.1, -0.1, 0.2, -0.2, 0.3, -0.3]) {
          final t = _Taken(shot, turn, arc, far, sx, sy);
          bool all(int n, bool Function(Pose) good) {
            for (var i = 0; i <= n; i++) {
              if (!good(_poseOf(t, i / n))) return false;
            }
            return true;
          }

          if (!all(steps, (p) => _framed(p, gaveUp, 0.015))) continue;
          if (all(steps * 4, (p) => _seemsClear(p.eye)) &&
              all(steps * 4, (p) => _framed(p, gaveUp, 0.005)) &&
              all(2, (p) => _clear(p.eye, gaveUp))) {
            return t;
          }
          // (Something in the way: a step aside may do, seldom more.)
          if (++walls > 4) break search;
        }
      }
      if (walls > 4 && ++blocked > 2) return null;
    }
    return null;
  }

  /// Whether both are seen as they should be from [p]. [less]: 1, they may
  /// be large and hide a little of each other; 2, a wall may be close.
  /// [spare]: room kept round them.
  bool fits(Pose p, [int less = 0, double spare = 0]) =>
      _framed(p, less, spare) && _clear(p.eye, less);

  bool _framed(Pose p, int less, double spare) {
    final a = seen(p, mine), b = seen(p, theirs);
    if (a == null || b == null) return false;
    if (!_free(a, spare) || !_free(b, spare)) return false;
    if (!_small(a, b, less) || _hides(a, b) > _mayHide(less)) return false;
    // Either on its way to the other.
    for (final (who, to) in [(mine, theirs), (theirs, mine)]) {
      final on = Body(
        who.foot + (to.foot - who.foot) * 0.4,
        who.round / 0.55,
        who.high / 1.15,
        0,
      );
      final r = seen(p, on);
      if (r == null || !_free(r, spare)) return false;
    }
    return true;
  }

  static double _mayHide(int less) => less == 0 ? 0.3 : 0.7;

  /// How much of the smaller one the other may stand before.
  static double _hides(Part a, Part b) {
    double area(Part r) => (r.right - r.left) * (r.bottom - r.top);
    return math.max(
          0.0,
          math.min(a.right, b.right) - math.max(a.left, b.left),
        ) *
        math.max(0.0, math.min(a.bottom, b.bottom) - math.max(a.top, b.top)) /
        math.min(area(a), area(b));
  }

  static bool _small(Part a, Part b, int less) =>
      less > 0 ||
      math.max(a.right, b.right) - math.min(a.left, b.left) <= 0.8 &&
          math.max(a.bottom - a.top, b.bottom - b.top) <= 0.5;

  bool _free(Part r, double spare) {
    bool over(Part b) =>
        r.left < b.right + spare &&
        r.right > b.left - spare &&
        r.top < b.bottom + spare &&
        r.bottom > b.top - spare;
    return r.left > spare &&
        r.top > spare &&
        r.right < 1 - spare &&
        r.bottom < 1 - spare &&
        !_boxes.any(over);
  }

  _Rough? _rough;

  /// Roughly, and on the safe side.
  bool _seemsClear(Vector3 eye) {
    final r = _rough;
    if (r == null || gaveUp > 0) return _clear(eye, gaveUp);
    if (!r.open(eye)) return false;
    for (final b in [mine, theirs]) {
      // (Clear of the floor they stand on.)
      final low = b.foot + Vector3(0, math.max(0.25, b.high * 0.4), 0);
      final top = b.foot + Vector3(0, math.max(0.3, b.high), 0);
      if (!r.sees(eye, low) || !r.sees(eye, top)) return false;
    }
    return true;
  }

  bool _clear(Vector3 eye, int less) {
    final s = solids;
    if (s == null) return eye.y > 0.2;
    final floor = s.floorBelow(eye.x, eye.z, eye.y);
    if (floor == null || eye.y - floor.y < 0.15) return false;
    final room = less < 2 ? 0.3 : 0.12;
    final (x, z) = s.pushOut(eye.x, eye.z, room, eye.y - 0.2, eye.y + 0.2);
    if ((x - eye.x).abs() + (z - eye.z).abs() > 1e-3) return false;
    if (s.clear(eye.x, eye.y, eye.z, eye.x, eye.y + 0.25, eye.z) < 1) {
      return false;
    }
    for (final b in [mine, theirs]) {
      for (final h in const [0.25, 0.6, 1.0]) {
        final y = b.foot.y + b.high * h;
        if (s.clear(eye.x, eye.y, eye.z, b.foot.x, y, b.foot.z) < 1) {
          return false;
        }
      }
    }
    return true;
  }

  /// The part of the picture [b] takes from [p] (null: too near, or behind).
  Part? seen(Pose p, Body b) {
    final cy = math.cos(p.yaw), sy = math.sin(p.yaw);
    final cp = math.cos(p.pitch), sp = math.sin(p.pitch);
    final tan = math.tan(p.fov * math.pi / 360);
    var l = 9.0, t = 9.0, r = -9.0, bottom = -9.0;
    // (Eight round it below and above.)
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 4;
      final dx = b.foot.x + math.sin(a) * b.round - p.eye.x;
      final dy = b.foot.y + (i < 8 ? 0 : b.high) - p.eye.y;
      final dz = b.foot.z + math.cos(a) * b.round - p.eye.z;
      final x = dx * cy - dz * sy, back = dx * sy + dz * cy;
      final y = dy * cp + back * sp, z = back * cp - dy * sp;
      if (z > -0.25) return null;
      final u = 0.5 + x / (-z * tan * _aspect) / 2;
      final v = 0.5 - y / (-z * tan) / 2;
      l = math.min(l, u);
      r = math.max(r, u);
      t = math.min(t, v);
      bottom = math.max(bottom, v);
    }
    return (left: l, top: t, right: r, bottom: bottom);
  }
}

/// The place round the fight as little cubes, full or empty: rough, and
/// quick to ask.
class _Rough {
  _Rough(Solids solids, Vector3 middle)
    : x0 = middle.x - _reach,
      y0 = middle.y - 1,
      z0 = middle.z - _reach {
    solids.forEach((t, i) {
      double least(int k) =>
          math.min(t[i + k], math.min(t[i + k + 3], t[i + k + 6]));
      double most(int k) =>
          math.max(t[i + k], math.max(t[i + k + 3], t[i + k + 6]));
      if (most(0) < x0 || least(0) > x0 + 2 * _reach) return;
      if (most(2) < z0 || least(2) > z0 + 2 * _reach) return;
      final ux = t[i + 3] - t[i], uy = t[i + 4] - t[i + 1];
      final uz = t[i + 5] - t[i + 2], vx = t[i + 6] - t[i];
      final vy = t[i + 7] - t[i + 1], vz = t[i + 8] - t[i + 2];
      final n = (math.sqrt(ux * ux + uy * uy + uz * uz) / (_cube * 0.8)).ceil();
      final m = (math.sqrt(vx * vx + vy * vy + vz * vz) / (_cube * 0.8)).ceil();
      for (var a = 0; a <= n; a++) {
        final p = n == 0 ? 0.0 : a / n;
        for (var b = 0; b <= m; b++) {
          final q = m == 0 ? 0.0 : b / m;
          if (p + q > 1 + 1 / (n + m)) break;
          final at = _index(
            t[i] + ux * p + vx * q,
            t[i + 1] + uy * p + vy * q,
            t[i + 2] + uz * p + vz * q,
          );
          if (at >= 0) _full[at] = 1;
        }
      }
    });
  }

  static const _cube = 0.12, _reach = 9.0;
  static const _wide = 150, _high = 80;
  final double x0, y0, z0;
  final _full = Uint8List(_wide * _wide * _high);

  int _index(double x, double y, double z) {
    final i = ((x - x0) / _cube).floor(), j = ((y - y0) / _cube).floor();
    final k = ((z - z0) / _cube).floor();
    if (i < 0 || j < 0 || k < 0 || i >= _wide || j >= _high || k >= _wide) {
      return -1;
    }
    return (j * _wide + k) * _wide + i;
  }

  bool _at(double x, double y, double z) {
    final i = _index(x, y, z);
    return i >= 0 && _full[i] == 1;
  }

  /// Whether [eye] has room about it.
  bool open(Vector3 eye) {
    for (var i = -2; i <= 2; i++) {
      for (var j = -1; j <= 1; j++) {
        for (var k = -2; k <= 2; k++) {
          if (_at(eye.x + i * _cube, eye.y + j * _cube, eye.z + k * _cube)) {
            return false;
          }
        }
      }
    }
    return true;
  }

  bool sees(Vector3 a, Vector3 b) {
    final d = b - a;
    final n = (d.length / (_cube * 0.7)).ceil();
    for (var i = 0; i < n; i++) {
      final p = a + d * (i / n);
      if (_at(p.x, p.y, p.z)) return false;
    }
    return true;
  }
}
