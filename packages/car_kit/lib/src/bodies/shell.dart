/// A body's shape in numbers: the lines its panels, glass, cabin, mounts
/// and paint are all built from, so they agree (as the Hot Hatch's
/// [HatchShape] does for it, here as data so one builder serves every
/// body). Along the car is `s`, metres back from the nose; `y` is up
/// from the ground; `z` is out from the middle (the right side; the
/// left mirrors it).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import '../mounts.dart';
import 'body.dart';

/// A line through points (x ascending): linear between them, held past
/// its ends.
double lineAt(List<(double, double)> line, double x) {
  if (x <= line.first.$1) return line.first.$2;
  for (var i = 0; i + 1 < line.length; i++) {
    final (x0, y0) = line[i];
    final (x1, y1) = line[i + 1];
    if (x <= x1) {
      return x1 - x0 < 1e-9 ? y1 : y0 + (y1 - y0) * (x - x0) / (x1 - x0);
    }
  }
  return line.last.$2;
}

/// A rectangle on the nose or the tail: across (z) and up (y).
typedef Socket = ({double z0, double z1, double y0, double y1});

/// A side door: its front and back edges, its lower edge, how it opens.
class ShellDoor {
  const ShellDoor(
    this.s0,
    this.s1, {
    required this.y0,
    this.kind = DoorKind.hinged,
    this.topS,
    this.tag = '',
    this.open = 62 * math.pi / 180,
    this.framed = true,
    this.roofZ = 0,
  });
  final double s0, s1, y0;
  final DoorKind kind;

  /// Where its window frame's front top corner is (null: over its front
  /// edge; the first door's leans back with the windscreen).
  final double? topS;

  /// 'front' or 'rear' on a body with two doors a side.
  final String tag;

  /// How far it swings (radians); a sliding door: how far it slides
  /// (metres).
  final double open;

  /// A frame round its glass (a roadster's door has none).
  final bool framed;

  /// A gullwing door: how far in from the roof's edge its hinge is (it
  /// takes that much of the roof with it, as glass in a frame; at or
  /// outside the roof's flat middle).
  final double roofZ;

  String get id => tag.isEmpty ? 'door' : 'door.$tag';
}

/// What is behind the cabin.
sealed class ShellRear {
  const ShellRear();
}

/// A hatchback's tail: the back glass and the panel under it open as
/// one (lifting from the roof, or swinging from the side: [kind]
/// liftgate or barn), between the lamps below the belt.
class HatchRear extends ShellRear {
  const HatchRear({
    required this.lowZ,
    required this.y0,
    this.kind = DoorKind.liftgate,
    this.open = 80 * math.pi / 180,
  });

  /// Its lower half's half width (between the lamps) and lower edge.
  final double lowZ, y0;
  final DoorKind kind;
  final double open;
}

/// A notchback: the back glass is fixed, and behind it a deck with a lid
/// hinged under the glass. On a body with its engine behind, the lid is
/// the engine's cover (`CarPose.engineCover`) over a bay of its own;
/// else it is the boot's ('hatch').
class BootRear extends ShellRear {
  const BootRear({
    required this.s0,
    required this.s1,
    required this.lidZ,
    this.open = 68 * math.pi / 180,
  });

  /// The lid: from, to, its half width.
  final double s0, s1, lidZ;
  final double open;
}

/// A truck: the cab ends in a wall with a window; behind it a bed with
/// drop sides and a tailgate.
class BedRear extends ShellRear {
  const BedRear({
    required this.s0,
    required this.floorY,
    required this.railY,
    this.wall = 0.03,
    this.inset = 0.01,
    this.window = (z0: 0.0, z1: 0.4, y0: 1.1, y1: 1.4),
    this.lid,
  });

  /// The engine's lid in the bed's floor (hinged at its front): from,
  /// to, half width.
  final (double s0, double s1, double z)? lid;

  /// Where the bed starts (a gap behind the cab), its floor and the top
  /// of its sides.
  final double s0, floorY, railY;

  /// How thick its sides are, and how far in from the body's side they
  /// stand.
  final double wall, inset;

  /// The cab's back window.
  final Socket window;
}

/// A coupe: a fixed back window, and behind it a deck with a lid in it
/// (hinged at its front) down to the tail.
class DeckRear extends ShellRear {
  const DeckRear({
    required this.lid,
    this.engine = false,
    this.open = 55 * math.pi / 180,
    this.sailS,
  });

  /// The pillars beside the back window run on down to the deck's sides
  /// as fins, this far back (null: they end at the window).
  final double? sailS;

  /// The lid: from, to, half width.
  final (double s0, double s1, double z) lid;

