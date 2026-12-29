// The cartwheel: how the body and the legs go round, angle by angle, and
// when each hand and foot is down. Each figure's own clip is then stood on
// those hands and feet one after the other (hand_wheel.dart), so nothing
// that is down slides, whatever the figure's size.
import 'dart:math' as math;

import 'moves_planted.dart';

const wheelId = 'dramaCartwheel';

/// The value at [t] on a smooth curve through [keys] (time, value).
double wheelAt(List<(double, double)> keys, double t) {
  if (t <= keys.first.$1) return keys.first.$2;
  if (t >= keys.last.$1) return keys.last.$2;
  final i = keys.indexWhere((k) => t < k.$1) - 1;
  double slope(int k) =>
      (keys[k + 1].$2 - keys[k].$2) / (keys[k + 1].$1 - keys[k].$1);
  // (never past a key: Fritsch and Carlson's)
  double tangent(int k) {
    if (k == 0 || k == keys.length - 1) return 0;
    final a = slope(k - 1), b = slope(k);
    if (a * b <= 0) return 0;
    final ha = keys[k].$1 - keys[k - 1].$1, hb = keys[k + 1].$1 - keys[k].$1;
    final p = 2 * hb + ha, q = hb + 2 * ha;
    return (p + q) / (p / a + q / b);
  }

  final h = keys[i + 1].$1 - keys[i].$1, u = (t - keys[i].$1) / h;
  final u2 = u * u, u3 = u2 * u;
  return (2 * u3 - 3 * u2 + 1) * keys[i].$2 +
      (u3 - 2 * u2 + u) * h * tangent(i) +
      (3 * u2 - 2 * u3) * keys[i + 1].$2 +
      (u3 - u2) * h * tangent(i + 1);
}

/// When each hand and foot is down: 0 off the floor, 1 on it.
const wheelHandR = [(0.84, 0.0), (1.02, 1.0), (1.34, 1.0), (1.50, 0.0)];
const wheelHandL = [(1.00, 0.0), (1.16, 1.0), (1.54, 1.0), (1.72, 0.0)];
const wheelFootR = [
  (0.95, 1.0), (1.06, 0.0), (1.74, 0.0), (1.86, 1.0), //
];
const wheelFootL = [
  (0.60, 1.0), (0.72, 0.0), (1.48, 0.0), (1.60, 1.0), //
  (1.94, 1.0), (2.02, 0.0), (2.14, 0.0), (2.24, 1.0),
];

/// What carries the body: the keys, the right foot, the hands, the left
/// foot, the right foot again.
const wheelCarry = <String, List<(double, double)>>{
  'keys': [(0.45, 1), (0.56, 0)],
  'footR': [(0.45, 0), (0.56, 1), (0.92, 1), (1.04, 0)],
  'hands': [(0.92, 0), (1.04, 1), (1.52, 1), (1.68, 0)],
  'footL': [(1.52, 0), (1.68, 1), (1.80, 1), (1.92, 0)],
  'again': [(1.80, 0), (1.92, 1)],
};

/// Which way each foot points while it is down (degrees to the left).
const wheelYawR = [
  (0.5, -8.0), (1.0, 25.0), (1.7, 45.0), (1.9, 32.0), (2.2, -8.0), //
];
const wheelYawL = [
  (0.5, 8.0),
  (0.7, 20.0),
  (1.5, 78.0),
  (1.9, 70.0),
  (2.15, 8.0),
];

// The trunk tipped over ahead, and turned to its left, side on.
const _tip = [
  (0.42, 0.0),
  (0.60, 14.0),
  (0.80, 62.0),
  (0.97, 122.0),
  (1.12, 160.0),
  (1.27, 180.0), //
  (1.38, 193.0), (1.60, 242.0), (1.86, 314.0), (2.06, 356.0), (2.19, 360.0),
];
const _spin = [
  (0.50, 0.0),
  (0.97, 78.0),
  (1.15, 90.0),
  (1.76, 90.0),
  (2.2, 0.0),
];

