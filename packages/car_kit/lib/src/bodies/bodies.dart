/// Every body, in the plan's build order.
library;

export 'body.dart';
export 'hot_hatch.dart';
export 'hot_hatch_shape.dart';
export 'kei_truck.dart';
export 'shell.dart';
export 'kei_van.dart';
export 'tall_wagon.dart';
export 'roadster.dart';
export 'gullwing_coupe.dart';
export 'micro_van.dart';
export 'retro_coupe.dart';
export 'kei_4x4.dart';

import 'hot_hatch.dart';
import 'kei_truck.dart';
import 'kei_van.dart';
import 'tall_wagon.dart';
import 'roadster.dart';
import 'gullwing_coupe.dart';
import 'micro_van.dart';
import 'retro_coupe.dart';
import 'kei_4x4.dart';
import 'body.dart';
import 'gullwing_coupe_shape.dart';
import 'hot_hatch_build.dart';
import 'hot_hatch_livery.dart';
import 'hot_hatch_mounts.dart';
import 'hot_hatch_paint.dart';
import 'kei_4x4_shape.dart';
import 'kei_truck_shape.dart';
import 'kei_van_shape.dart';
import 'micro_van_shape.dart';
import 'roadster_shape.dart';
import 'retro_coupe_shape.dart';
import 'shell.dart';
import 'shell_build.dart';
import 'shell_livery.dart';
import 'shell_mounts.dart';
import 'shell_paint.dart';
import 'tall_wagon_shape.dart';
import '../design.dart';
import '../model.dart';
import '../mounts.dart';
import '../parts/kit.dart';
import '../paint/livery.dart';
import '../parts/kit_build.dart' show KitSkin;

import 'dart:typed_data';

/// The bodies, in build order.
const List<CarBody> carBodies = [
  hotHatch,
  keiTruck,
  keiVan,
  tallWagon,
  roadster,
  gullwingCoupe,
  microVan,
  retroCoupe,
  kei4x4,
];

/// The body called [id] (null: none).
CarBody? carBody(String id) {
  for (final b in carBodies) {
    if (b.id == id) return b;
  }
  return null;
}

/// A body whose panels are modelled: its pieces and moving parts, its
/// texture page, and the mounts measured from it (right-hand drive;
/// they take the place of the worked-out ones with the same id).
class ModelledBody {
  const ModelledBody({
    required this.build,
    required this.paint,
    required this.mounts,
    required this.skin,
    required this.livery,
    required this.spots,
    required this.windowStickers,
  });

  /// The body for [drive]; [kit] says what the kit builds in its place
  /// (a grille smoothed over: no slot).
  final (List<CarPiece>, List<CarMover>) Function(Drive drive, KitSpec kit)
  build;
  final Uint32List Function(CarDesign d) paint;
  final List<CarMount> Function() mounts;

  /// How kit parts painted with the body are skinned on it.
  final KitSkin Function() skin;

  /// The lines its liveries follow, where its stickers go on its
  /// panels, and the stickers on its glass as pieces.
  final LiveryFrame livery;
  final DecalSpots spots;
  final List<CarPiece> Function(LiverySpec spec) windowStickers;

  /// A body built from its [Shape] (shell_build.dart).
  static ModelledBody of(Shape s, DecalSpots spots) => ModelledBody(
    build: (drive, kit) => buildShell(s, drive, kit),
    paint: (d) => paintShell(s, d),
    mounts: () => shellMounts(s),
    skin: () => shellKitSkin(s),
    livery: shellLiveryFrame(s),
    spots: spots,
    windowStickers: (spec) => shellWindowStickers(s, spec),
  );
}

/// The bodies modelled so far, by id (the rest are built as grey boxes).
final modelledBodies = <String, ModelledBody>{
  'keiTruck': ModelledBody.of(
    keiTruckShape,
    const DecalSpots(
      number: (0.62, 0.8),
      doorRow: [(1.35, 0.4), (1.75, 0.4), (2.0, 0.4)],
      quarter: (1.75, 0.79),
      bonnet: (0.72, 0),
    ),
  ),
  'keiVan': ModelledBody.of(
    keiVanShape,
    const DecalSpots(
      number: (0.7, 0.82),
      doorRow: [(1.4, 0.42), (1.8, 0.42), (2.1, 0.42)],
      quarter: (2.75, 0.85),
      bonnet: (1.0, 0),
    ),
  ),
  'tallWagon': ModelledBody.of(
    tallWagonShape,
    const DecalSpots(
      number: (1.35, 0.7),
      doorRow: [(1.2, 0.4), (1.6, 0.4), (2.2, 0.4)],
      quarter: (2.95, 0.78),
      bonnet: (0.36, 0),
    ),
  ),
  'microVan': ModelledBody.of(
    microVanShape,
    const DecalSpots(
      number: (0.98, 0.78),
      doorRow: [(0.9, 0.4), (1.2, 0.4), (1.6, 0.4)],
      quarter: (2.0, 0.78),
      bonnet: (0.3, 0),
    ),
  ),
  'kei4x4': ModelledBody.of(
    kei4x4Shape,
    const DecalSpots(
      number: (1.25, 0.78),
      doorRow: [(1.05, 0.56), (1.4, 0.56), (1.85, 0.56)],
      quarter: (2.5, 0.85),
      bonnet: (0.42, 0),
    ),
  ),
  'gullwingCoupe': ModelledBody.of(
    gullwingCoupeShape,
    const DecalSpots(
      number: (1.45, 0.58),
      doorRow: [(1.2, 0.41), (1.7, 0.41), (2.22, 0.41)],
      quarter: (2.52, 0.7),
      bonnet: (0.42, 0),
    ),
  ),
  'roadster': ModelledBody.of(
    roadsterShape,
    const DecalSpots(
      number: (1.45, 0.58),
      doorRow: [(1.2, 0.3), (1.45, 0.3), (1.7, 0.3)],
      quarter: (2.2, 0.6),
      bonnet: (0.5, 0),
    ),
  ),
  'retroCoupe': ModelledBody.of(
    retroCoupeShape,
    const DecalSpots(
      number: (1.36, 0.6),
      doorRow: [(1.15, 0.33), (1.6, 0.33), (1.92, 0.33)],
      quarter: (2.02, 0.66),
      bonnet: (0.45, 0),
    ),
  ),
  'hotHatch': const ModelledBody(
    build: buildHotHatch,
    paint: paintHotHatch,
    mounts: hotHatchMounts,
    skin: hatchKitSkin,
    livery: hatchLiveryFrame,
    spots: hatchDecalSpots,
    windowStickers: hatchWindowStickers,
  ),
};