  /// The engine is under it (it is the engine's cover; else a boot's
  /// lid).
  final bool engine;
  final double open;
}

/// A roadster or a notchback: the top ends in a back panel with a fixed
/// window, and behind it a flat deck runs to the tail, with a lid in it.
class PanelDeckRear extends ShellRear {
  const PanelDeckRear({
    required this.lid,
    this.window = (z0: 0.0, z1: 0.4, y0: 0.9, y1: 1.05),
    this.softTop = false,
    this.open = 50 * math.pi / 180,
  });

  /// The lid in the deck (hinged at its front; over the engine of a
  /// body that has it there): from, to, half width.
  final (double s0, double s1, double z) lid;

  /// The window in the top's back.
  final Socket window;

  /// A folding top: fabric from the windscreen's header back, the
  /// window sewn into it.
  final bool softTop;
  final double open;
}

/// The cabin's numbers.
class ShellCabin {
  const ShellCabin({
    required this.floorY,
    required this.headlinerY,
    required this.trimZ,
    required this.bulkheadS,
    required this.endS,
    required this.hips,
    required this.hipZ,
    required this.hipY,
    required this.cushionY,
    required this.dashS,
    required this.dashTopY,
    required this.wheelS,
    required this.wheelY,
    required this.columnY0,
    this.doorCard = 0.09,
    this.brow = 0.07,
    this.seatBox,
    this.single = false,
  });
  final double floorY, headlinerY, trimZ;

  /// The wall behind the nose (or the engine), and the cabin's back.
  final double bulkheadS, endS;

  /// Each row's hips, metres back from the nose.
  final List<double> hips;
  final double hipZ, hipY, cushionY;

  /// The dash's face and top, the steering wheel's hub, the column's
  /// height at the bulkhead.
  final double dashS, dashTopY, wheelS, wheelY, columnY0;

  /// How thick a door is.
  final double doorCard;

  /// How far the dash's top stops short of its face (the rounded brow).
  final double brow;

  /// A step the seats stand on (over the wheels of a cab-over): from
  /// this far back to the cabin's end, this high.
  final (double s, double y)? seatBox;

  /// One seat only, in the middle.
  final bool single;
}

/// A body's shape.
class Shape {
  Shape({
    required this.body,
    required this.base,
    required this.crease,
    double? split,
    required this.nose,
    required this.bumperFront,
    required this.bumperRear,
    required this.cornerS,
    required this.tailCornerS,
    required this.head,
    required this.grille,
    this.socketDepth = 0.03,
    this.grilleDepth = 0.025,
    this.bonnetLine,
    this.bonnetZ = 0,
    this.bonnetNoseZ = 0,
    required this.cowlS,
    required this.cowlY,
    required this.headerS,
    required this.headerY,
    required this.belt,
    this.plan,
    this.tuck = 0.02,
    this.shoulderIn = 0.025,
    required this.frontAxle,
    required this.rearAxle,
    required this.archR,
    required this.hubY,
    required this.wellZ,
    required this.doors,
    required this.sillY,
    required this.glassZ0,
    this.tumble = 0.07,
    required this.roofEdgeY,
    required this.roof,
    this.roofFlatZ = 0.5,
    this.roofFall = 0.008,
    required this.rear,
    required this.tail,
    required this.tailLamp,
    required this.rearFootS,
    required this.rearFootY,
    required this.backTopS,
    this.windows = const [],
    this.pillarC = 0.11,
    required this.cabin,
    this.plateFY = 0.34,
    this.plateRY = 0.62,
    this.exhaustZ = -0.39,
    this.bay,
    this.frontTub,
    this.noseBox,
    this.sideVent,
    this.sideIntake,
    this.roofRibs = true,
    this.handleY,
    this.mirror,
    this.flap,
    double? wrapF,
    double? wrapR,
    this.strip = true,
  }) : wrapF = wrapF ?? cornerS + 0.21,
       wrapR = wrapR ?? tailCornerS - 0.086,
       split = split ?? base + (crease - base) * 0.66;

  final CarBody body;
  double get length => body.length;
  double get width => body.width;
  double get height => body.height;
  double get w2 => body.width / 2;

  /// The body's bottom; the crease along the side (the bumpers' tops are
  /// on it); where a second colour ends.
  final double base, crease, split;

  /// A point of the car: [s] back from the nose.
  Vector3 at(double s, double y, double z) => Vector3(length / 2 - s, y, z);

  // --- The nose ---------------------------------------------------------

