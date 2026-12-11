// How far a person's ankle turns. Every move's foot angles pass through
// [naturalFoot] on their way to the skeleton (moves.dart's buildClip and
// a hand-set pose in movie.dart), so measured motion that folds a foot
// past what an ankle does (a kicked-back foot pointing straight back off
// a steep shin) is eased back in. The easing is soft: angles well inside
// the range are left exactly as they are, and past it they slow down
// towards the limit instead of stopping dead, so motion stays smooth.
//
// Puppet Stage and Character Creator each keep a copy of this file;
// keep them in step.
import 'dart:math' as math;

typedef FootAngles = (double, double, double);

/// Toes up (towards the shin): eased from [upEase], never past [upMost].
const upEase = 16.0, upMost = 26.0;

/// Toes down (pointing): eased from [downEase], never past [downMost].
const downEase = 34.0, downMost = 50.0;

/// The sole tipped onto its inside or outside edge.
const tiltEase = 10.0, tiltMost = 20.0;

// (Toes turned in or out are left as they are: the moves turn the leg
// below the hip there, which a person does.)

/// [a] (degrees) eased past [ease] so it never goes beyond [most].
double _soft(double a, double ease, double most) {
  final m = a.abs();
  if (m <= ease) return a;
  final room = most - ease;
  return a.sign * (most - room * math.exp(-(m - ease) / room));
}

/// The foot's turn of the Euler angles [e] (x, y, z in degrees, Y then X
/// then Z, as cast.dart's euler; x > 0 tips the toes down) read as an
/// ankle makes it: how far the toes point down (up < 0), how far the
/// foot turns round the shin (toes in or out), and the sole's tilt onto
/// its edge. (A twist round the shin, then a swing of the foot about an
/// axis across it: a foot folded back off a steep shin reads as pointing
/// far past 90, whichever way its Euler angles were written.)
FootAngles footTurn(FootAngles e) {
  final q = _quat(e);
  var (w, x, y, z) = q;
  if (w < 0) (w, x, y, z) = (-w, -x, -y, -z);
  final n = math.sqrt(w * w + y * y);
  final twist = n < 1e-9 ? 0.0 : 2 * math.atan2(y, w);
  // The swing in the twisted foot's own frame: T^-1 q.
  final (tw, ty) = n < 1e-9 ? (1.0, 0.0) : (w / n, y / n);
  final sw = tw * w + ty * y;
  final sx = tw * x - ty * z, sz = tw * z + ty * x;
  final half = math.sqrt(sx * sx + sz * sz);
  final angle = 2 * math.atan2(half, sw);
  final (ax, az) = half < 1e-9 ? (0.0, 0.0) : (sx / half, sz / half);
  return (angle * ax / _k, _wrap(twist / _k), angle * az / _k);
}

/// How far (degrees) [e] goes past where an ankle starts to ease: 0 for
/// a natural foot.
double ankleExcess(FootAngles e) {
  final (p, _, s) = footTurn(e);
  return math.max(
    0.0,
    math.max(p - downEase, math.max(-p - upEase, s.abs() - tiltEase)),
  );
}

/// [e] with the foot eased into what an ankle does; [e] itself if it is
/// already there.
FootAngles naturalFoot(FootAngles e) {
  if (ankleExcess(e) <= 0) return e;
  final (p0, t, s0) = footTurn(e);
  final p = p0 >= 0 ? _soft(p0, downEase, downMost) : _soft(p0, upEase, upMost);
  final s = _soft(s0, tiltEase, tiltMost);
  final angle = math.sqrt(p * p + s * s) * _k;
  final h = math.sin(angle / 2), c = math.cos(angle / 2);
  final len = math.sqrt(p * p + s * s);
  final swing = len < 1e-9
      ? (1.0, 0.0, 0.0, 0.0)
      : (c, h * p / len, 0.0, h * s / len);
  return _euler(_mul(_axis(1, t * _k), swing));
}

_Q _quat(FootAngles e) => _mul(
  _mul(_axis(1, e.$2 * _k), _axis(0, e.$1 * _k)),
  _axis(2, e.$3 * _k),
);

const _k = math.pi / 180;

/// [pose] (joint name to Euler angles) with both feet eased into what an
/// ankle does.
Map<String, FootAngles> naturalFeet(Map<String, FootAngles> pose) {
  final l = pose['footL'], r = pose['footR'];
  final nl = l == null ? null : naturalFoot(l);
  final nr = r == null ? null : naturalFoot(r);
  if (identical(nl, l) && identical(nr, r)) return pose;
  return {...pose, 'footL': ?nl, 'footR': ?nr};
}

double _wrap(double d) => (d + 180) % 360 - 180;

typedef _Q = (double, double, double, double); // (w, x, y, z)

_Q _axis(int axis, double a) {
  final s = math.sin(a / 2), c = math.cos(a / 2);
  return switch (axis) {
    0 => (c, s, 0, 0),
    1 => (c, 0, s, 0),
    _ => (c, 0, 0, s),
  };
}

_Q _mul(_Q a, _Q b) => (
  a.$1 * b.$1 - a.$2 * b.$2 - a.$3 * b.$3 - a.$4 * b.$4,
  a.$1 * b.$2 + a.$2 * b.$1 + a.$3 * b.$4 - a.$4 * b.$3,
  a.$1 * b.$3 - a.$2 * b.$4 + a.$3 * b.$1 + a.$4 * b.$2,
  a.$1 * b.$4 + a.$2 * b.$3 - a.$3 * b.$2 + a.$4 * b.$1,
);

/// Euler angles in degrees (Y, then X, then Z) of a rotation.
FootAngles _euler(_Q q) {
  final (w, x, y, z) = q;
  const d = 180 / math.pi;
  final m12 = 2 * (y * z - w * x);
  final m02 = 2 * (x * z + w * y), m22 = 1 - 2 * (x * x + y * y);
  final m10 = 2 * (x * y + w * z), m11 = 1 - 2 * (x * x + z * z);
  return (
    math.asin((-m12).clamp(-1.0, 1.0)) * d,
    math.atan2(m02, m22) * d,
    math.atan2(m10, m11) * d,
  );
}
