/// The little 3D maths the driving needs: a vector and a rotation, plain
/// doubles, no Flutter. World space is the exports' own: metres, +Y up;
/// a car faces +Z with its left side toward +X, so a positive turn about
/// +Y is a turn to the left and a yaw of 90 degrees faces +X (as the
/// exports' `yaw`).
library;

import 'dart:math' as math;

class Vec3 {
  const Vec3(this.x, this.y, this.z);
  final double x, y, z;

  static const zero = Vec3(0, 0, 0);
  static const unitX = Vec3(1, 0, 0);
  static const unitY = Vec3(0, 1, 0);
  static const unitZ = Vec3(0, 0, 1);

  Vec3 operator +(Vec3 o) => Vec3(x + o.x, y + o.y, z + o.z);
  Vec3 operator -(Vec3 o) => Vec3(x - o.x, y - o.y, z - o.z);
  Vec3 operator -() => Vec3(-x, -y, -z);
  Vec3 operator *(double s) => Vec3(x * s, y * s, z * s);
  Vec3 operator /(double s) => Vec3(x / s, y / s, z / s);

  double dot(Vec3 o) => x * o.x + y * o.y + z * o.z;
  Vec3 cross(Vec3 o) =>
      Vec3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);

  double get length2 => x * x + y * y + z * z;
  double get length => math.sqrt(length2);

  /// This vector one long ([fallback] when it has no length).
  Vec3 normalized([Vec3 fallback = Vec3.unitY]) {
    final l = length;
    return l < 1e-12 ? fallback : this / l;
  }

  /// Each part multiplied by [o]'s.
  Vec3 scaled(Vec3 o) => Vec3(x * o.x, y * o.y, z * o.z);

  double distanceTo(Vec3 o) => (this - o).length;

  bool get isFinite => x.isFinite && y.isFinite && z.isFinite;

  @override
  bool operator ==(Object other) =>
      other is Vec3 && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() =>
      '(${x.toStringAsFixed(3)}, ${y.toStringAsFixed(3)}, '
      '${z.toStringAsFixed(3)})';
}

/// A rotation (a unit quaternion).
class Quat {
  const Quat(this.w, this.x, this.y, this.z);
  final double w, x, y, z;

  static const identity = Quat(1, 0, 0, 0);

  /// A turn of [angle] radians about [axis] (one long).
  factory Quat.axisAngle(Vec3 axis, double angle) {
    final s = math.sin(angle / 2);
    return Quat(math.cos(angle / 2), axis.x * s, axis.y * s, axis.z * s);
  }

  /// Facing [yaw] radians round +Y from +Z (toward +X), level.
  factory Quat.yaw(double yaw) => Quat.axisAngle(Vec3.unitY, yaw);

  /// The rotation whose +Y is [up] and whose +Z is as near [forward] as
  /// that allows.
  factory Quat.fromUpForward(Vec3 up, Vec3 forward) {
    final u = up.normalized();
    var f = forward - u * forward.dot(u);
    f = f.normalized(u.cross(Vec3.unitX).normalized(Vec3.unitZ));
    final l = u.cross(f);
    // The matrix with columns l, u, f, as a quaternion.
    final m00 = l.x, m01 = u.x, m02 = f.x;
    final m10 = l.y, m11 = u.y, m12 = f.y;
    final m20 = l.z, m21 = u.z, m22 = f.z;
    final trace = m00 + m11 + m22;
    if (trace > 0) {
      final s = math.sqrt(trace + 1) * 2;
      return Quat(
        s / 4,
        (m21 - m12) / s,
        (m02 - m20) / s,
        (m10 - m01) / s,
      ).normalized();
    } else if (m00 > m11 && m00 > m22) {
      final s = math.sqrt(1 + m00 - m11 - m22) * 2;
      return Quat(
        (m21 - m12) / s,
        s / 4,
        (m01 + m10) / s,
        (m02 + m20) / s,
      ).normalized();
    } else if (m11 > m22) {
      final s = math.sqrt(1 + m11 - m00 - m22) * 2;
      return Quat(
        (m02 - m20) / s,
        (m01 + m10) / s,
        s / 4,
        (m12 + m21) / s,
      ).normalized();
    }
    final s = math.sqrt(1 + m22 - m00 - m11) * 2;
    return Quat(
      (m10 - m01) / s,
      (m02 + m20) / s,
      (m12 + m21) / s,
      s / 4,
    ).normalized();
  }

  Quat operator *(Quat o) => Quat(
    w * o.w - x * o.x - y * o.y - z * o.z,
    w * o.x + x * o.w + y * o.z - z * o.y,
    w * o.y - x * o.z + y * o.w + z * o.x,
    w * o.z + x * o.y - y * o.x + z * o.w,
  );

  Quat get conjugate => Quat(w, -x, -y, -z);

  Quat normalized() {
    final l = math.sqrt(w * w + x * x + y * y + z * z);
    return l < 1e-12 ? identity : Quat(w / l, x / l, y / l, z / l);
  }

  /// [v] turned by this rotation.
  Vec3 rotate(Vec3 v) {
    // v + 2 q x (q x v + w v)
    final cx = y * v.z - z * v.y + w * v.x;
    final cy = z * v.x - x * v.z + w * v.y;
    final cz = x * v.y - y * v.x + w * v.z;
    return Vec3(
      v.x + 2 * (y * cz - z * cy),
      v.y + 2 * (z * cx - x * cz),
      v.z + 2 * (x * cy - y * cx),
    );
  }

  /// [v] turned back (by the opposite rotation).
  Vec3 unrotate(Vec3 v) => conjugate.rotate(v);

  /// This rotation after turning at [omega] (radians a second, world
  /// space) for [dt] seconds.
  Quat integrated(Vec3 omega, double dt) {
    final h = dt / 2;
    final dq = Quat(0, omega.x * h, omega.y * h, omega.z * h) * this;
    return Quat(w + dq.w, x + dq.x, y + dq.y, z + dq.z).normalized();
  }

  /// Part way from this rotation to [o] ([t] 0..1), the short way round.
  Quat lerp(Quat o, double t) {
    final d = w * o.w + x * o.x + y * o.y + z * o.z;
    final s = d < 0 ? -1.0 : 1.0;
    return Quat(
      w + (o.w * s - w) * t,
      x + (o.x * s - x) * t,
      y + (o.y * s - y) * t,
      z + (o.z * s - z) * t,
    ).normalized();
  }

  /// The way +Z points, as a yaw (radians round +Y from +Z toward +X).
  double get yaw {
    final f = rotate(Vec3.unitZ);
    return math.atan2(f.x, f.z);
  }

  @override
  bool operator ==(Object other) =>
      other is Quat &&
      other.w == w &&
      other.x == x &&
      other.y == y &&
      other.z == z;

  @override
  int get hashCode => Object.hash(w, x, y, z);
}

/// [a] wrapped into -pi..pi.
double wrapAngle(double a) {
  a %= 2 * math.pi;
  if (a > math.pi) a -= 2 * math.pi;
  return a;
}
