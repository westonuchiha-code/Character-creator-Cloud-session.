/// A working kei truck's fittings (the owner's photo of a recycling
/// truck): a guard frame behind the cab, and a tied-down load of paper
/// (bundled newspapers and magazines, flattened cartons, a box or two,
/// roped down). The ladder rack over the cab is a roof rack
/// (`RoofRack.ladder`, aero.dart); the load is a fill of the back
/// (`BackFit.paper`, back_fit.dart). Only looks: nothing here is game
/// rules.
library;

import '../design.dart';
import '../mounts.dart';
import 'back_fit.dart';

/// The guard behind the cab: on a truck, a tall ladder frame at the
/// front of the bed, up over the roof's height (a long load leans on
/// it); in a closed body, the same frame as a barrier behind the front
/// seats, floor to roof.
enum CabGuard {
  none('None', ''),
  frame(
    'Guard frame',
    'A tall tube frame with cross bars behind the cab (in a closed '
        'body: behind the front seats)',
  );

  const CabGuard(this.label, this.note);
  final String label, note;
  static const slot = 'cabGuard';
  static CabGuard of(CarDesign d) =>
      values.firstWhere((v) => v.name == d.parts[slot], orElse: () => none);
}

/// Why a guard frame has no place in a body with [m] (null: it fits).
String? fitCabGuard(CarMounts m) =>
    bedBack(m) != null || cabinBack(m.cabin) != null
    ? null
    : 'No room behind the front seats';

/// What a guard frame does not go well with on [d] (codes for a game to
/// read; nothing is refused).
List<Map<String, String>> cabGuardMarkers(
  CarDesign d,
  CarMounts m, {
  required bool rearSeats,
}) {
  if (CabGuard.of(d) == CabGuard.none) return const [];
  return [
    if (bedBack(m) == null && rearSeats)
      {
        'code': 'guardBeforeRearSeats',
        'level': 'yellow',
        'text':
            'the guard frame stands behind the front seats, where the '
            'rear passengers\' knees are: it is meant for a cargo floor',
      },
  ];
}