  /// The front panel bottom to top: height, how far back from the nose,
  /// its half width. The lamps and the grille are in its first stretch
  /// (flat between its first two points); on a cab-over it runs on up
  /// to the windscreen's foot.
  final List<(double y, double s, double z)> nose;
  double get panelY0 => nose.first.$1;
  double get panelY1 => nose.last.$1;
  double panelS(double y) => lineAt([for (final p in nose) (p.$1, p.$2)], y);
  double panelZ(double y) => lineAt([for (final p in nose) (p.$1, p.$3)], y);

  /// How far back the panel leans for each metre up (at the lamps).
  double get panelLean => (nose[1].$2 - nose[0].$2) / (nose[1].$1 - nose[0].$1);

  /// The bumpers' sections, bottom to top: height, how far back from the
  /// nose, the flat face's half width.
  final List<(double, double, double)> bumperFront, bumperRear;

  /// Where the nose's and the tail's corners end and the sides begin.
  final double cornerS, tailCornerS;

  /// The headlamp sockets (right side), the grille slot (z: its half
  /// width).
  final Socket head;
  final ({double z, double y0, double y1}) grille;
  final double socketDepth, grilleDepth;

  // --- The bonnet (null: a cab-over) ------------------------------------

  /// The bonnet's edge, front to back: metres back, height.
  final List<(double, double)>? bonnetLine;
  final double bonnetZ, bonnetNoseZ;
  bool get hasBonnet => bonnetLine != null;
  double get bonnetS0 => bonnetLine!.first.$1;
  double get bonnetS1 => bonnetLine!.last.$1;
  double bonnetY(double s) => lineAt(bonnetLine!, s);
  double bonnetCrown(double z) => z.abs() >= bonnetNoseZ
      ? 0
      : (z.abs() <= 0.3
            ? 0.012 - z.abs() / 150
            : 0.01 * (bonnetNoseZ - z.abs()) / (bonnetNoseZ - 0.3));

  // --- The sides --------------------------------------------------------

  /// The windscreen's foot and its top (the roof's front edge).
  final double cowlS, cowlY, headerS, headerY;

  /// The belt line under the glass from the windscreen's foot back
  /// (metres back, height).
  final List<(double, double)> belt;

  /// The top of the lower body's side at [s].
  double beltY(double s) {
    if (hasBonnet) {
      if (s <= bonnetS1) return bonnetY(math.max(s, bonnetS0));
      if (s <= cowlS) return cowlY;
    }
    return lineAt(belt, s);
  }

  /// The body's half width along the car (null: full width all along).
  final List<(double, double)>? plan;
  double planZ(double s) => plan == null ? w2 : lineAt(plan!, s);

  /// How far the side tucks in at its foot and leans in at its top.
  final double tuck, shoulderIn;
  double shoulderZ(double s) => planZ(s) - shoulderIn;

  /// The side at [s], [y] up.
  double sideZ(double s, double y) => y <= crease
      ? planZ(s) - tuck * (crease - y) / (crease - base)
      : planZ(s) -
            shoulderIn * ((y - crease) / (beltY(s) - crease)).clamp(0.0, 1.0);

  final double frontAxle, rearAxle, archR, hubY, wellZ;
  static const archSteps = 8;
  List<(double s, double y)> arch(double axle) => [
    for (var k = 0; k <= archSteps; k++)
      (
        axle - archR * math.cos(math.pi * k / archSteps),
        hubY + archR * math.sin(math.pi * k / archSteps),
      ),
  ];

  /// The arch's edge at [s] (the body's bottom away from the arches).
  double bottomY(double s) {
    var y = base;
    for (final axle in [frontAxle, rearAxle]) {
      if ((s - axle).abs() >= archR) continue;
      final a = arch(axle);
      y = math.max(y, lineAt(a, s));
    }
    return y;
  }

  /// The doors of one side, front to back; the sill's top between the
  /// arches.
  final List<ShellDoor> doors;
  final double sillY;

  // --- The glasshouse ---------------------------------------------------

  /// The side glass's plane: its half width at the cowl's height,
  /// leaning in [tumble] to the roof's edge.
  final double glassZ0, tumble, roofEdgeY;
  double glassZ(double y) =>
      glassZ0 - tumble * (y - cowlY) / (roofEdgeY - cowlY);

  /// The windscreen's plane.
  double screenS(double y) =>
      cowlS + (y - cowlY) * (headerS - cowlS) / (headerY - cowlY);

