/// A body's lines in car space (x forward, metres; y up; z out to the
/// right), the same questions answered for every body: the Hot Hatch's
/// from its [HatchShape], the rest from their [Shape]. What cuts into a
/// body's shell after it is built (an open top, a pop-up or high roof,
/// windows let into it, twin rear doors: parts/shell_cuts_build.dart)
/// reads only these, so one cut serves all nine bodies.
library;

import 'dart:math' as math;

import '../mounts.dart' show DoorKind;
import 'gullwing_coupe_shape.dart';
import 'hot_hatch_shape.dart';
import 'kei_4x4_shape.dart';
import 'kei_truck_shape.dart';
import 'kei_van_shape.dart';
import 'micro_van_shape.dart';
import 'retro_coupe_shape.dart';
import 'roadster_shape.dart';
import 'shell.dart';
import 'tall_wagon_shape.dart';

/// What is behind a body's cabin, as a cut sees it.
enum ShellBack {
  /// A tail that opens with its glass (a hatchback, a van).
  hatch,

  /// A fixed back glass over a boot, a deck or a tail deck.
  deck,

  /// A truck's cab back wall over its bed.
  cab,
}

/// A side door's span along the car and its part's id.
typedef ShellDoorSpan = ({double x0, double x1, String id, bool gullwing});

abstract class ShellLines {
  const ShellLines();

  /// The body's half width and length.
  double get w2;
  double get length;

  /// The top of the lower body's side at [x] (under the glass).
  double beltY(double x);

  /// The side glass's plane: how far out it is at [y].
  double glassZ(double y);

  /// The side's skin at [x], [y] up.
  double sideZ(double x, double y);

  /// The windscreen's plane: where it is along the car at [y].
  double screenX(double y);
  double get cowlX;
  double get cowlY;
  double get headerX;
  double get headerY;

  /// The roof: its edge's height, how far out its edge is, its rear end,
  /// its height at ([x], [z]).
  double get roofEdgeY;
  double get roofEdgeZ;
  double get roofFlatZ;
  double get roofRearX;
  double roofY(double x, double z);

  /// The back glass's foot, and its plane (where it is at [y]).
  double get rearFootX;
  double get rearFootY;
  double backX(double y);

  /// The tail's back at [y] (the hatch's or the panel's face).
  double tailX(double y);

  /// What is behind the cabin.
  ShellBack get back;

  /// The side doors of the right side, front to back (car x).
  List<ShellDoorSpan> get doors;

  /// The fixed side windows behind the doors (car x: front, back).
  List<(double, double)> get windows;

  /// Where the cabin's inside walls are (the door cards' face) and its
  /// floor.
  double get cardZ;
  double get floorY;

  /// A truck's cab back wall (null: none).
  double? get cabBackX;

  /// Its top folds (a roadster's fabric top).
  bool get softTop;

  /// The lines of the body called [id] (null: it is not modelled).
  static ShellLines? of(String id) => switch (id) {
    'hotHatch' => const _HatchLines(),
    _ => switch (_shapes[id]) {
      final s? => _ShapeLines(s),
      null => null,
    },
  };
}

final _shapes = <String, Shape>{
  'keiTruck': keiTruckShape,
  'keiVan': keiVanShape,
  'tallWagon': tallWagonShape,
  'roadster': roadsterShape,
  'gullwingCoupe': gullwingCoupeShape,
  'microVan': microVanShape,
  'retroCoupe': retroCoupeShape,
  'kei4x4': kei4x4Shape,
};

class _ShapeLines extends ShellLines {
  _ShapeLines(this.S);
  // ignore: non_constant_identifier_names
  final Shape S;

  double s(double x) => S.length / 2 - x;
  double x(double s) => S.length / 2 - s;

