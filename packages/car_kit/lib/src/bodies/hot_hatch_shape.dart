/// The Hot Hatch's shape in numbers: the lines its panels, glass, cabin
/// and mounts are all built from, so they agree. Along the car is `s`,
/// metres back from the nose; `y` is up from the ground; `z` is out from
/// the middle (the right side; the left mirrors it).
///
/// A boxy '90s kei hot hatch, our own: a short sloping bonnet over a
/// flat nose with two rectangular lamps and a slot grille, bumpers that
/// wrap the chamfered corners up to a crease that runs the whole side, an
/// upright glasshouse with framed doors and a near-vertical tail with a
/// T-shaped hatch between tall lamps.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

abstract final class HatchShape {
  /// The numbers here are the car as it was drawn, 3.295 long and 1.395
  /// wide; it is built at full kei size, [builtLength] by [builtWidth]:
  /// [at] stretches the drawing along the car by [ks] and across it by
  /// [kz] (every panel, the glass, the cabin and the mounts with it).
  static const length = 3.295, width = 1.395, height = 1.385;
  static const w2 = width / 2;
  static const builtLength = 3.395, builtWidth = 1.475;
  static const ks = builtLength / length, kz = builtWidth / width;

  /// The body's bottom (sills, bumper chins, floor pan).
  static const base = 0.15;

  /// The crease along the side; the bumpers' tops are on it.
  static const crease = 0.47;

  /// Where the second colour ends (the lower body).
  static const split = 0.36;

  /// A point of the car: [s] back from the nose (as drawn; built
  /// stretched, [ks], [kz]).
  static Vector3 at(double s, double y, double z) =>
      Vector3((length / 2 - s) * ks, y, z * kz);

  // --- The nose -------------------------------------------------------

  /// The front panel (the lamps and grille are in it): its foot and top.
  static const panelY0 = 0.474, panelY1 = 0.632;
  static double panelS(double y) =>
      0.032 + (y - panelY0) * 0.006 / (panelY1 - panelY0);

  /// How far back the panel leans for each metre up.
  static const panelLean = 0.006 / (panelY1 - panelY0);

  /// The bumpers' sections, bottom to top: height, how far back from the
  /// nose, the flat face's half width. Each ends on the side at the
  /// corner ([cornerS], [tailCornerS]).
  static const bumperFront = [
    (base, 0.075, 0.49),
    (0.215, 0.01, 0.545),
    (0.445, 0.004, 0.55),
    (crease, 0.04, 0.553),
  ];
  static const bumperRear = [
    (base, 3.225, 0.5),
    (0.2, 3.289, 0.575),
    (0.445, length, 0.58),
    (crease, 3.255, 0.583),
  ];

  /// Its half width (the nose's flat face).
  static double panelZ(double y) =>
      0.55 - (y - panelY0) * 0.02 / (panelY1 - panelY0);

  /// Where the nose's chamfered corners end and the sides begin.
  static const cornerS = 0.13;

  /// The headlamp sockets, the grille slot: z from, to; y from, to.
  static const headZ0 = 0.3, headZ1 = 0.52, headY0 = 0.495, headY1 = 0.605;
  static const grilleZ = 0.24, grilleY0 = 0.515, grilleY1 = 0.59;
  static const socketDepth = 0.03, grilleDepth = 0.025;

  // --- The bonnet -----------------------------------------------------

  static const bonnetS0 = 0.046, bonnetS1 = 0.7, bonnetZ = 0.585;

  /// The bonnet's front corners are cut off: its front edge's half width.
  static const bonnetNoseZ = 0.46;

  /// The bonnet's height along its edge (its middle is crowned).
  static double bonnetY(double s) =>
      0.64 + (s - bonnetS0) * 0.16 / (bonnetS1 - bonnetS0);
  static double bonnetCrown(double z) => z.abs() >= bonnetNoseZ
      ? 0
      : (z.abs() <= 0.3
            ? 0.012 - z.abs() / 150
            : 0.01 * (bonnetNoseZ - z.abs()) / 0.16);

  /// The windscreen's foot.
  static const cowlS = 0.76, cowlY = 0.8;

  // --- The sides ------------------------------------------------------

  /// The top of the lower body's side at [s]: the wing beside the
  /// bonnet, then the belt line under the glass, rising to the tail.
  static double beltY(double s) {
    if (s <= bonnetS1) return bonnetY(math.max(s, bonnetS0));
    if (s <= cowlS) return cowlY;
    return cowlY + (s - cowlS) * 0.06 / (rearFootS - cowlS);
  }

  /// The side's shoulder: where it turns in to the top.
  static const shoulderZ = w2 - 0.025;

  /// The side at [s], [y] up: out to the full width at the crease,
  /// tucked in below it and leaning in above.
  static double sideZ(double s, double y) => y <= crease
      ? w2 - 0.02 * (crease - y) / (crease - base)
      : w2 - 0.025 * ((y - crease) / (beltY(s) - crease)).clamp(0.0, 1.0);