// Each leg's way in the world: degrees behind straight down (180: straight
// up), and how long it is (1: straight).
const _legR = [
  (0.45, -28.0),
  (0.62, -22.0),
  (0.95, 8.0),
  (1.04, 40.0),
  (1.14, 78.0),
  (1.27, 125.0), //
  (1.42, 185.0), (1.64, 268.0), (1.86, 334.0), (2.05, 356.0), (2.25, 360.0),
];
const _legL = [
  (0.45, 22.0), (0.62, 38.0), (0.80, 88.0), (0.97, 158.0), (1.27, 235.0), //
  (1.44, 290.0), (1.60, 340.0), (1.86, 380.0), (1.98, 384.0), (2.24, 360.0),
];
const _longR = [
  (0.45, 0.93), (0.68, 0.88), (0.97, 0.97), (1.1, 1.0), (1.62, 1.0), //
  (1.80, 0.96), (1.95, 0.93), (2.2, 0.985),
];
const _longL = [
  (0.45, 0.95), (0.8, 1.0), (1.45, 1.0), (1.58, 0.93), (1.74, 0.96), //
  (1.9, 0.97), (2.03, 0.86), (2.2, 0.985),
];

const _over = Arm((0.28, 1, 0.05), (0.12, 1, 0.05));
const _down = Arm((0.22, -1, 0.02), (0.1, -1, 0.2));

const _k = math.pi / 180, _hipY = 0.825, _hipX = 0.076, _leg = 0.718;

/// The foot [side] (1 left) of a leg at [behind] degrees and [long], as
/// seen from the trunk.
Foot _spoke(double t, double side, double behind, double long) {
  final b = behind * _k, tip = -wheelAt(_tip, t) * _k;
  final spin = -wheelAt(_spin, t) * _k;
  final y = -math.cos(b), z = -math.sin(b);
  final y1 = y * math.cos(tip) - z * math.sin(tip);
  final z1 = y * math.sin(tip) + z * math.cos(tip);
  final d = _leg * long;
  return Foot(
    side * _hipX + z1 * math.sin(spin) * d,
    z1 * math.cos(spin) * d,
    up: _hipY + y1 * d - 0.105,
    yaw: side * 8,
  );
}

final cartwheel = plantedMove(
  wheelId,
  'Drama: cartwheel',
  3.0,
  loop: false,
  rests: true,
  [
    const Beat(
      0,
      lift: -0.012,
      left: Foot(0.1, 0.02, yaw: 8),
      right: Foot(-0.1, 0, yaw: -8),
      armL: _down,
      armR: _down,
    ),
    // (a step ahead, the arms swung up)
    const Beat(
      0.28,
      lift: -0.02,
      z: 0.05,
      chest: (-6, 0, 0),
      head: (-6, 0, 0),
      right: Foot(-0.1, 0.2, up: 0.16, yaw: -4),
      armL: Arm((0.6, 0.35, 0.75), (0.3, 0.8, 0.5)),
      armR: Arm((0.6, 0.35, 0.75), (0.3, 0.8, 0.5)),
    ),
    for (var t = 0.45; t < 2.26; t += 0.05)
      Beat(
        t,
        lift: 0,
        z: 0.22,
        flip: math.max(0.01, wheelAt(_tip, t)),
        spin: wheelAt(_spin, t),
        chest: const (0, 0, 0),
        head: (
          wheelAt(const [(0.45, -4), (0.95, -26), (1.6, -20), (1.95, 0)], t),
          0,
          0,
        ),
        left: _spoke(t, 1, wheelAt(_legL, t), wheelAt(_longL, t)),
        right: _spoke(t, -1, wheelAt(_legR, t), wheelAt(_longR, t)),
        armL: t < 1.99 ? _over : null,
        armR: t < 1.99 ? _over : null,
      ),
    // (both arms still up: done it)
    const Beat(
      2.45,
      lift: 0,
      chest: (-6, 0, 0),
      head: (-8, 0, 0),
      armL: Arm((0.6, 0.85, 0.1), (0.4, 1, 0.1)),
      armR: Arm((0.6, 0.85, 0.1), (0.4, 1, 0.1)),
    ),
    const Beat(2.6),
    const Beat(
      3.0,
      chest: (0, 0, 0),
      head: (0, 0, 0),
      armL: _down,
      armR: _down,
    ),
  ],
);