  @override
  double get w2 => S.w2;
  @override
  double get length => S.length;
  @override
  double beltY(double x) => S.beltY(s(x));
  @override
  double glassZ(double y) => S.glassZ(y);
  @override
  double sideZ(double x, double y) => S.sideZ(s(x), y);
  @override
  double screenX(double y) => x(S.screenS(y));
  @override
  double get cowlX => x(S.cowlS);
  @override
  double get cowlY => S.cowlY;
  @override
  double get headerX => x(S.headerS);
  @override
  double get headerY => S.headerY;
  @override
  double get roofEdgeY => S.roofEdgeY;
  @override
  double get roofEdgeZ => S.roofEdgeZ;
  @override
  double get roofFlatZ => S.roofFlatZ;
  @override
  double get roofRearX => x(S.roofRearS);
  @override
  double roofY(double x, double z) => S.roofY(s(x), z);
  @override
  double get rearFootX => x(S.rearFootS);
  @override
  double get rearFootY => S.rearFootY;
  @override
  double backX(double y) => x(S.backS(y));
  @override
  double tailX(double y) => x(S.tailS(y));
  @override
  ShellBack get back => switch (S.rear) {
    HatchRear() => ShellBack.hatch,
    BedRear() => ShellBack.cab,
    _ => ShellBack.deck,
  };
  @override
  List<ShellDoorSpan> get doors => [
    for (final d in S.doors)
      (
        x0: x(d.s1),
        x1: x(d.s0),
        id: '${d.id}.right',
        gullwing: d.kind == DoorKind.gullwing,
      ),
  ];
  @override
  List<(double, double)> get windows => [
    for (final (a, b) in S.windows) (x(b), x(a)),
  ];
  @override
  double get cardZ => math.min(S.w2 - S.cabin.doorCard, S.cabin.trimZ);
  @override
  double get floorY => S.cabin.floorY;
  @override
  double? get cabBackX => S.rear is BedRear ? x(S.rearFootS) : null;
  @override
  bool get softTop => switch (S.rear) {
    PanelDeckRear(:final softTop) => softTop,
    _ => false,
  };
}

class _HatchLines extends ShellLines {
  const _HatchLines();
  static double s(double x) => HatchShape.length / 2 - x / HatchShape.ks;
  static double x(double s) => (HatchShape.length / 2 - s) * HatchShape.ks;
  static const kz = HatchShape.kz;

  @override
  double get w2 => HatchShape.builtWidth / 2;
  @override
  double get length => HatchShape.builtLength;
  @override
  double beltY(double x) => HatchShape.beltY(s(x));
  @override
  double glassZ(double y) => HatchShape.glassZ(y) * kz;
  @override
  double sideZ(double x, double y) => HatchShape.sideZ(s(x), y) * kz;
  @override
  double screenX(double y) => x(HatchShape.screenS(y));
  @override
  double get cowlX => x(HatchShape.cowlS);
  @override
  double get cowlY => HatchShape.cowlY;
  @override
  double get headerX => x(HatchShape.headerS);
  @override
  double get headerY => HatchShape.headerY;
  @override
  double get roofEdgeY => HatchShape.roofEdgeY;
  @override
  double get roofEdgeZ => HatchShape.glassZ(HatchShape.roofEdgeY) * kz;
  @override
  double get roofFlatZ => 0.5 * kz;
  @override
  double get roofRearX => x(HatchShape.roofRearS);
  @override
  double roofY(double x, double z) => HatchShape.roofY(s(x), z / kz);
  @override
  double get rearFootX => x(HatchShape.rearFootS);
  @override
  double get rearFootY => HatchShape.rearFootY;
  @override
  double backX(double y) => x(HatchShape.hatchS(y));
  @override
  double tailX(double y) => x(HatchShape.tailS(y));
  @override
  ShellBack get back => ShellBack.hatch;
  @override
  List<ShellDoorSpan> get doors => [
    (
      x0: x(HatchShape.doorS1),
      x1: x(HatchShape.doorS0),
      id: 'door.right',
      gullwing: false,
    ),
  ];
  @override
  List<(double, double)> get windows => [
    (x(HatchShape.rearFootS - HatchShape.pillarC), x(HatchShape.quarterS0)),
  ];
  @override
  double get cardZ => HatchShape.doorCardZ * kz;
  @override
  double get floorY => HatchShape.floorY;
  @override
  double? get cabBackX => null;
  @override
  bool get softTop => false;
}
