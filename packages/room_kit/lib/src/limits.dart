/// How much an area may hold ([AreaLimits], [RoomDesign.limits]): what a
/// room or an area up to 100 m a side always could, and more the bigger
/// an outdoor area is past that, up to a world [RoomDesign.maxOutdoorSize]
/// a side. Counts (streets, buildings, waters...) grow with the area's
/// ground; how long one thing may be (a street's points and pieces, a
/// river's points) with its longer side.
library;

import 'dart:math' as math;

import 'design.dart';
import 'rules.dart' show maxWaters;

/// See the library comment.
class AreaLimits {
  AreaLimits._(this.area, this.side);

  /// The limits of an area [width] by [depth] cells, [outdoor] or not.
  factory AreaLimits.of(int width, int depth, bool outdoor) {
    const s = RoomDesign.areaSize;
    if (!outdoor || (width <= s && depth <= s)) return usual;
    return AreaLimits._(
      math.max(1, width * depth / (s * s)),
      math.max(width, depth) / s,
    );
  }

  /// A room's, and an outdoor area's up to 100 m a side.
  static final usual = AreaLimits._(1, 1);

  /// How many times the ground of a 100 m area it has (at least 1), and
  /// how many times as long its longer side is.
  final double area, side;

  /// Whether it is past 100 m a side.
  bool get big => side > 1;

  int _count(int usual, int most) => math.min(most, (usual * area).floor());
  int _long(int usual) => (usual * side).floor();

  /// The most of each thing.
  late final int objects = _count(RoomDesign.maxObjectsBig, 40000);
  late final int streets = _count(maxStreets, 1200);
  late final int buildings = _count(maxBuildings, 4000);
  late final int tracks = _count(maxTracks, 24);
  late final int arenas = _count(maxArenas, 24);
  late final int landforms = _count(maxLandforms, 800);
  late final int fenceRuns = _count(maxFenceRuns, 2000);
  late final int closures = _count(maxClosures, 800);
  late final int linings = _count(maxLinings, 1200);
  late final int waters = _count(maxWaters, 100);
  late final int areas = _count(RoomDesign.maxAreas, 1000);
  late final int paths = _count(RoomDesign.maxPaths, 1200);
  late final int decks = _count(RoomDesign.maxDecks, 200);

  /// The most marked spots of each kind.
  late final int marksEach = _count(RoomMark.maxEach, 1000);

  /// The most gateways in the fence round it.
  late final int openings = _long(RoomDesign.maxOpeningsBig);

  /// The most points and pieces of one street, and pieces of a track.
  late final int streetPoints = _long(RoomStreet.maxPoints);
  late final int streetPieces = _long(RoomStreet.maxPieces);
  late final int trackPieces = _long(RoomTrack.maxPieces);

  /// The most points of one path, fence run, lining and river.
  late final int pathPoints = _long(RoomPath.maxPoints);
  late final int fencePoints = _long(RoomFence.maxPoints);
  late final int liningPoints = _long(RoomLining.maxPoints);
  late final int waterPoints = _long(RoomWater.maxPoints);

  /// The widest (and longest) a lake or a river is (metres): past 100 m,
  /// twice the area's longer side, so a sea can run along all of one.
  late final double waterWidth = big
      ? math.max(
          RoomWater.maxWidth,
          side * 2 * RoomDesign.areaSize * RoomDesign.cell,
        )
      : RoomWater.maxWidth;
}