  /// The roof's crown from the header back (metres back, height), flat
  /// across to [roofFlatZ] (falling [roofFall]) and down to the gutter.
  final List<(double, double)> roof;
  final double roofFlatZ, roofFall;
  double get roofRearS => roof.last.$1;
  double get roofEdgeZ => glassZ(roofEdgeY);
  double roofY(double s, double z) {
    final crown = lineAt(roof, s);
    final a = z.abs();
    if (a <= roofFlatZ) return crown - roofFall * a / roofFlatZ;
    final edge = crown - roofFall;
    return edge +
        (roofEdgeY - edge) *
            ((a - roofFlatZ) / (roofEdgeZ - roofFlatZ)).clamp(0.0, 1.0);
  }

  /// The highest the frame of a door's window and its glass go.
  double get frameTopY => roofEdgeY - 0.025;
  double get glassTopY => roofEdgeY - 0.055;

  // --- The back ---------------------------------------------------------

  final ShellRear rear;

  /// The back glass's plane: its foot, and how far back the roof's edge
  /// is over it.
  final double rearFootS, rearFootY, backTopS;
  double backS(double y) =>
      rearFootS +
      (y - rearFootY) * (backTopS - rearFootS) / (roofEdgeY - rearFootY);
  double hatchZ(double y) => glassZ(y) - 0.02;

  /// The tail's panel bottom to top (the lamps are in it): height,
  /// metres back, half width.
  final List<(double y, double s, double z)> tail;
  double get tailY0 => tail.first.$1;
  double get tailY1 => tail.last.$1;
  double tailS(double y) => lineAt([for (final p in tail) (p.$1, p.$2)], y);
  double tailZ(double y) => lineAt([for (final p in tail) (p.$1, p.$3)], y);
  double get tailLean => -(tail[1].$2 - tail[0].$2) / (tail[1].$1 - tail[0].$1);
  final Socket tailLamp;

  /// Fixed side windows behind the doors: front and back edges.
  final List<(double, double)> windows;

  /// How wide the last pillar is.
  final double pillarC;

  // --- Inside -----------------------------------------------------------

  final ShellCabin cabin;

  /// The spans along a cabin wider than its wells where a wheel arch
  /// rises over its floor (and no seat box covers it): a hump closes
  /// each, and inside the cabin is only [cabinHalfWidth] wide there.
  List<(double, double)> get cabinHumps {
    final c = cabin, wz = wellZ - 0.005, top = hubY + archR + 0.01;
    if (c.trimZ <= wz || top <= c.floorY) return const [];
    // (How far along the arch stands over the floor.)
    final rise = c.floorY - hubY;
    final half = rise <= 0 ? archR : math.sqrt(archR * archR - rise * rise);
    // (A seat box over it covers it from there back.)
    final end = switch (c.seatBox) {
      (final bs, final by) when by >= top => math.min(c.endS, bs),
      _ => c.endS,
    };
    return [
      for (final axle in [frontAxle, rearAxle])
        if (math.min(end, axle + half) - math.max(c.bulkheadS, axle - half) >
            0.01)
          (math.max(c.bulkheadS, axle - half), math.min(end, axle + half)),
    ];
  }

  /// How wide the cabin is inside, across its floor.
  double get cabinHalfWidth => cabinHumps.isEmpty ? cabin.trimZ : wellZ - 0.005;

  /// The plates' heights; the exhaust's cut-out (across; left).
  final double plateFY, plateRY, exhaustZ;

  /// The engine's box (null: [CarBody.bay]): from, to, bottom, top and
  /// its half width.
  final (double s0, double s1, double y0, double y1, double z)? bay;

  /// The tub under the bonnet where the engine is somewhere else (a
  /// front boot; null: the engine's box is under the bonnet): from, to,
  /// its floor and its half width.
  final (double s0, double s1, double y0, double z)? frontTub;

  /// The box under the bonnet of a body whose engine is elsewhere (null:
  /// [bay] is under it): as [bay].
  final (double s0, double s1, double y0, double y1, double z)? noseBox;

  /// An air intake's slats in each side behind the doors: from, to,
  /// bottom, top.
  final (double, double, double, double)? sideVent;

  /// An air intake cut in each side ahead of the rear wheel (a
  /// mid-engined body's): from, to, bottom, top.
  final (double, double, double, double)? sideIntake;

  /// Ribs pressed along the roof.
  final bool roofRibs;

  /// The door handles' height (null: under the belt).
  final double? handleY;

  /// Where the door mirrors stand (null: on the first door's frame).
  final (double s, double y)? mirror;

  /// The fuel flap on the left side (null: over the rear arch): from,
  /// to, bottom, top.
  final (double, double, double, double)? flap;

  /// How far the bumpers wrap round onto the sides (painted plastic);
  /// a rubbing strip along the crease between them.
  final double wrapF, wrapR;
  final bool strip;
}
