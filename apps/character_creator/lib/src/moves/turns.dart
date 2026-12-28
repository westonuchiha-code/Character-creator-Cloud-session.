/// The moves' joint angles (degrees, applied y, then x, then z) and the
/// rotations they stand for, both ways: the one place the sum is done.
library;

import 'dart:math' as math;

/// A rotation (w, x, y, z).
typedef Turn = (double, double, double, double);

/// Joint angles in degrees (x, y, z): the rotation Ry · Rx · Rz.
typedef Angles = (double, double, double);

Turn turnOfAngles(Angles e) {
  const k = math.pi / 360;
  final (cx, sx) = (math.cos(e.$1 * k), math.sin(e.$1 * k));
  final (cy, sy) = (math.cos(e.$2 * k), math.sin(e.$2 * k));
  final (cz, sz) = (math.cos(e.$3 * k), math.sin(e.$3 * k));
  return (
    cy * cx * cz + sy * sx * sz,
    cy * sx * cz + sy * cx * sz,
    sy * cx * cz - cy * sx * sz,
    cy * cx * sz - sy * sx * cz,
  );
}

/// The angles of [q] (as [turnOfAngles] takes them).
Angles anglesOfTurn(Turn q) {
  final (w, x, y, z) = q;
  return anglesOfRows(
    m00: 1 - 2 * (y * y + z * z),
    m02: 2 * (x * z + w * y),
    m10: 2 * (x * y + w * z),
    m11: 1 - 2 * (x * x + z * z),
    m12: 2 * (y * z - w * x),
    m20: 2 * (x * z - w * y),
    m22: 1 - 2 * (x * x + y * y),
  );
}

/// The angles of a rotation matrix, by its row and column numbers.
Angles anglesOfRows({
  required double m00,
  required double m02,
  required double m10,
  required double m11,
  required double m12,
  required double m20,
  required double m22,
}) {
  const d = 180 / math.pi;
  // Straight up or down, y and z turn about the same line: only their sum
  // is known, and the four numbers below are rounding noise. All of the
  // turn goes in y.
  if (m12.abs() > 0.9999999) {
    return (m12 < 0 ? 90.0 : -90.0, math.atan2(-m20, m00) * d, 0.0);
  }
  return (
    math.asin((-m12).clamp(-1.0, 1.0)) * d,
    math.atan2(m02, m22) * d,
    math.atan2(m10, m11) * d,
  );
}
