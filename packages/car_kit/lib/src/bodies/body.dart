/// What a body is: its true size (from blueprints and real cars of its
/// type, rounded), its side outline, wheels, seats, doors and where its
/// engine sits. From this the kit makes the body's mounts and, until its
/// panels are modelled, its grey box.
library;

import '../mounts.dart';

/// A point of a side outline: [s] metres back from the nose, [y] metres
/// up from the ground (as blueprints measure).
typedef SideAt = (double s, double y);

/// A door (one each side unless [oneSide]).
class DoorSpec {
  const DoorSpec(this.kind, this.fromS, this.toS, {this.oneSide});
  final DoorKind kind;

  /// Its front and back edges, metres back from the nose.
  final double fromS, toS;

  /// Only on this side (null: both).
  final CarSide? oneSide;
}

/// The back opening: a lift-up hatch, a drop-down tailgate, barn doors or
/// a boot lid. [bottomY]: its lower edge (a tailgate's: the bed floor).
class HatchSpec {
  const HatchSpec(this.kind, {required this.bottomY, this.topY});
  final DoorKind kind;
  final double bottomY;

  /// Its top edge (null: the roof's back edge).
  final double? topY;
}

/// A row of seats: hips [s] metres back from the nose, [count] across.
class SeatRow {
  const SeatRow(this.s, this.count);
  final double s;
  final int count;
}

/// A span along the car (metres back from the nose) and a height range.
class Span {
  const Span(this.fromS, this.toS, this.bottomY, this.topY);
  final double fromS, toS, bottomY, topY;
}

/// A body type.
class CarBody {
  const CarBody({
    required this.id,
    required this.label,
    required this.note,
    required this.refs,
    required this.length,
    required this.width,
    required this.height,
    required this.wheelbase,
    required this.trackF,
    required this.trackR,
    required this.clearance,
    required this.wheelRadius,
    required this.wheelWidth,
    required this.frontOverhang,
    required this.engine,
    required this.lower,
    required this.cabin,
    required this.rows,
    required this.hipY,
    required this.doors,
    required this.hatch,
    required this.bay,
    this.cabinInset = 0.04,
    this.tumblehome = 0.07,
    this.bonnet = false,
    this.deck,
    this.cargo,
    this.mirrorS,
    this.fourWheelDrive = false,
    this.rimInch = 13,
  });

  final String id, label;

  /// What it is, in a line (the era, the kind of car).
  final String note;

  /// The reference photos it is studied from (ids in review/refs/cars).
  final String refs;

  /// Overall size, metres.
  final double length, width, height;
  final double wheelbase, trackF, trackR, clearance;

  /// The stock tyre's outer radius and tread width.
  final double wheelRadius, wheelWidth;

  /// The stock rim's size (inches).
  final int rimInch;

  /// From the nose to the front axle.
  final double frontOverhang;
  final EnginePlace engine;
  final bool fourWheelDrive;

  /// The lower body's top line, nose to tail (vertical steps: two points
  /// at one [SideAt.s]); its bottom is [clearance], cut by the arches.
  final List<SideAt> lower;

  /// The glasshouse (cabin and roof) standing on [lower]: windscreen's
  /// foot to the back glass's foot. Its first and last points sit on
  /// [lower] (their heights are taken from it).
  final List<SideAt> cabin;

  /// How far the glasshouse stands in from the sides at its foot, and how
  /// much more at the roof.
  final double cabinInset, tumblehome;
  final List<SeatRow> rows;

  /// The seated hip joint's height.
  final double hipY;
  final List<DoorSpec> doors;
  final HatchSpec? hatch;

  /// The engine's box.
  final Span bay;

  /// A front lid (bonnet) over the bay or the front boot.
  final bool bonnet;

  /// Where a wing's legs can stand (a boot lid, a hatch top): from, to,
  /// metres back from the nose.
  final (double, double)? deck;

  /// A bed or cargo floor (trucks and vans): floor and rail heights.
  final Span? cargo;

  /// Where the mirrors are (null: at the windscreen's foot, on the
  /// doors; else fender mirrors this far back from the nose).
  final double? mirrorS;

  /// Seats in all.
  int get seats => rows.fold(0, (n, r) => n + r.count);

  /// Metres back from the nose -> car x (the car is centred on x = 0).
  double x(double s) => length / 2 - s;

  double get frontAxleS => frontOverhang;
  double get rearAxleS => frontOverhang + wheelbase;

  /// The wheel arch's radius round the hub (the stock wheel with room).
  double get archRadius => wheelRadius + 0.035;

  /// The lower body's top at [s] (a step: the higher side).
  double lowerTop(double s) => _at(lower, s);

  /// The glasshouse's top at [s] (null: outside it).
  double? cabinTop(double s) {
    if (s < cabin.first.$1 || s > cabin.last.$1) return null;
    return _at(cabin, s);
  }

  /// The highest point of the outline at [s].
  double top(double s) {
    final c = cabinTop(s), l = lowerTop(s);
    return c == null || c < l ? l : c;
  }

  /// The glasshouse's half width [t] of the way up it (0 at its foot).
  double cabinHalfWidth(double t) =>
      width / 2 - cabinInset - tumblehome * t.clamp(0.0, 1.0);

  /// Where the roof is at its full height (from, to; metres back from
  /// the nose).
  (double, double) get roofSpan {
    final h = cabin.map((p) => p.$2).reduce((a, b) => a > b ? a : b);
    final at = [
      for (final p in cabin)
        if (p.$2 >= h - 0.03) p.$1,
    ];
    return (at.first, at.last);
  }

  /// The height of the cabin roof's underside (the headroom).
  double get roofUnderside =>
      cabin.map((p) => p.$2).reduce((a, b) => a > b ? a : b) - 0.06;
}

/// [line] (s ascending, steps allowed) at [s]: linear between points; on
/// a step, the higher.
double _at(List<SideAt> line, double s) {
  if (s <= line.first.$1) return line.first.$2;
  var best = double.negativeInfinity;
  for (var i = 0; i + 1 < line.length; i++) {
    final (s0, y0) = line[i];
    final (s1, y1) = line[i + 1];
    if (s < s0 || s > s1) continue;
    final y = s1 - s0 < 1e-9
        ? (y0 > y1 ? y0 : y1)
        : y0 + (y1 - y0) * (s - s0) / (s1 - s0);
    if (y > best) best = y;
  }
  return best.isFinite ? best : line.last.$2;
}