  /// The wheel arches: the axles, the arch's radius, the hub's height.
  static const frontAxle = 0.55, rearAxle = 2.885;
  static const archR = 0.301, hubY = 0.266;

  /// The arch as a polygon: [archSteps] sides.
  static const archSteps = 8;
  static List<(double s, double y)> arch(double axle) => [
    for (var k = 0; k <= archSteps; k++)
      (
        axle - archR * math.cos(math.pi * k / archSteps),
        hubY + archR * math.sin(math.pi * k / archSteps),
      ),
  ];

  /// The wheel wells' inner walls.
  static const wellZ = 0.495;

  /// The doors: front and back edges, the sill's top under them, their
  /// lower edge, how thick they are (the door card's face).
  static const doorS0 = 0.9, doorS1 = 2.0;
  static const sillY = 0.235, doorY0 = 0.24, doorCardZ = w2 - 0.09;
  static const doorOpen = 62 * math.pi / 180;

  // --- The glasshouse -------------------------------------------------

  /// The side glass's plane: leaning in to the roof's edge.
  static const roofEdgeY = 1.34;
  static double glassZ(double y) =>
      0.655 - 0.07 * (y - cowlY) / (roofEdgeY - cowlY);

  /// The windscreen's plane: [s] at [y] up.
  static const headerS = 1.45, headerY = 1.372;
  static double screenS(double y) =>
      cowlS + (y - cowlY) * (headerS - cowlS) / (headerY - cowlY);

  /// The roof: its crown along the car and its fall to the gutters.
  static const roofRearS = 3.02;
  static double roofY(double s, double z) {
    final crown = s <= 1.9
        ? headerY +
              (1.385 - headerY) *
                  ((s - headerS) / (1.9 - headerS)).clamp(0.0, 1.0)
        : s <= 2.6
        ? 1.385
        : 1.385 - 0.008 * ((s - 2.6) / (roofRearS - 2.6)).clamp(0.0, 1.0);
    final a = z.abs();
    if (a <= 0.5) return crown - 0.008 * a / 0.5;
    final edge = crown - 0.008;
    return edge +
        (roofEdgeY - edge) * ((a - 0.5) / (0.585 - 0.5)).clamp(0.0, 1.0);
  }

  /// The back glass's plane (the hatch's upper half): [s] at [y].
  static const rearFootS = 3.222, rearFootY = 0.86;
  static double hatchS(double y) => rearFootS - (y - rearFootY) * 0.152 / 0.485;

  /// The hatch's half width above the belt.
  static double hatchZ(double y) => glassZ(y) - 0.02;

  /// The tail below the belt (the hatch's lower half, the lamp panels).
  static double tailS(double y) => 3.262 - (y - panelY0) * 0.04 / 0.386;

  /// How far forward the tail leans for each metre up.
  static const tailLean = 0.04 / 0.386;

  /// The tail's half width (its corners are chamfered, less so higher up).
  static double tailZ(double y) => 0.585 + (y - panelY0) * 0.07 / 0.386;
  static const tailCornerS = rearAxle + archR;

  /// The hatch: its lower half's half width and lower edge, its hinge.
  static const hatchLowZ = 0.4, hatchY0 = 0.52;
  static const hatchOpen = 80 * math.pi / 180;
  static const bonnetOpen = 50 * math.pi / 180;

  /// The tail lamps' sockets.
  static const tailZ0 = 0.43, tailZ1 = 0.585, tailY0 = 0.62, tailY1 = 0.82;

  /// The door's window frame on the glass plane: outline O (front foot,
  /// back foot, back top, front top) and the glass G inside it.
  static const frameTopY = 1.315, glassTopY = 1.285;
  static const frameTopS = 1.475;
  static double frameFrontS(double y) =>
      doorS0 +
      (y - beltY(doorS0)) * (frameTopS - doorS0) / (frameTopY - beltY(doorS0));

  /// The quarter window: front edge, and its back edge this far ahead of
  /// the back glass.
  static const quarterS0 = 2.07, pillarC = 0.11;

  // --- Inside ---------------------------------------------------------

  /// The cabin's floor, the headliner, the trim walls ahead of and
  /// behind the doors, the bulkhead.
  static const floorY = sillY, headlinerY = 1.325, trimZ = 0.49;
  static const bulkheadS = 0.765, bootEndS = 3.17;

  /// The engine bay: walls, front (slam panel), back (bulkhead), floor.
  static const bayZ = 0.485, bayS0 = 0.1, bayS1 = 0.745, bayY0 = 0.25;

  /// The seats: hips back from the nose, across, and up.
  static const frontHipS = 1.65, rearHipS = 2.45, hipZ = width * 0.21;
  static const hipY = 0.45, cushionY = 0.37;

  /// The steering column's line (bulkhead to the wheel's hub).
  static const columnS0 = bulkheadS, columnY0 = 0.5386;
  static const wheelS = 1.23, wheelY = 0.75, wheelR = 0.175;

  /// The dash's face.
  static const dashS = 1.1;
}
