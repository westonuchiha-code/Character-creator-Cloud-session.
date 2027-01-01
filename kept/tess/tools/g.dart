// How far a person's wrist turns. Every move's hand angles pass through
// [naturalHand] on their way to the skeleton (moves.dart's buildClip), as
// the feet pass through ankle_limits.dart: a hand bent past what a wrist
// does (a sword hand cocked 80 degrees to point the blade up, which read
// as a broken wrist) is eased back in. Soft, like the ankle's: angles well
// inside the range stay exactly as keyed, and past it they slow towards
// the limit instead of stopping dead. The sword's slant in the fist
// (`swordSeat`) gives back most of what a sword hand loses here.
//
// Puppet Stage and Character Creator each keep a copy of this file;
// keep them in step.
import 'dart:math' as math;

typedef HandAngles = (double, double, double);

/// The hand tipped about x (as keyed, x > 0: the finger tips back, the
/// way a sword's blade drops to point along the arm; x < 0: forward).
const backEase = 40.0, backMost = 55.0;
const foreEase = 25.0, foreMost = 40.0;

/// The palm bent in or out (about z).
const bendEase = 60.0, bendMost = 80.0;

/// The hand turned round the fore arm (about y; a wrist and fore arm
/// together turn far).
const twistEase = 85.0, twistMost = 110.0;

double _soft(double a, double ease, double most) {
  final m = a.abs();
  if (m <= ease) return a;
  final room = most - ease;
  return a.sign * (most - room * math.exp(-(m - ease) / room));
}

const _k = math.pi / 180;

/// [e] (x, y, z degrees, Y then X then Z) as a wrist reads it: the tip
/// about x, the twist round the fore arm and the bend about z (a twist
/// round the arm, then a swing about an axis across it).
HandAngles handTurn(HandAngles e) {
  var (w, x, y, z) = _quat(e);
  if (w < 0) (w, x, y, z) = (-w, -x, -y, -z);
  final n = math.sqrt(w * w + y * y);
  final twist = n < 1e-9 ? 0.0 : 2 * math.atan2(y, w);
  final (tw, ty) = n < 1e-9 ? (1.0, 0.0) : (w / n, y / n);
  final sw = tw * w + ty * y;
  final sx = tw * x - ty * z, sz = tw * z + ty * x;
  final half = math.sqrt(sx * sx + sz * sz);
  final angle = 2 * math.atan2(half, sw);
  final (ax, az) = half < 1e-9 ? (0.0, 0.0) : (sx / half, sz / half);
  return (angle * ax / _k, _wrap(twist / _k), angle * az / _k);
}

/// How far (degrees) [e] goes past where a wrist starts to ease.
double wristExcess(HandAngles e) {
  final (p, t, s) = handTurn(e);
  return [
    0.0,
    p - backEase,
    -p - foreEase,
    s.abs() - bendEase,
    t.abs() - twistEase,
  ].reduce(math.max);
}

/// [e] eased into what a wrist does; [e] itself if it is already there.
HandAngles naturalHand(HandAngles e) {
  if (wristExcess(e) <= 0) return e;
  final (p0, t0, s0) = handTurn(e);
  final p = p0 >= 0
      ? _soft(p0, backEase, backMost)
      : _soft(p0, foreEase, foreMost);
  final s = _soft(s0, bendEase, bendMost);
  final t = _soft(t0, twistEase, twistMost);
  final len = math.sqrt(p * p + s * s);
  final h = math.sin(len * _k / 2), c = math.cos(len * _k / 2);
  final swing = len < 1e-9
      ? (1.0, 0.0, 0.0, 0.0)
      : (c, h * p / len, 0.0, h * s / len);
  return _euler(_mul(_axis(1, t * _k), swing));
}

/// [pose] with both hands eased into what a wrist does.
Map<String, HandAngles> naturalHands(Map<String, HandAngles> pose) {
  final l = pose['handL'], r = pose['handR'];
  final nl = l == null ? null : naturalHand(l);
  final nr = r == null ? null : naturalHand(r);
  if (identical(nl, l) && identical(nr, r)) return pose;
  return {...pose, 'handL': ?nl, 'handR': ?nr};
}

double _wrap(double d) => (d + 180) % 360 - 180;

typedef _Q = (double, double, double, double); // (w, x, y, z)

_Q _quat(HandAngles e) =>
    _mul(_mul(_axis(1, e.$2 * _k), _axis(0, e.$1 * _k)), _axis(2, e.$3 * _k));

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

HandAngles _euler(_Q q) {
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
