/// A part of an outdoor area to build on its own (buildRoomModel's
/// `region`): a world too big to hold whole is built, drawn and exported
/// a rectangle at a time.
library;

import 'dart:math' as math;

import 'design.dart';

/// A rectangle of ground in room space metres (the area's middle at 0,
/// 0; +x right, +z to the front): [x0]..[x1] by [z0]..[z1].
class RoomRegion {
  const RoomRegion(this.x0, this.z0, this.x1, this.z1);

  /// The square [size] metres a side round ([x], [z]).
  const RoomRegion.round(double x, double z, double size)
    : this(x - size / 2, z - size / 2, x + size / 2, z + size / 2);

  /// The whole of [d].
  RoomRegion.of(RoomDesign d)
    : this(-d.widthM / 2, -d.depthM / 2, d.widthM / 2, d.depthM / 2);

  final double x0, z0, x1, z1;

  /// The land is built in squares this many metres a side, counted from
  /// the area's back left corner: a region is built out to the next.
  static const step = 8.0;

  /// This one out to whole [step]s of [d]'s land, inside [d]: what is
  /// built when it is asked for.
  RoomRegion on(RoomDesign d) {
    final hw = d.widthM / 2, hd = d.depthM / 2;
    double low(double v, double h) =>
        math.max(-h, ((v + h) / step).floor() * step - h);
    double high(double v, double h) =>
        math.min(h, ((v + h) / step).ceil() * step - h);
    return RoomRegion(low(x0, hw), low(z0, hd), high(x1, hw), high(z1, hd));
  }

  /// [m] metres more all round.
  RoomRegion grown(double m) => RoomRegion(x0 - m, z0 - m, x1 + m, z1 + m);

  /// Whether ([x], [z]) is in it, or within [round] metres of it (each
  /// way).
  bool holds(double x, double z, [double round = 0]) =>
      x >= x0 - round && x <= x1 + round && z >= z0 - round && z <= z1 + round;

  /// Whether the box [ax]..[bx] by [az]..[bz] (either way round) touches
  /// it, its edges counted.
  bool touches(double ax, double az, double bx, double bz) =>
      math.max(ax, bx) >= x0 &&
      math.min(ax, bx) <= x1 &&
      math.max(az, bz) >= z0 &&
      math.min(az, bz) <= z1;

  @override
  bool operator ==(Object other) =>
      other is RoomRegion &&
      other.x0 == x0 &&
      other.z0 == z0 &&
      other.x1 == x1 &&
      other.z1 == z1;

  @override
  int get hashCode => Object.hash(x0, z0, x1, z1);

  @override
  String toString() => 'RoomRegion($x0, $z0, $x1, $z1)';
}
